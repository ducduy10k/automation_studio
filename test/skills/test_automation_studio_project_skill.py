import importlib.util
import json
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TOOL = ROOT / 'skills/automation-studio-project/scripts/project_tool.py'
spec = importlib.util.spec_from_file_location('project_tool', TOOL)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)


class ProjectSkillTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name) / 'project'

    def create(self, platform='mobile', *extra):
        target = ['--app-id', 'com.example.fixture'] if platform == 'mobile' else ['--url', 'http://127.0.0.1:12345/fixture']
        return module.main(['init', str(self.root), '--platform', platform, *target, *extra])

    def change_test(self, mutate):
        path = next((self.root / 'TestCases').glob('*.json'))
        data = json.loads(path.read_text())
        mutate(data)
        module.write_json(path, data)

    def validate(self):
        return module.Validator(self.root).run()

    def test_all_generated_modes_validate_without_execution(self):
        for platform in ('mobile', 'web', 'api'):
            self.root = Path(self.temp.name) / platform
            self.assertEqual(self.create(platform), 0)
            self.assertTrue(self.validate()['valid'])
            profile = json.loads((self.root / 'Profiles/default.json').read_text())
            self.assertEqual(profile['variables'], {})

    def test_existing_project_is_never_overwritten(self):
        self.create()
        before = (self.root / 'project.json').read_bytes()
        self.assertEqual(self.create(), 2)
        self.assertEqual((self.root / 'project.json').read_bytes(), before)

    def test_missing_target_leaves_no_partial_project(self):
        self.assertEqual(module.main(['init', str(self.root), '--platform', 'mobile']), 2)
        self.assertFalse(self.root.exists())

    def test_unknown_keyword_and_parameter_are_rejected(self):
        self.create()
        self.change_test(lambda d: d['steps'][0]['parameters'].update(platform='Android'))
        self.assertFalse(self.validate()['valid'])
        self.change_test(lambda d: d['steps'][0].update(keywordId='mobile.madeUpKeyword'))
        self.assertFalse(self.validate()['valid'])

    def test_repository_object_satisfies_legacy_locator_metadata(self):
        self.create()
        obj = {'id': 'settings', 'name': 'Settings', 'type': 'mobile',
               'locators': [{'strategy': 'xpath', 'value': "//*[@resource-id='settings']"}]}
        module.write_json(self.root / 'ObjectRepository/settings.json', obj)
        def mutate(d):
            d['steps'].insert(1, {'id': 'wait', 'keywordId': 'mobile.waitForElementPresent',
                                  'objectId': 'settings', 'parameters': {'timeout': 10}})
        self.change_test(mutate)
        self.assertTrue(self.validate()['valid'], self.validate())
        obj['id'] = 'different'
        module.write_json(self.root / 'ObjectRepository/settings.json', obj)
        self.assertFalse(self.validate()['valid'])

    def test_suite_ids_and_duplicate_test_ids_are_checked(self):
        self.create()
        path = self.root / 'TestSuites/smoke.json'
        suite = json.loads(path.read_text())
        suite['testCaseIds'] = ['not-a-test-id']
        module.write_json(path, suite)
        self.assertFalse(self.validate()['valid'])
        testcase = next((self.root / 'TestCases').glob('*.json'))
        (testcase.parent / 'duplicate.json').write_bytes(testcase.read_bytes())
        self.assertTrue(any('duplicate TestCases' in e for e in self.validate()['errors']))

    def test_wrong_parameter_types_and_malformed_json_fail(self):
        self.create()
        self.change_test(lambda d: d['steps'][0]['parameters'].update(capabilities='invalid map'))
        self.assertFalse(self.validate()['valid'])
        next((self.root / 'TestCases').glob('*.json')).write_text('{broken')
        self.assertFalse(self.validate()['valid'])

    def test_groovy_needs_source_and_metadata_is_not_a_runtime_assertion(self):
        self.create()
        self.change_test(lambda d: d.update(scriptLanguage='groovy', scriptSource=None))
        self.assertFalse(self.validate()['valid'])
        self.change_test(lambda d: d.update(scriptSource='assert false'))
        result = self.validate()
        self.assertTrue(result['valid'])
        self.assertTrue(any('cannot prove' in w for w in result['warnings']))

    def test_untrusted_field_types_report_errors_instead_of_crashing(self):
        self.create()
        def mutate(d):
            d['failureHandling'] = {}
            d['steps'][0].update(keywordId=9, condition={}, failureHandling=[])
        self.change_test(mutate)
        self.assertFalse(self.validate()['valid'])


if __name__ == '__main__':
    unittest.main()

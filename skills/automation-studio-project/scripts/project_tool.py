#!/usr/bin/env python3
"""Create/validate Automation Studio projects; Python standard library only."""
import argparse
import json
import re
import sys
import uuid
from datetime import datetime, timezone
from pathlib import Path
from urllib.parse import urlsplit

SKILL = Path(__file__).resolve().parents[1]
FOLDERS = ('TestCases', 'ObjectRepository', 'TestSuites', 'Profiles', 'APIRequests',
           'Keywords', 'TestListeners', 'DataFiles', 'Checkpoints', 'Reports',
           'Include', 'Plugins', 'apps')
PLATFORMS = {'web', 'mobile', 'api', 'desktop', 'database', 'performance'}
FAILURES = {'stopOnFailure', 'continueOnFailure', 'optional'}
CONDITIONS = {'equals', 'notEquals', 'contains', 'notContains', 'greaterThan',
              'lessThan', 'matchesRegex', 'isEmpty', 'isNotEmpty'}
LOCATORS = {'xpath', 'id', 'name', 'classname', 'class', 'tagname', 'tag',
            'linktext', 'partiallinktext', 'cssselector', 'css', 'attribute'}
VARIABLE = re.compile(r'\$\{([A-Za-z_][A-Za-z0-9_]*)}')


def catalog():
    return json.loads((SKILL / 'references/keywords.json').read_text())['keywords']


def write_json(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')


def step(keyword, **parameters):
    return {'id': str(uuid.uuid4()), 'keywordId': keyword, 'objectId': None,
            'parameters': parameters, 'enabled': True, 'children': []}


def initialize(args):
    root = args.project.expanduser().resolve()
    if root.exists() and (not root.is_dir() or any(root.iterdir())):
        raise ValueError('Destination must be new or empty; existing projects are never overwritten.')
    if args.platform in ('web', 'api') and not args.url:
        raise ValueError('--url is required for web/API projects.')
    if args.url and (urlsplit(args.url).scheme not in ('http', 'https') or not urlsplit(args.url).netloc):
        raise ValueError('--url must be an absolute HTTP(S) URL.')
    if args.platform == 'mobile' and not (args.app_id or args.app_path):
        raise ValueError('Mobile requires --app-id or --app-path; do not guess the target app.')
    if args.app_id and args.app_path:
        raise ValueError('Choose --app-id OR --app-path.')
    if args.platform != 'mobile' and (args.app_id or args.app_path):
        raise ValueError('--app-id/--app-path apply only to mobile.')
    if args.platform == 'mobile' and args.url:
        raise ValueError('Use --app-id/--app-path for mobile, not --url.')
    if args.app_path and not Path(args.app_path).expanduser().is_file():
        raise ValueError('--app-path must point to an existing application package.')
    now = datetime.now(timezone.utc).isoformat()
    project_id, profile_id, test_id = [str(uuid.uuid4()) for _ in range(3)]
    root.mkdir(parents=True, exist_ok=True)
    for folder in FOLDERS:
        (root / folder).mkdir(exist_ok=True)
    write_json(root / 'project.json', {
        'id': project_id, 'name': args.name or root.name, 'path': str(root),
        'description': 'User project created for Automation Studio.',
        'platforms': [args.platform], 'createdAt': now, 'updatedAt': now,
    })
    write_json(root / 'Profiles/default.json', {
        'id': profile_id, 'name': 'default', 'variables': {},
    })
    if args.platform == 'mobile':
        opening = (step('mobile.startExistingApplication', bundleId=args.app_id,
                        capabilities={'noReset': True}) if args.app_id else
                   step('mobile.startApplication', appPath=str(Path(args.app_path).expanduser().resolve())))
        steps = [opening, step('mobile.closeApplication')]
    elif args.platform == 'web':
        steps = [step('web.openBrowser', url=args.url), step('web.closeBrowser')]
    else:
        steps = [step('api.sendRequest', method='GET', url=args.url),
                 step('api.verifyStatusCode', expectedStatusCode=args.expected_status)]
    testcase = {'id': test_id, 'name': f'{args.platform.title()} startup smoke',
                'description': 'Startup/transport smoke only; add target-specific business assertions.',
                'tags': ['smoke'], 'profile': 'default', 'steps': steps,
                'failureHandling': 'stopOnFailure', 'scriptLanguage': 'keywordDriven',
                'scriptSource': None, 'imports': []}
    test_path = root / f'TestCases/{args.platform}-smoke.json'
    write_json(test_path, testcase)
    write_json(root / 'TestSuites/smoke.json', {
        'id': str(uuid.uuid4()), 'name': 'Smoke', 'testCaseIds': [test_id],
        'profile': 'default', 'tags': ['smoke'],
    })
    (root / '.gitignore').write_text('Reports/\nScripts/\n*.log\nProfiles/*.local.json\n', encoding='utf-8')
    print(json.dumps({'project': str(root), 'testCase': str(test_path),
                      'status': 'created; not executed', 'scope': 'startup/transport smoke'}, indent=2))


class Validator:
    def __init__(self, root):
        self.root = root.expanduser().resolve()
        self.errors, self.warnings = [], []
        self.keywords = catalog()

    def check(self, ok, where, message):
        if not ok:
            self.errors.append(f'{where}: {message}')
        return ok

    def load(self, path):
        try:
            value = json.loads(path.read_text(encoding='utf-8'))
            if self.check(isinstance(value, dict), path, 'expected JSON object'):
                return value
        except (OSError, ValueError) as exc:
            self.errors.append(f'{path}: {exc}')
        return None

    def text(self, value, where, field):
        return self.check(isinstance(value, str) and bool(value.strip()), where, f'{field} must be a nonempty string')

    def records(self, folder):
        records, ids = [], set()
        for path in sorted((self.root / folder).rglob('*.json')):
            data = self.load(path)
            if data is None:
                continue
            self.text(data.get('id'), path, 'id')
            self.text(data.get('name'), path, 'name')
            identity = data.get('id')
            if isinstance(identity, str):
                self.check(identity not in ids, path, f'duplicate {folder} ID {identity}')
                ids.add(identity)
            records.append((path, data))
        return records

    def run(self):
        project = self.load(self.root / 'project.json')
        if project is None:
            return self.result()
        for key in ('id', 'name', 'path'):
            self.text(project.get(key), 'project.json', key)
        platforms = project.get('platforms', [])
        self.check(isinstance(platforms, list) and all(isinstance(x, str) and x in PLATFORMS for x in platforms),
                   'project.json', 'invalid platforms')
        if isinstance(project.get('path'), str):
            self.check(Path(project['path']).is_absolute() and Path(project['path']).resolve() == self.root,
                       'project.json', 'path must match the absolute current project directory')
        for folder in ('TestCases', 'ObjectRepository', 'TestSuites', 'Profiles'):
            self.check((self.root / folder).is_dir(), folder, 'missing directory')
        objects, cases, profiles, suites = [self.records(f) for f in
                                         ('ObjectRepository', 'TestCases', 'Profiles', 'TestSuites')]
        self.object_ids = {d['id'] for _, d in objects if isinstance(d.get('id'), str)}
        self.profile_names = {p.stem for p, _ in profiles}
        for path, obj in objects:
            self.check(obj.get('type') in ('web', 'mobile', 'api', 'desktop'), path, 'invalid object type')
            locators = obj.get('locators', [])
            if self.check(isinstance(locators, list) and bool(locators), path, 'object needs observed locators'):
                for loc in locators:
                    if not self.check(isinstance(loc, dict), path, 'locator must be an object'):
                        continue
                    strategy = loc.get('strategy')
                    self.check(isinstance(strategy, str) and strategy.lower() in LOCATORS, path, 'unsupported Java locator strategy')
                    self.text(loc.get('value'), path, 'locator value')
                    self.check(type(loc.get('priority', 0)) is int, path, 'locator priority must be integer')
            self.check(isinstance(obj.get('properties', {}), dict) and all(isinstance(v, str) for v in obj.get('properties', {}).values()),
                       path, 'properties values must be strings')
        for path, profile in profiles:
            variables = profile.get('variables', {})
            self.check(isinstance(variables, dict) and all(isinstance(v, str) for v in variables.values()),
                       path, 'profile variables must be strings')
        for path, case in cases:
            language = case.get('scriptLanguage', 'keywordDriven')
            self.check(language in ('keywordDriven', 'groovy'), path, 'invalid scriptLanguage')
            self.check(isinstance(case.get('failureHandling', 'stopOnFailure'), str) and case.get('failureHandling', 'stopOnFailure') in FAILURES, path, 'invalid failureHandling')
            self.profile(case.get('profile'), path)
            if language == 'groovy':
                self.text(case.get('scriptSource'), path, 'scriptSource')
                self.warnings.append(f'{path}: Groovy source executes; static validation cannot prove its runtime behavior')
            elif case.get('scriptSource'):
                self.warnings.append(f'{path}: keywordDriven ignores scriptSource; prefer null to avoid stale code')
            self.steps(case.get('steps', []), path, set())
        case_ids = {d['id'] for _, d in cases if isinstance(d.get('id'), str)}
        for path, suite in suites:
            self.profile(suite.get('profile'), path)
            ids = suite.get('testCaseIds', [])
            if self.check(isinstance(ids, list), path, 'testCaseIds must be list'):
                for identity in ids:
                    self.check(isinstance(identity, str) and identity in case_ids, path, f'unknown test ID {identity!r}')
        if not cases:
            self.warnings.append('No test cases; project is a skeleton.')
        self.warnings.append('Static validation only; no test was executed.')
        return self.result()

    def profile(self, name, where):
        self.check(name is None or (isinstance(name, str) and name in self.profile_names),
                   where, f'profile must match a Profiles filename stem: {name!r}')

    def steps(self, steps, where, ids):
        if not self.check(isinstance(steps, list), where, 'steps/children must be a list'):
            return
        for index, item in enumerate(steps):
            location = f'{where}/step[{index}]'
            if not self.check(isinstance(item, dict), location, 'step must be object'):
                continue
            identity = item.get('id')
            if self.text(identity, location, 'id'):
                self.check(identity not in ids, location, f'duplicate step ID {identity}')
                ids.add(identity)
            keyword = item.get('keywordId')
            definition = self.keywords.get(keyword) if isinstance(keyword, str) else None
            self.check(definition is not None, location, f'unknown registered keyword {keyword!r}')
            params = item.get('parameters', {})
            if self.check(isinstance(params, dict), location, 'parameters must be an object') and definition:
                for key, value in params.items():
                    spec = definition['parameters'].get(key)
                    if self.check(spec is not None, location, f'unknown parameter {key!r} for {keyword}'):
                        self.check(self.typed(value, spec['type']), location, f'{key} must have type {spec["type"]}')
                for key, spec in definition['parameters'].items():
                    if spec['required'] and 'default' not in spec and not (key in ('locator', 'strategy') and item.get('objectId')):
                        self.check(key in params and params[key] is not None, location, f'missing parameter {key}')
            obj = item.get('objectId')
            if obj is not None:
                self.check(isinstance(obj, str) and obj in self.object_ids, location, f'unknown object ID {obj!r}')
            if definition and definition['requiresObject']:
                self.check(isinstance(obj, str) and obj in self.object_ids, location, 'keyword requires a repository objectId')
            if item.get('failureHandling') is not None:
                self.check(isinstance(item['failureHandling'], str) and item['failureHandling'] in FAILURES, location, 'invalid step failureHandling')
            if item.get('condition') is not None:
                self.check(isinstance(item['condition'], str) and item['condition'] in CONDITIONS, location, 'invalid assertion condition')
            for timeout in ('timeoutMs',):
                if item.get(timeout) is not None:
                    self.check(type(item[timeout]) is int and item[timeout] >= 0, location, 'timeoutMs must be nonnegative integer')
            self.check(type(item.get('enabled', True)) is bool, location, 'enabled must be boolean')
            if item.get('expectedValue') is not None:
                self.warnings.append(f'{location}: expectedValue metadata does not guarantee a generated assertion')
            if isinstance(keyword, str) and keyword.startswith(('mobile.verify', 'web.verify', 'web.waitFor')):
                self.warnings.append(f'{location}: check Java boolean-return semantics; a false value may need Groovy assert')
            self.steps(item.get('children', []), location, ids)

    @staticmethod
    def typed(value, kind):
        if isinstance(value, str) and VARIABLE.fullmatch(value):
            return True  # Runtime value/type must be checked at execution.
        return {'string': isinstance(value, str), 'integer': type(value) is int,
                'number': type(value) in (int, float), 'boolean': type(value) is bool,
                'map': isinstance(value, dict), 'list': isinstance(value, list),
                'object': isinstance(value, str), 'any': True}.get(kind, False)

    def result(self):
        return {'valid': not self.errors, 'errors': self.errors, 'warnings': self.warnings}


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest='command', required=True)
    init = commands.add_parser('init', help='Create a new startup-smoke project without executing tests')
    init.add_argument('project', type=Path)
    init.add_argument('--name')
    init.add_argument('--platform', choices=['web', 'mobile', 'api'], required=True)
    init.add_argument('--url')
    init.add_argument('--app-id')
    init.add_argument('--app-path')
    init.add_argument('--expected-status', type=int, default=200)
    validate = commands.add_parser('validate', help='Static project validation; never runs tests')
    validate.add_argument('project', type=Path)
    keywords = commands.add_parser('keywords', help='Query the bundled keyword registry snapshot')
    keywords.add_argument('prefix', nargs='?', default='')
    args = parser.parse_args(argv)
    try:
        if args.command == 'init':
            initialize(args)
        elif args.command == 'validate':
            result = Validator(args.project).run()
            print(json.dumps(result, ensure_ascii=False, indent=2))
            return 0 if result['valid'] else 1
        else:
            print(json.dumps({k: v for k, v in catalog().items() if k.startswith(args.prefix)}, indent=2))
        return 0
    except (ValueError, OSError) as exc:
        print(f'Error: {exc}', file=sys.stderr)
        return 2


if __name__ == '__main__':
    sys.exit(main())

import 'package:fluent_ui/fluent_ui.dart';
import 'package:re_editor/re_editor.dart';

/// Autocomplete prompts for the Groovy script editor.
class GroovyAutocomplete {
  GroovyAutocomplete._();

  static List<CodePrompt> get directPrompts => [
        // Groovy language keywords
        const CodeKeywordPrompt(word: 'def'),
        const CodeKeywordPrompt(word: 'return'),
        const CodeKeywordPrompt(word: 'if'),
        const CodeKeywordPrompt(word: 'else'),
        const CodeKeywordPrompt(word: 'for'),
        const CodeKeywordPrompt(word: 'while'),
        const CodeKeywordPrompt(word: 'import'),
        const CodeKeywordPrompt(word: 'static'),
        const CodeKeywordPrompt(word: 'class'),
        const CodeKeywordPrompt(word: 'void'),
        const CodeKeywordPrompt(word: 'String'),
        const CodeKeywordPrompt(word: 'boolean'),
        const CodeKeywordPrompt(word: 'int'),
        const CodeKeywordPrompt(word: 'true'),
        const CodeKeywordPrompt(word: 'false'),
        const CodeKeywordPrompt(word: 'null'),

        // Object repository helper
        const CodeFunctionPrompt(
          word: 'findTestObject',
          type: 'TestObject',
          parameters: {'path': 'String'},
        ),

        // Failure handling values
        const CodeFieldPrompt(word: 'STOP_ON_FAILURE', type: 'FailureHandling'),
        const CodeFieldPrompt(
          word: 'CONTINUE_ON_FAILURE',
          type: 'FailureHandling',
        ),
        const CodeFieldPrompt(word: 'OPTIONAL', type: 'FailureHandling'),

        // Logger
        const CodeFunctionPrompt(
          word: 'log.info',
          type: 'void',
          parameters: {'message': 'String'},
        ),
        const CodeFunctionPrompt(
          word: 'log.success',
          type: 'void',
          parameters: {'message': 'String'},
        ),
        const CodeFunctionPrompt(
          word: 'log.warn',
          type: 'void',
          parameters: {'message': 'String'},
        ),
        const CodeFunctionPrompt(
          word: 'log.error',
          type: 'void',
          parameters: {'message': 'String'},
        ),

        // Automation keywords
        ..._webUiPrompts,
        ..._mobilePrompts,
      ];

  static Map<String, List<CodePrompt>> get relatedPrompts => {
        'WebUI': _webUiPrompts,
        'Mobile': _mobilePrompts,
        'FailureHandling': [
          const CodeFieldPrompt(
            word: 'STOP_ON_FAILURE',
            type: 'FailureHandling',
          ),
          const CodeFieldPrompt(
            word: 'CONTINUE_ON_FAILURE',
            type: 'FailureHandling',
          ),
          const CodeFieldPrompt(word: 'OPTIONAL', type: 'FailureHandling'),
        ],
        'log': [
          const CodeFunctionPrompt(
            word: 'info',
            type: 'void',
            parameters: {'message': 'String'},
          ),
          const CodeFunctionPrompt(
            word: 'success',
            type: 'void',
            parameters: {'message': 'String'},
          ),
          const CodeFunctionPrompt(
            word: 'warn',
            type: 'void',
            parameters: {'message': 'String'},
          ),
          const CodeFunctionPrompt(
            word: 'error',
            type: 'void',
            parameters: {'message': 'String'},
          ),
        ],
      };

  static List<CodePrompt> get _webUiPrompts => [
        const CodeFunctionPrompt(
          word: 'openBrowser',
          type: 'void',
          parameters: {'url': 'String'},
        ),
        const CodeFunctionPrompt(
          word: 'navigateToUrl',
          type: 'void',
          parameters: {'url': 'String'},
        ),
        const CodeFunctionPrompt(word: 'back', type: 'void'),
        const CodeFunctionPrompt(word: 'forward', type: 'void'),
        const CodeFunctionPrompt(word: 'refresh', type: 'void'),
        const CodeFunctionPrompt(
          word: 'switchToWindowIndex',
          type: 'void',
          parameters: {'index': 'int'},
        ),
        const CodeFunctionPrompt(
          word: 'switchToWindowTitle',
          type: 'void',
          parameters: {'title': 'String'},
        ),
        const CodeFunctionPrompt(
          word: 'switchToWindowUrl',
          type: 'void',
          parameters: {'url': 'String'},
        ),
        const CodeFunctionPrompt(
          word: 'click',
          type: 'void',
          parameters: {'object': 'TestObject'},
        ),
        const CodeFunctionPrompt(
          word: 'doubleClick',
          type: 'void',
          parameters: {'object': 'TestObject'},
        ),
        const CodeFunctionPrompt(
          word: 'rightClick',
          type: 'void',
          parameters: {'object': 'TestObject'},
        ),
        const CodeFunctionPrompt(
          word: 'setText',
          type: 'void',
          parameters: {'object': 'TestObject', 'text': 'String'},
        ),
        const CodeFunctionPrompt(
          word: 'sendKeys',
          type: 'void',
          parameters: {'object': 'TestObject', 'text': 'String'},
        ),
        const CodeFunctionPrompt(
          word: 'clearText',
          type: 'void',
          parameters: {'object': 'TestObject'},
        ),
        const CodeFunctionPrompt(
          word: 'selectOptionByValue',
          type: 'void',
          parameters: {
            'object': 'TestObject',
            'value': 'String',
            'isRegex': 'boolean',
          },
        ),
        const CodeFunctionPrompt(
          word: 'selectOptionByLabel',
          type: 'void',
          parameters: {
            'object': 'TestObject',
            'label': 'String',
            'isRegex': 'boolean',
          },
        ),
        const CodeFunctionPrompt(
          word: 'selectOptionByIndex',
          type: 'void',
          parameters: {'object': 'TestObject', 'index': 'int'},
        ),
        const CodeFunctionPrompt(
          word: 'check',
          type: 'void',
          parameters: {'object': 'TestObject'},
        ),
        const CodeFunctionPrompt(
          word: 'uncheck',
          type: 'void',
          parameters: {'object': 'TestObject'},
        ),
        const CodeFunctionPrompt(
          word: 'uploadFile',
          type: 'void',
          parameters: {'object': 'TestObject', 'filePath': 'String'},
        ),
        const CodeFunctionPrompt(
          word: 'verifyElementPresent',
          type: 'boolean',
          parameters: {'object': 'TestObject', 'timeout': 'int'},
        ),
        const CodeFunctionPrompt(
          word: 'waitForElementPresent',
          type: 'void',
          parameters: {'object': 'TestObject', 'timeout': 'int'},
        ),
        const CodeFunctionPrompt(
          word: 'waitForElementVisible',
          type: 'void',
          parameters: {'object': 'TestObject', 'timeout': 'int'},
        ),
        const CodeFunctionPrompt(
          word: 'waitForElementClickable',
          type: 'void',
          parameters: {'object': 'TestObject', 'timeout': 'int'},
        ),
        const CodeFunctionPrompt(
          word: 'waitForElementNotPresent',
          type: 'void',
          parameters: {'object': 'TestObject', 'timeout': 'int'},
        ),
        const CodeFunctionPrompt(
          word: 'waitForElementNotVisible',
          type: 'void',
          parameters: {'object': 'TestObject', 'timeout': 'int'},
        ),
        const CodeFunctionPrompt(
          word: 'waitForPageLoad',
          type: 'void',
          parameters: {'timeout': 'int'},
        ),
        const CodeFunctionPrompt(
          word: 'delay',
          type: 'void',
          parameters: {'seconds': 'int'},
        ),
        const CodeFunctionPrompt(word: 'takeScreenshot', type: 'String'),
        const CodeFunctionPrompt(word: 'closeBrowser', type: 'void'),
      ];

  static List<CodePrompt> get _mobilePrompts => [
        const CodeFunctionPrompt(
          word: 'startApplication',
          type: 'void',
          parameters: {'appPath': 'String'},
        ),
        const CodeFunctionPrompt(
          word: 'startExistingApplication',
          type: 'void',
          parameters: {'bundleId': 'String'},
        ),
        const CodeFunctionPrompt(word: 'closeApplication', type: 'void'),
        const CodeFunctionPrompt(
          word: 'tap',
          type: 'void',
          parameters: {'object': 'TestObject', 'timeout': 'int'},
        ),
        const CodeFunctionPrompt(
          word: 'setText',
          type: 'void',
          parameters: {
            'object': 'TestObject',
            'text': 'String',
            'timeout': 'int',
          },
        ),
        const CodeFunctionPrompt(
          word: 'getText',
          type: 'String',
          parameters: {'object': 'TestObject', 'timeout': 'int'},
        ),
        const CodeFunctionPrompt(
          word: 'verifyElementExist',
          type: 'boolean',
          parameters: {'object': 'TestObject', 'timeout': 'int'},
        ),
        const CodeFunctionPrompt(
          word: 'scrollToText',
          type: 'void',
          parameters: {'text': 'String'},
        ),
        const CodeFunctionPrompt(
          word: 'swipe',
          type: 'void',
          parameters: {
            'startX': 'int',
            'startY': 'int',
            'endX': 'int',
            'endY': 'int',
          },
        ),
        const CodeFunctionPrompt(word: 'takeScreenshot', type: 'String'),
      ];

  /// Builds the autocomplete overlay used by [CodeEditor].
  static PreferredSizeWidget viewBuilder(
    BuildContext context,
    ValueNotifier<CodeAutocompleteEditingValue> notifier,
    ValueChanged<CodeAutocompleteResult> onSelected,
  ) {
    return _GroovyAutocompleteView(
      notifier: notifier,
      onSelected: onSelected,
    );
  }
}

class _GroovyAutocompleteView extends StatelessWidget
    implements PreferredSizeWidget {
  const _GroovyAutocompleteView({
    required this.notifier,
    required this.onSelected,
  });

  final ValueNotifier<CodeAutocompleteEditingValue> notifier;
  final ValueChanged<CodeAutocompleteResult> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    return ValueListenableBuilder<CodeAutocompleteEditingValue>(
      valueListenable: notifier,
      builder: (context, value, child) {
        final prompts = value.prompts;
        return Container(
          constraints: const BoxConstraints(maxHeight: 220),
          width: 280,
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            border: Border.all(
              color: theme.inactiveColor.withValues(alpha: 0.3),
            ),
            borderRadius: BorderRadius.circular(4),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF000000).withValues(alpha: 0.2),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: prompts.isEmpty
              ? const SizedBox.shrink()
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: prompts.length,
                  itemBuilder: (context, index) {
                    final prompt = prompts[index];
                    final selected = index == value.index;
                    return _PromptTile(
                      prompt: prompt,
                      selected: selected,
                      onTap: () => onSelected(value.autocomplete),
                    );
                  },
                ),
        );
      },
    );
  }

  @override
  Size get preferredSize => const Size(280, 220);
}

class _PromptTile extends StatelessWidget {
  const _PromptTile({
    required this.prompt,
    required this.selected,
    required this.onTap,
  });

  final CodePrompt prompt;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final subtitle = _subtitleFor(prompt);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        color: selected
            ? theme.accentColor.withValues(alpha: 0.15)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              prompt.word,
              style: theme.typography.body!.copyWith(
                fontWeight: selected ? FontWeight.w600 : null,
              ),
            ),
            if (subtitle != null)
              Text(
                subtitle,
                style: theme.typography.caption!.copyWith(
                  color: theme.inactiveColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
      ),
    );
  }

  String? _subtitleFor(CodePrompt prompt) {
    if (prompt is CodeFunctionPrompt) {
      final params = prompt.parameters.entries
          .map((e) => '${e.value} ${e.key}')
          .join(', ');
      return '${prompt.type} — $params';
    }
    if (prompt is CodeFieldPrompt) {
      return prompt.type;
    }
    return null;
  }
}

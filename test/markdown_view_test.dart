import 'package:flutter_test/flutter_test.dart';
import 'package:remmy/l10n/app_localizations.dart';
import 'package:remmy/core/theme/app_theme.dart';
import 'package:remmy/widgets/markdown_view.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('renders lists, tables and image placeholders safely',
      (tester) async {
    const markdown = '''
# Heading

A paragraph with **bold**, *italic* and a [link](https://example.com).

- one
- two
  - nested

1. first
2. second

> a quote

```
code block
```

| A | B |
| - | - |
| 1 | 2 |

![alt text](https://example.com/image.png)
''';

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.dark(),
        home: const Scaffold(
          body: SingleChildScrollView(
            child: MarkdownView(
              data: markdown,
              instanceBase: 'https://lemmy.world',
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Heading'), findsOneWidget);
    expect(find.textContaining('Image: alt text'), findsOneWidget);
  });
}

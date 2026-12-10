import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remmy/widgets/markdown_toolbar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  TextEditingController controllerWith(String text, int start, int end) {
    final c = TextEditingController(text: text);
    c.selection = TextSelection(baseOffset: start, extentOffset: end);
    return c;
  }

  group('MarkdownInsert', () {
    test('insertAtCursor replaces the selection', () {
      final c = controllerWith('hello world', 6, 11);
      MarkdownInsert.insertAtCursor(c, 'there');
      expect(c.text, 'hello there');
      expect(c.selection.baseOffset, 11);
      expect(c.selection.isCollapsed, isTrue);
    });

    test('wrapSelection wraps selected text', () {
      final c = controllerWith('hello world', 6, 11);
      MarkdownInsert.wrapSelection(c, '**', '**', 'bold');
      expect(c.text, 'hello **world**');
    });

    test('wrapSelection with no selection inserts placeholder and selects it',
        () {
      final c = controllerWith('say ', 4, 4);
      MarkdownInsert.wrapSelection(c, '*', '*', 'italic');
      expect(c.text, 'say *italic*');
      expect(c.selection.start, 5);
      expect(c.selection.end, 11);
    });

    test('insertLink wraps existing selection as the label', () {
      final c = controllerWith('see docs here', 4, 8);
      MarkdownInsert.insertLink(c, text: 'ignored', url: 'https://x.example');
      expect(c.text, 'see [docs](https://x.example) here');
    });

    test('insertLink uses provided text when nothing is selected', () {
      final c = controllerWith('go: ', 4, 4);
      MarkdownInsert.insertLink(
        c,
        text: 'site',
        url: 'https://x.example',
      );
      expect(c.text, 'go: [site](https://x.example)');
    });

    test('insertImage embeds markdown image syntax', () {
      final c = controllerWith('pic: ', 5, 5);
      MarkdownInsert.insertImage(c, url: 'https://x.example/a.png');
      expect(c.text, 'pic: ![](https://x.example/a.png)');
    });
  });
}

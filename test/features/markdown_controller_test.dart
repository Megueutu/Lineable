import 'package:flutter_test/flutter_test.dart';
import 'package:lineable/features/note/markdown_controller.dart';
import 'package:material_ui/material_ui.dart';

const _palette = MarkdownPalette(
  text: Color(0xFFFFFFFF),
  muted: Color(0xFF999999),
  marker: Color(0xFF555555),
  link: Color(0xFF0090FF),
  codeBackground: Color(0xFF222222),
);

String _plain(InlineSpan span) =>
    span.toPlainText(includeSemanticsLabels: false);

void main() {
  const sample = '''
# Ano Novo
Texto com **negrito**, *itálico*, `code` e [[pequim|Pequim]] #china.
- item
- [x] feito
> citação
```
code block **not bold**
```
''';

  testWidgets('styled span keeps the exact text', (tester) async {
    final controller = MarkdownEditingController(text: sample)
      ..setPalette(_palette);
    late TextSpan span;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          span = controller.buildTextSpan(
            context: context,
            withComposing: false,
            style: const TextStyle(fontSize: 15),
          );
          return const SizedBox();
        },
      ),
    );
    expect(_plain(span), sample);
    expect(controller.debugCachedLines, greaterThan(3));
  });

  test('wrap and prefix operations', () {
    final c = MarkdownEditingController(text: 'abc')
      ..selection = const TextSelection(baseOffset: 0, extentOffset: 3)
      ..wrapSelection('**');
    expect(c.text, '**abc**');
    c
      ..selection = const TextSelection.collapsed(offset: 2)
      ..toggleLinePrefix('# ');
    expect(c.text, '# **abc**');
    c.toggleLinePrefix('# ');
    expect(c.text, '**abc**');
  });

  test('wiki autocomplete query and completion', () {
    final c = MarkdownEditingController(text: 'veja [[peq')
      ..selection = const TextSelection.collapsed(offset: 10);
    expect(c.wikiQuery, 'peq');
    c.completeWikiLink('[[pequim|Pequim]]');
    expect(c.text, 'veja [[pequim|Pequim]]');
    expect(c.wikiQuery, isNull);
  });

  testWidgets('a 50 KB note builds quickly and re-styles from cache', (
    tester,
  ) async {
    final big = List.filled(
      1200,
      sample.split('\n').take(6).join('\n'),
    ).join('\n');
    expect(big.length, greaterThan(50000));
    final controller = MarkdownEditingController(text: big)
      ..setPalette(_palette);
    late BuildContext ctx;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          ctx = context;
          return const SizedBox();
        },
      ),
    );
    final cold = Stopwatch()..start();
    controller.buildTextSpan(context: ctx, withComposing: false);
    cold.stop();
    controller.text = '$big!';
    final warm = Stopwatch()..start();
    controller.buildTextSpan(context: ctx, withComposing: false);
    warm.stop();
    // ignore: avoid_print, benchmark output
    print(
      '50KB style: cold ${cold.elapsedMilliseconds} ms, '
      'warm ${warm.elapsedMilliseconds} ms',
    );
    expect(warm.elapsedMilliseconds, lessThan(16));
  }, tags: 'benchmark');

  testWidgets('composing word is underlined and text stays exact', (
    tester,
  ) async {
    final controller = MarkdownEditingController()
      ..setPalette(_palette)
      ..value = const TextEditingValue(
        text: '# Título\nolá mund',
        selection: TextSelection.collapsed(offset: 17),
        composing: TextRange(start: 13, end: 17),
      );
    late TextSpan span;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          span = controller.buildTextSpan(
            context: context,
            withComposing: true,
          );
          return const SizedBox();
        },
      ),
    );
    expect(_plain(span), controller.text);
    var underlined = '';
    span.visitChildren((child) {
      if (child is TextSpan &&
          child.style?.decoration == TextDecoration.underline) {
        underlined = child.text ?? '';
      }
      return true;
    });
    expect(underlined, 'mund');
  });

  test('wiki query only looks a short way back', () {
    final long = '${'x' * 500}[[pe';
    final c = MarkdownEditingController(text: long)
      ..selection = TextSelection.collapsed(offset: long.length);
    expect(c.wikiQuery, 'pe');
    final far = '[[${'y' * 100}';
    c
      ..text = far
      ..selection = TextSelection.collapsed(offset: far.length);
    expect(c.wikiQuery, isNull);
  });

  testWidgets('huge notes are drawn without styling', (tester) async {
    final big = '**b** ' * (MarkdownEditingController.plainThreshold ~/ 5);
    final controller = MarkdownEditingController(text: big)
      ..setPalette(_palette);
    late TextSpan span;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          span = controller.buildTextSpan(
            context: context,
            withComposing: false,
          );
          return const SizedBox();
        },
      ),
    );
    expect(span.children, isNull);
    expect(span.text, big);
  });
}

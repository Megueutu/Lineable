import 'package:flutter_test/flutter_test.dart';
import 'package:lineable/design/components/chips.dart';
import 'package:lineable/design/components/layout.dart';
import 'package:lineable/design/components/surfaces.dart';
import 'package:lineable/design/theme.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/features/dev/catalog_screen.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child, {bool reduceTransparency = false}) {
  final theme = buildTheme(Brightness.dark);
  final tokens = theme.extension<LineableTokens>()!.copyWith(
    reduceTransparency: reduceTransparency,
  );
  return MaterialApp(
    theme: theme.copyWith(extensions: [tokens]),
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  testWidgets('catalog renders every component without errors', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(const CatalogScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Catálogo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('glass surface blurs unless transparency is reduced', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const GlassSurface(child: Text('g'))));
    expect(find.byType(BackdropFilter), findsOneWidget);

    await tester.pumpWidget(
      _wrap(const GlassSurface(child: Text('g')), reduceTransparency: true),
    );
    await tester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('choice chips report the tapped value', (tester) async {
    String? picked;
    await tester.pumpWidget(
      _wrap(
        ChoiceChips<String>(
          values: const ['a', 'b'],
          labelOf: (v) => v.toUpperCase(),
          selected: 'a',
          onSelected: (v) => picked = v,
        ),
      ),
    );
    await tester.tap(find.text('B'));
    expect(picked, 'b');
  });

  testWidgets('metal switch toggles', (tester) async {
    bool? value;
    await tester.pumpWidget(
      _wrap(MetalSwitch(value: false, label: 'x', onChanged: (v) => value = v)),
    );
    await tester.tap(find.byType(MetalSwitch));
    expect(value, isTrue);
  });
}

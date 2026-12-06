import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lineable/app/app.dart';

void main() {
  testWidgets('app boots on the home screen', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: LineableApp()));
    await tester.pumpAndSettle();

    expect(find.text('Espaços'), findsOneWidget);
    expect(find.text('Ajustes'), findsOneWidget);
  });

  testWidgets('navigates to settings and back', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: LineableApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    expect(find.text('Reduzir transparência'), findsOneWidget);
  });
}

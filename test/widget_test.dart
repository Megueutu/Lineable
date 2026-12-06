import 'package:flutter_test/flutter_test.dart';
import 'package:lineable/data/vault_service.dart';

import 'helpers/test_vault.dart';

void main() {
  late VaultService service;

  setUp(() async => service = await openTestVault());
  tearDown(() => service.close());

  testWidgets('home shows empty states on a new vault', (tester) async {
    await pumpApp(tester, service);
    expect(find.text('Espaços'), findsOneWidget);
    expect(find.text('Seu primeiro espaço'), findsOneWidget);
    expect(find.text('Nenhuma nota ainda'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('navigates to settings', (tester) async {
    await pumpApp(tester, service);
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();
    expect(find.text('Reduzir transparência'), findsOneWidget);
    await unmount(tester);
  });
}

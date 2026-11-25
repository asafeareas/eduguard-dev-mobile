import 'package:flutter_test/flutter_test.dart';

import 'support/fake_auth_repository.dart';

void main() {
  testWidgets('exibe a identidade do EduGuard no painel e no menu', (
    tester,
  ) async {
    await tester.pumpWidget(buildSignedInApp());
    await tester.pumpAndSettle();

    expect(find.text('EduGuard'), findsWidgets);

    await tester.tap(find.byTooltip('Abrir menu'));
    await tester.pumpAndSettle();

    expect(find.text('EduGuard • Versão 1.0.0'), findsOneWidget);
  });
}

import 'package:flutter_test/flutter_test.dart';

import 'package:acil_cikis_app/main.dart';

void main() {
  testWidgets('App smoke test - uygulama başlatılır', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const AcilCikisApp());
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(AcilCikisApp), findsOneWidget);
  });
}

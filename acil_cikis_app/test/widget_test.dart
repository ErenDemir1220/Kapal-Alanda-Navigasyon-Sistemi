import 'package:flutter_test/flutter_test.dart';

import 'package:acil_cikis_app/main.dart';

void main() {
  testWidgets('App smoke test - uygulama başlatılır', (
    WidgetTester tester,
  ) async {
    // Uygulamayı oluştur
    await tester.pumpWidget(const AcilCikisApp());

    // Uygulama başladığında yükleme ekranı gösterilir
    expect(find.text('Bina verileri yükleniyor...'), findsOneWidget);
  });
}

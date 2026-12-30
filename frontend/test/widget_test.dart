import 'package:flutter_test/flutter_test.dart';
import 'package:social_media_frontend/main.dart';

void main() {
  testWidgets('Giriş ekranı temel bileşenleri gösterir', (WidgetTester tester) async {
    await tester.pumpWidget(const SocialMediaApp());

    expect(find.text('Tekrar hoş geldin'), findsOneWidget);
    expect(find.text('Giriş yap'), findsOneWidget);
    expect(find.text('E-posta adresi'), findsOneWidget);
    expect(find.text('Şifre'), findsOneWidget);
  });
}

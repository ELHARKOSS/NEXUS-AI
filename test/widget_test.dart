
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nexus_ai_fresh/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('NEXUS AI uygulaması açılıyor', (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const NexusAIApp());
    await tester.pumpAndSettle();

    expect(find.text('NEXUS AI'), findsOneWidget);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:aveo_ts10_launcher/main.dart';

void main() {
  testWidgets('Launcher loads smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const AveoLauncherApp());
    expect(find.text('Aveo 2015'), findsOneWidget);
  });
}

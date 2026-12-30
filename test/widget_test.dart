import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:water_reminder/main.dart';

void main() {
  testWidgets('shows the water reminder app', (WidgetTester tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await tester.pumpWidget(const WaterReminderApp());
    await tester.pumpAndSettle();

    expect(find.text('Water Reminder'), findsOneWidget);
  });
}

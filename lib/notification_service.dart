import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// All notification code lives here.
class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static const _reminderId = 1;
  static const _testId = 2;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'water_reminders_sound_v2',
      'Water reminders',
      channelDescription: 'Reminds you to drink water',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      sound: UriAndroidNotificationSound(
        'content://settings/system/notification_sound',
      ),
    ),
  );

  static AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  static Future<void> init() async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_water'),
      ),
    );
  }

  /// Shows the Android 13+ permission popup. Returns true if allowed.
  static Future<bool> requestPermission() async =>
      await _android?.requestNotificationsPermission() ?? false;

  static Future<bool> isAllowed() async =>
      await _android?.areNotificationsEnabled() ?? false;

  /// Repeats a reminder every [minutes] minutes.
  static Future<void> schedule(int minutes) async {
    await cancel();
    await _plugin.periodicallyShowWithDuration(
      id: _reminderId,
      title: 'Time to drink water 💧',
      body: 'Have some water, then log it in the app.',
      repeatDurationInterval: Duration(minutes: minutes),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  static Future<void> cancel() => _plugin.cancel(id: _reminderId);

  static Future<void> showTest() => _plugin.show(
    id: _testId,
    title: 'Test reminder 💧',
    body: 'Notifications are working.',
    notificationDetails: _details,
  );
}

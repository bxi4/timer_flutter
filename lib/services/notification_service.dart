import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();

  static const _channelId = 'timer_alerts';
  static const _channelName = 'تنبيهات المؤقت';

  static Future<void> init() async {
    tz_data.initializeTimeZones();

    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/launcher_icon'),
      ),
    );

    final android = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await android?.requestNotificationsPermission();
    await android?.requestExactAlarmsPermission();
  }

  static int _notifId(String timerId) => timerId.hashCode.abs() % 2000000000;

  static Future<void> scheduleComplete(
    String timerId,
    String name,
    int secondsFromNow,
  ) async {
    if (secondsFromNow <= 0) return;

    final when =
        tz.TZDateTime.now(tz.UTC).add(Duration(seconds: secondsFromNow));

    await _plugin.zonedSchedule(
      _notifId(timerId),
      '⏰ اكتمل المؤقت',
      name,
      when,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
          ticker: name,
          styleInformation: BigTextStyleInformation(
            'انتهى وقت "$name"',
            summaryText: 'المؤقت اكتمل',
          ),
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  static Future<void> cancel(String timerId) async {
    await _plugin.cancel(_notifId(timerId));
  }

  static Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }
}

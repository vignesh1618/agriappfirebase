import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'dart:typed_data'; // Vibration pattern-ku idhu venum

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    // Android Initialization
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    // Permission request logic (Android 13+ ku idhu romba mukkhiyam)
    await _notificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    await _notificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (details) {
        // ⭐ Logic: Notification click panna enna aaganum-nu inga add pannikalam
        print("Notification clicked: ${details.payload}");
      },
    );
  }

  static Future<void> showRainAlert(String time, int chance) async {
    // ⭐ STRONG VIBRATION PATTERN (Long vibration for 70%+ alerts)
    // Format: [wait, vibrate, wait, vibrate...] in milliseconds
    final Int64List vibrationPattern = Int64List.fromList([0, 1000, 500, 1000]);

    AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'rain_alerts_channel', 
      'High Priority Rain Alerts',
      channelDescription: 'Weather predictions above 70%',
      importance: Importance.max,
      priority: Priority.high,
      enableVibration: true,
      vibrationPattern: vibrationPattern, // Custom vibration applied
      playSound: true,
      styleInformation: BigTextStyleInformation(
        'Innaikku **$time** mni-ku unga location-la mazhai vara **$chance%** vaayppu irukku. Payirgalai paadhugaakka thayaraaga irunga!',
        contentTitle: '🌧️ Heavy Rain Alert ($chance%)',
        summaryText: 'Weather Update',
      ),
    );

    NotificationDetails notificationSettings = NotificationDetails(android: androidDetails);

    await _notificationsPlugin.show(
      DateTime.now().millisecond, // Unique ID for every alert
      '🌧️ Mazhai Alert!', 
      'Innaikku $time mni-ku $chance% mazhai vara vaayppu irukku.',
      notificationSettings,
      payload: 'weather_screen',
    );
  }

  // General low-priority alert (Optional)
  static Future<void> showSimpleAlert(String msg) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'general_alerts', 'General',
      importance: Importance.low,
      priority: Priority.low,
    );
    await _notificationsPlugin.show(1, 'Agri Info', msg, const NotificationDetails(android: androidDetails));
  }
}
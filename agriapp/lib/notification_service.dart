import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'dart:typed_data'; 

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();

  // Standard Initialization for the service
  static Future<void> initialize() async {
    // Android Settings
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    // Permission request logic for Android 13+
    await _notificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    await _notificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (details) {
        // Logic for when the notification is clicked
        print("Notification clicked: ${details.payload}");
      },
    );
  }

  // --- UPDATED WEATHER ALERT ---
  // Now accepts title and body from ApiService to show real-time weather info
  static Future<void> showWeatherAlert(String title, String body) async {
    // Strong vibration pattern for high-priority alerts
    final Int64List vibrationPattern = Int64List.fromList([0, 1000, 500, 1000]);

    AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'weather_alerts_channel', 
      'High Priority Weather Alerts',
      channelDescription: 'Weather predictions and emergency crop alerts',
      importance: Importance.max,
      priority: Priority.high,
      enableVibration: true,
      vibrationPattern: vibrationPattern,
      playSound: true,
      styleInformation: BigTextStyleInformation(
        body,
        contentTitle: title,
        summaryText: 'Weather Update',
      ),
    );

    NotificationDetails notificationSettings = NotificationDetails(android: androidDetails);

    await _notificationsPlugin.show(
      DateTime.now().millisecond, // Unique ID for every alert
      title, 
      body,
      notificationSettings,
      payload: 'weather_screen',
    );
  }

  // General low-priority info alerts
  static Future<void> showSimpleAlert(String title, String body) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'general_alerts', 
      'General Information',
      importance: Importance.low,
      priority: Priority.low,
    );
    await _notificationsPlugin.show(
      1, 
      title, 
      body, 
      const NotificationDetails(android: androidDetails)
    );
  }
}
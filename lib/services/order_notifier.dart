
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Shows the "Order placed" notification.
class OrderNotifier {
  static final FlutterLocalNotificationsPlugin _plugin =
  FlutterLocalNotificationsPlugin();

  // 1. Create notification channel
  static const AndroidNotificationChannel _channel =
  AndroidNotificationChannel(
    'orders',
    'Orders',
    description: 'Updates about your orders',
    importance: Importance.defaultImportance,
  );

  static AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  // 2. Initialize notification plugin and create channel
  static Future<void> init() async {
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );

    await _plugin.initialize(settings: settings);

    await _android?.createNotificationChannel(_channel);
  }

  // 3. Ask notification permission (Android 13+)
  static Future<void> askPermission() async {
    final android = _android;

    if (android == null) return;

    final allowed = await android.areNotificationsEnabled() ?? false;

    if (!allowed) {
      await android.requestNotificationsPermission();
    }
  }

  // 4. Build and show notification
  static Future<void> show(String orderId) async {
    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'orders',
          'Orders',
          channelDescription: 'Updates about your orders',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      );

      await _plugin.show(
        id: 1001,
        title: 'Order placed',
        body: 'Order $orderId: delivery in 3–5 days.',
        notificationDetails: details,
      );
    } catch (_) {
      // Notification errors should not interrupt order placement.
    }
  }
}

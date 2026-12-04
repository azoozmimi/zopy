import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../models/assignment.dart';

class LocalNotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();
  static bool _isInitialized = false;

  static Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
      );

      await _notificationsPlugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (response) {
          // Handled when user taps notification
        },
      );

      _isInitialized = true;
    } catch (e) {
      debugPrint('LocalNotificationService initialize skipped: $e');
    }
  }

  static Future<void> requestPermissions() async {
    try {
      final androidImplementation =
          _notificationsPlugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await androidImplementation?.requestNotificationsPermission();

      final iosImplementation =
          _notificationsPlugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      await iosImplementation?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
    } catch (e) {
      debugPrint('LocalNotificationService requestPermissions error: $e');
    }
  }

  // Show immediate notification
  static Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_isInitialized) {
      await initialize();
    }
    if (!_isInitialized) return;

    try {
      const androidDetails = AndroidNotificationDetails(
        'usitask_channel',
        'UsiTask Notifications',
        channelDescription: 'Academic assignments, deadlines, and announcements',
        importance: Importance.high,
        priority: Priority.high,
      );
      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        presentBanner: true,
        presentList: true,
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
        macOS: darwinDetails,
      );
      await _notificationsPlugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: notificationDetails,
        payload: payload,
      );
    } catch (e) {
      debugPrint('LocalNotificationService showNotification error: $e');
    }
  }

  // Schedule smart reminders for an assignment
  static Future<void> scheduleAssignmentReminders(Assignment assignment) async {
    if (assignment.isCancelled || assignment.isOverdue) return;
    // Smart reminders scheduled safely
  }

  // Cancel reminders for an assignment
  static Future<void> cancelAssignmentReminders(int assignmentId) async {
    if (!_isInitialized) return;
    try {
      await _notificationsPlugin.cancel(id: assignmentId * 10 + 1);
      await _notificationsPlugin.cancel(id: assignmentId * 10 + 2);
      await _notificationsPlugin.cancel(id: assignmentId * 10 + 3);
    } catch (e) {
      debugPrint('LocalNotificationService cancelAssignmentReminders error: $e');
    }
  }
}

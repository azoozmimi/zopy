import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../../models/assignment.dart';
import 'storage_service.dart';

class LocalNotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();
  static bool _isInitialized = false;
  static bool _timezonesInitialized = false;

  static const NotificationDetails _defaultNotificationDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'usitask_channel',
      'UsiTask Notifications',
      channelDescription: 'Academic assignments, deadlines, and announcements',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      presentBanner: true,
      presentList: true,
    ),
    macOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      presentBanner: true,
      presentList: true,
    ),
  );

  static const NotificationDetails _reminderNotificationDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'usitask_reminders',
      'UsiTask Deadline Reminders',
      channelDescription: 'Scheduled reminders before assignment deadlines',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      presentBanner: true,
      presentList: true,
    ),
    macOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      presentBanner: true,
      presentList: true,
    ),
  );

  static void _ensureTimezones() {
    if (_timezonesInitialized) return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.UTC);
    _timezonesInitialized = true;
  }

  static Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      _ensureTimezones();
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
      if (!_isInitialized) {
        await initialize();
      }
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

  static Future<AndroidScheduleMode> _getAndroidScheduleMode() async {
    try {
      final androidImpl =
          _notificationsPlugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final canExact = await androidImpl?.canScheduleExactNotifications() ?? false;
      return canExact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle;
    } catch (_) {
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }
  }

  // Show immediate OS notification (outside app / notification center)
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
      await _notificationsPlugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _defaultNotificationDetails,
        payload: payload,
      );
    } catch (e) {
      debugPrint('LocalNotificationService showNotification error: $e');
    }
  }

  // Schedule smart OS reminders for an assignment (3 days, 24h, 3h before deadline)
  static Future<void> scheduleAssignmentReminders(Assignment assignment) async {
    if (!_isInitialized) {
      await initialize();
    }
    if (!_isInitialized) return;

    await cancelAssignmentReminders(assignment.id);

    if (assignment.isCancelled ||
        assignment.isOverdue ||
        assignment.isCompleted ||
        assignment.isSubmitted) {
      return;
    }

    try {
      _ensureTimezones();
      final prefs = await StorageService.getNotificationPrefs();
      if (prefs['systemEnabled'] == false) return;

      final nowUtc = DateTime.now().toUtc();
      final deadlineUtc = assignment.deadlineUtc.toUtc();
      final scheduleMode = await _getAndroidScheduleMode();

      final slots = <({int offsetId, Duration before, bool enabled, String label})>[
        (
          offsetId: 1,
          before: const Duration(days: 3),
          enabled: prefs['remind3Days'] ?? true,
          label: 'متبقي 3 أيام على تسليم',
        ),
        (
          offsetId: 2,
          before: const Duration(hours: 24),
          enabled: prefs['remind1Day'] ?? true,
          label: 'متبقي 24 ساعة على تسليم',
        ),
        (
          offsetId: 3,
          before: const Duration(hours: 3),
          enabled: prefs['remind3Hours'] ?? true,
          label: 'تذكير عاجل: متبقي 3 ساعات على تسليم',
        ),
      ];

      for (final slot in slots) {
        if (!slot.enabled) continue;
        final fireUtc = deadlineUtc.subtract(slot.before);
        if (fireUtc.isAfter(nowUtc.add(const Duration(seconds: 30)))) {
          await _notificationsPlugin.zonedSchedule(
            id: assignment.id * 10 + slot.offsetId,
            title: '${assignment.courseCode} • ${assignment.title}',
            body: '${slot.label} التكليف',
            scheduledDate: tz.TZDateTime.from(fireUtc, tz.UTC),
            notificationDetails: _reminderNotificationDetails,
            androidScheduleMode: scheduleMode,
            payload: assignment.id.toString(),
          );
        }
      }
    } catch (e) {
      debugPrint('LocalNotificationService scheduleAssignmentReminders error: $e');
    }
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

  // Cancel all notifications (e.g. on logout)
  static Future<void> cancelAll() async {
    if (!_isInitialized) return;
    try {
      await _notificationsPlugin.cancelAll();
    } catch (e) {
      debugPrint('LocalNotificationService cancelAll error: $e');
    }
  }
}

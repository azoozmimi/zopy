import 'dart:async';
import 'package:flutter/material.dart';
import '../core/constants/api_endpoints.dart';
import '../core/services/api_service.dart';
import '../core/services/notification_service.dart';
import '../core/services/storage_service.dart';
import '../models/notification_item.dart';

class NotificationProvider extends ChangeNotifier {
  List<NotificationItem> _notifications = [];
  int _unreadCount = 0;
  bool _isLoading = false;
  Timer? _pollingTimer;
  int? _pollingUserId;
  bool _isSyncing = false;

  List<NotificationItem> get notifications => _notifications;
  int get unreadCount => _unreadCount;
  bool get isLoading => _isLoading;

  void startPolling(int userId) {
    if (_pollingUserId == userId && _pollingTimer != null && _pollingTimer!.isActive) {
      return;
    }
    _pollingTimer?.cancel();
    _pollingUserId = userId;

    // Immediate sync on start, then poll every 45 seconds for fresh OS alerts
    syncAndNotify(userId: userId);
    _pollingTimer = Timer.periodic(const Duration(seconds: 45), (_) {
      if (_pollingUserId != null) {
        syncAndNotify(userId: _pollingUserId!);
      }
    });
  }

  void stopPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    _pollingUserId = null;
  }

  Future<void> syncAndNotify({int? userId, bool showSystemNotifications = true}) async {
    if (_isSyncing) return;
    _isSyncing = true;
    try {
      final res = await ApiService.get(ApiEndpoints.notifications);
      if (res.statusCode == 200) {
        final list = (res.data as List<dynamic>)
            .map((e) => NotificationItem.fromJson(e as Map<String, dynamic>))
            .toList();
        _notifications = list;
        _unreadCount = _notifications.where((n) => !n.isRead).length;
        notifyListeners();

        if (showSystemNotifications && userId != null && _notifications.isNotEmpty) {
          await _dispatchSystemNotifications(userId, _notifications);
        }
      }
    } catch (_) {
      // offline fallback
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> _dispatchSystemNotifications(int userId, List<NotificationItem> items) async {
    final prefs = await StorageService.getNotificationPrefs();
    if (prefs['systemEnabled'] == false) return;

    final lastNotifiedId = await StorageService.getLastNotifiedId(userId);
    final unread = items.where((n) => !n.isRead).toList()
      ..sort((a, b) => a.id.compareTo(b.id));

    if (unread.isEmpty) return;

    int maxId = lastNotifiedId ?? 0;
    for (final n in items) {
      if (n.id > maxId) maxId = n.id;
    }

    List<NotificationItem> toShow;
    if (lastNotifiedId == null) {
      // First sync on this device: notify recent unread items (last 24h, max 3)
      final cutoff = DateTime.now().toUtc().subtract(const Duration(hours: 24));
      final recentUnread = unread.where((n) => n.createdAtUtc.toUtc().isAfter(cutoff)).toList();
      toShow = recentUnread.length > 3 ? recentUnread.sublist(recentUnread.length - 3) : recentUnread;
    } else {
      final freshUnread = unread.where((n) => n.id > lastNotifiedId).toList();
      toShow = freshUnread.length > 5 ? freshUnread.sublist(freshUnread.length - 5) : freshUnread;
    }

    for (final n in toShow) {
      await LocalNotificationService.showNotification(
        id: 100000 + (n.id % 100000),
        title: n.title,
        body: n.body,
        payload: n.referenceId?.toString(),
      );
    }

    if (maxId > (lastNotifiedId ?? 0)) {
      await StorageService.saveLastNotifiedId(userId, maxId);
    }
  }

  Future<void> fetchNotifications({int? userId}) async {
    _isLoading = true;
    notifyListeners();

    try {
      final res = await ApiService.get(ApiEndpoints.notifications);
      if (res.statusCode == 200) {
        _notifications = (res.data as List<dynamic>)
            .map((e) => NotificationItem.fromJson(e as Map<String, dynamic>))
            .toList();
        _unreadCount = _notifications.where((n) => !n.isRead).length;

        final uid = userId ?? _pollingUserId;
        if (uid != null) {
          await _dispatchSystemNotifications(uid, _notifications);
        }
      }
    } catch (_) {
      // offline fallback
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchUnreadCount({int? userId}) async {
    try {
      final previousCount = _unreadCount;
      final res = await ApiService.get(ApiEndpoints.unreadNotificationsCount);
      if (res.statusCode == 200) {
        final newCount = res.data['unreadCount'] as int? ?? 0;
        _unreadCount = newCount;
        notifyListeners();

        final uid = userId ?? _pollingUserId;
        if (uid != null && newCount > previousCount) {
          await syncAndNotify(userId: uid);
        }
      }
    } catch (_) {}
  }

  Future<void> markAsRead(int id) async {
    try {
      await ApiService.post(ApiEndpoints.markNotificationRead(id));
      final index = _notifications.indexWhere((n) => n.id == id);
      if (index != -1 && !_notifications[index].isRead) {
        _notifications[index].isRead = true;
        _unreadCount = (_unreadCount - 1).clamp(0, 999);
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> markAllAsRead() async {
    try {
      await ApiService.post(ApiEndpoints.markAllNotificationsRead);
      for (final n in _notifications) {
        n.isRead = true;
      }
      _unreadCount = 0;
      notifyListeners();
    } catch (_) {}
  }

  void reset() {
    stopPolling();
    _notifications = [];
    _unreadCount = 0;
    _isLoading = false;
    _isSyncing = false;
    notifyListeners();
  }

  @override
  void dispose() {
    stopPolling();
    super.dispose();
  }
}

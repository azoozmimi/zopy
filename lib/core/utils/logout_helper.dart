import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/announcement_provider.dart';
import '../../providers/assignment_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/course_provider.dart';
import '../../providers/notification_provider.dart';
import '../../screens/login_screen.dart';
import '../services/notification_service.dart';

class LogoutHelper {
  /// Shows a confirmation dialog using the root navigator so it works reliably
  /// even when triggered from inside a Drawer that closes immediately.
  static Future<void> confirmAndLogout(
    BuildContext context, {
    bool closeDrawerFirst = false,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final rootNavigator = Navigator.of(context, rootNavigator: true);
    final authProvider = context.read<AuthProvider>();
    final notifProvider = context.read<NotificationProvider>();
    final assignmentProvider = context.read<AssignmentProvider>();
    final announcementProvider = context.read<AnnouncementProvider>();
    final courseProvider = context.read<CourseProvider>();

    if (closeDrawerFirst) {
      Navigator.of(context).pop();
    }

    final confirm = await showDialog<bool>(
      context: rootNavigator.context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.logout),
        content: Text(l10n.logoutConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.logout),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    notifProvider.reset();
    assignmentProvider.reset();
    announcementProvider.reset();
    courseProvider.reset();
    await authProvider.logout();
    LocalNotificationService.cancelAll();

    rootNavigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/config/api_config.dart';
import '../core/constants/api_endpoints.dart';
import '../core/design/design_system.dart';
import '../core/services/api_service.dart';
import '../core/services/notification_service.dart';
import '../l10n/app_localizations.dart';
import '../models/announcement.dart';
import '../models/dashboard_stats.dart';
import '../providers/assignment_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/notification_provider.dart';
import '../widgets/assignment_card.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/main_drawer.dart';
import 'announcements_screen.dart';
import 'assignment_detail_screen.dart';
import 'assignments_screen.dart';
import 'calendar_screen.dart';
import 'courses_screen.dart';
import 'files_screen.dart';
import 'notifications_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DashboardStats? _stats;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await LocalNotificationService.requestPermissions();
      if (!mounted) return;
      final user = context.read<AuthProvider>().user;
      final notifProvider = context.read<NotificationProvider>();
      final assignmentProvider = context.read<AssignmentProvider>();
      if (user != null) {
        notifProvider.startPolling(user.id);
      } else {
        notifProvider.fetchUnreadCount();
      }
      assignmentProvider.fetchAssignments();
    });
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final res = await ApiService.get(ApiEndpoints.studentDashboard);
      if (res.statusCode == 200) {
        if (mounted) {
          setState(() {
            _stats = DashboardStats.fromJson(res.data);
            _isLoading = false;
          });
        }
        return;
      }
      if (mounted) {
        setState(() {
          _errorMessage = 'تعذر تحميل لوحة المعلومات';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        final isAr = Localizations.localeOf(context).languageCode == 'ar';
        setState(() {
          _errorMessage = ApiErrorHelper.formatError(e, isArabic: isAr);
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final auth = context.watch<AuthProvider>();
    final notifProvider = context.watch<NotificationProvider>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final user = auth.user;

    return Scaffold(
      drawer: const MainDrawer(currentRoute: 'home'),
      appBar: AppBar(
        title: const Text('usitask', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                  ).then((_) => _loadDashboard());
                },
              ),
              if (notifProvider.unreadCount > 0)
                Positioned(
                  right: AppSpacing.sm,
                  top: AppSpacing.sm,
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text(
                      '${notifProvider.unreadCount}',
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadDashboard,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage != null && _stats == null
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      EmptyStateWidget(
                        icon: Icons.cloud_off_rounded,
                        title: isAr ? 'تعذر الاتصال بالخادم' : 'Server Unreachable',
                        subtitle: _errorMessage,
                        buttonText: l10n.retry,
                        onButtonPressed: _loadDashboard,
                      ),
                    ],
                  )
                : SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Modern Academic Greeting Header
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, 0),
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          decoration: BoxDecoration(
                            gradient: theme.academicGradient,
                            borderRadius: BorderRadius.circular(AppBorderRadius.large),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundColor: AppColors.neutralWhite.withValues(alpha: 0.2),
                                child: Text(
                                  user != null && user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : 'U',
                                  style: AppTypography.titleLarge.copyWith(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${l10n.welcome}، ${user?.fullName ?? ''}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.titleMedium.copyWith(
                                        color: Colors.white,
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      user?.cohortName ?? (isAr ? 'النظام الأكاديمي الموحد' : 'Unified Academic Hub'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.labelMedium.copyWith(
                                        color: Colors.white.withValues(alpha: 0.85),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: AppSpacing.md),

                        // Quick Stats Grid (2x2)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                          child: Row(
                            children: [
                              Expanded(
                                child: AppMetricCard(
                                  title: l10n.pendingTasks,
                                  count: _stats?.totalPendingAssignments ?? 0,
                                  icon: Icons.pending_actions,
                                  color: AppColors.primaryAccent,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const AssignmentsScreen(initialFilter: 'all')),
                                  ).then((_) => _loadDashboard()),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: AppMetricCard(
                                  title: l10n.dueSoon,
                                  count: _stats?.dueSoonAssignments ?? 0,
                                  icon: Icons.hourglass_top_rounded,
                                  color: Colors.orange.shade700,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const AssignmentsScreen(initialFilter: 'in_progress'),
                                    ),
                                  ).then((_) => _loadDashboard()),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                          child: Row(
                            children: [
                              Expanded(
                                child: AppMetricCard(
                                  title: l10n.overdue,
                                  count: _stats?.overdueAssignments ?? 0,
                                  icon: Icons.warning_amber_rounded,
                                  color: Colors.red.shade600,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const AssignmentsScreen(initialFilter: 'overdue'),
                                    ),
                                  ).then((_) => _loadDashboard()),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: AppMetricCard(
                                  title: l10n.completed,
                                  count: _stats?.totalCompletedAssignments ?? 0,
                                  icon: Icons.check_circle_outline,
                                  color: Colors.green.shade600,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const AssignmentsScreen(initialFilter: 'completed'),
                                    ),
                                  ).then((_) => _loadDashboard()),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: AppSpacing.md),

                        // Quick Navigation Row (overflow-safe)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                          child: Row(
                            children: [
                              Expanded(
                                child: AppQuickActionButton(
                                  icon: Icons.school_outlined,
                                  label: l10n.courses,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const CoursesScreen()),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: AppQuickActionButton(
                                  icon: Icons.calendar_month_outlined,
                                  label: l10n.calendar,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const CalendarScreen()),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: AppQuickActionButton(
                                  icon: Icons.folder_outlined,
                                  label: l10n.files,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const FilesScreen()),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: AppQuickActionButton(
                                  icon: Icons.assignment_outlined,
                                  label: l10n.assignments,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const AssignmentsScreen()),
                                  ).then((_) => _loadDashboard()),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: AppSpacing.md),

                        // Upcoming Deadlines Section
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  l10n.upcomingDeadlines,
                                  style: AppTypography.titleMedium.copyWith(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const AssignmentsScreen()),
                                ).then((_) => _loadDashboard()),
                                child: Text(l10n.filterAll),
                              ),
                            ],
                          ),
                        ),

                        if (_stats == null || _stats!.upcomingAssignments.isEmpty)
                          EmptyStateWidget(
                            icon: Icons.task_alt,
                            title: isAr ? 'لا توجد تكاليف مستحقة' : 'No Upcoming Assignments',
                            subtitle: isAr
                                ? 'أحسنت! لا توجد أي تكاليف مستحقة حالياً.'
                                : 'Great job! No pending assignments due.',
                          )
                        else
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _stats!.upcomingAssignments.length,
                            itemBuilder: (context, index) {
                              final a = _stats!.upcomingAssignments[index];
                              return AssignmentCard(
                                assignment: a,
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => AssignmentDetailScreen(assignmentId: a.id)),
                                  ).then((_) => _loadDashboard());
                                },
                              );
                            },
                          ),

                        // Recent Announcements Section
                        if (_stats != null && _stats!.recentAnnouncements.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.md),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    l10n.recentAnnouncements,
                                    style: AppTypography.titleMedium.copyWith(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const AnnouncementsScreen()),
                                  ),
                                  child: Text(l10n.filterAll),
                                ),
                              ],
                            ),
                          ),
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _stats!.recentAnnouncements.take(3).length,
                            itemBuilder: (context, index) {
                              final ann = _stats!.recentAnnouncements[index];
                              final pColor = ann.priority == AnnouncementPriority.urgent
                                  ? Colors.red
                                  : (ann.priority == AnnouncementPriority.important
                                      ? Colors.orange
                                      : AppColors.primaryAccent);
                              return Card(
                                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: pColor.withValues(alpha: 0.12),
                                    child: Icon(Icons.campaign, color: pColor, size: 20),
                                  ),
                                  title: Text(
                                    ann.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.bodyMedium.copyWith(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  subtitle: Text(
                                    ann.content,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
                                  ),
                                  trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const AnnouncementsScreen()),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                        const SizedBox(height: AppSpacing.lg),
                      ],
                    ),
                  ),
      ),
    );
  }
}

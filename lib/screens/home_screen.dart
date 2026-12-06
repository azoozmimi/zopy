import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/config/api_config.dart';
import '../core/constants/api_endpoints.dart';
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
    final colorScheme = Theme.of(context).colorScheme;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final user = auth.user;

    return Scaffold(
      drawer: const MainDrawer(currentRoute: 'home'),
      appBar: AppBar(
        title: const Text('usitask'),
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
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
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
                          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF1E56A0), Color(0xFF122B63)],
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                            ),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundColor: Colors.white.withValues(alpha: 0.2),
                                child: Text(
                                  user != null && user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : 'U',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${l10n.welcome}، ${user?.fullName ?? ''}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      user?.cohortName ?? (isAr ? 'النظام الأكاديمي الموحد' : 'Unified Academic Hub'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.white.withValues(alpha: 0.85),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Quick Stats Grid
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            children: [
                              Expanded(
                                child: _buildMetricCard(
                                  title: l10n.pendingTasks,
                                  count: _stats?.totalPendingAssignments ?? 0,
                                  icon: Icons.pending_actions,
                                  color: colorScheme.primary,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const AssignmentsScreen(initialFilter: 'all')),
                                  ).then((_) => _loadDashboard()),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildMetricCard(
                                  title: l10n.dueSoon,
                                  count: _stats?.dueSoonAssignments ?? 0,
                                  icon: Icons.hourglass_top_rounded,
                                  color: Colors.orange.shade700,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => const AssignmentsScreen(initialFilter: 'in_progress')),
                                  ).then((_) => _loadDashboard()),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            children: [
                              Expanded(
                                child: _buildMetricCard(
                                  title: l10n.overdue,
                                  count: _stats?.overdueAssignments ?? 0,
                                  icon: Icons.warning_amber_rounded,
                                  color: Colors.red.shade600,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => const AssignmentsScreen(initialFilter: 'overdue')),
                                  ).then((_) => _loadDashboard()),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildMetricCard(
                                  title: l10n.completed,
                                  count: _stats?.totalCompletedAssignments ?? 0,
                                  icon: Icons.check_circle_outline,
                                  color: Colors.green.shade600,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => const AssignmentsScreen(initialFilter: 'completed')),
                                  ).then((_) => _loadDashboard()),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),

                        // Quick Navigation Row (overflow-safe)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: _buildQuickActionButton(
                                  icon: Icons.school_outlined,
                                  label: l10n.courses,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const CoursesScreen()),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: _buildQuickActionButton(
                                  icon: Icons.calendar_month_outlined,
                                  label: l10n.calendar,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const CalendarScreen()),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: _buildQuickActionButton(
                                  icon: Icons.folder_outlined,
                                  label: l10n.files,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const FilesScreen()),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: _buildQuickActionButton(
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

                        const SizedBox(height: 20),

                        // Upcoming Deadlines Section
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  l10n.upcomingDeadlines,
                                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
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
                            title: l10n.noUpcomingAssignments,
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
                          const SizedBox(height: 16),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    l10n.recentAnnouncements,
                                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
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
                                      : colorScheme.primary);
                              return Card(
                                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                                child: ListTile(
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const AnnouncementsScreen()),
                                  ),
                                  leading: CircleAvatar(
                                    backgroundColor: pColor.withValues(alpha: 0.12),
                                    child: Icon(Icons.campaign, color: pColor, size: 20),
                                  ),
                                  title: Text(
                                    ann.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                  subtitle: Text(
                                    ann.content,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
                                  ),
                                  trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                                ),
                              );
                            },
                          ),
                        ],

                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required int count,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$count',
                      style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: color),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: colorScheme.primary, size: 22),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

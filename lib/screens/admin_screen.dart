import 'package:flutter/material.dart';
import '../core/config/api_config.dart';
import '../core/constants/api_endpoints.dart';
import '../core/services/api_service.dart';
import '../core/utils/app_feedback.dart';
import '../l10n/app_localizations.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/main_drawer.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Map<String, dynamic>? _stats;
  List<dynamic> _users = [];
  List<dynamic> _hierarchy = [];
  List<dynamic> _auditLogs = [];
  bool _isLoading = true;
  String? _errorMessage;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadAdminData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAdminData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final results = await Future.wait([
        ApiService.get(ApiEndpoints.adminStats),
        ApiService.get(ApiEndpoints.adminUsers, queryParameters: {
          'search': _searchController.text.trim(),
        }),
        ApiService.get(ApiEndpoints.adminHierarchy),
        ApiService.get(ApiEndpoints.adminAuditLogs),
      ]);

      if (mounted) {
        setState(() {
          _stats = results[0].statusCode == 200 ? results[0].data as Map<String, dynamic> : null;
          _users = results[1].statusCode == 200 ? results[1].data as List<dynamic> : [];
          _hierarchy = results[2].statusCode == 200 ? results[2].data as List<dynamic> : [];
          _auditLogs = results[3].statusCode == 200 ? results[3].data as List<dynamic> : [];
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

  List<Map<String, dynamic>> _flattenCohorts() {
    final cohorts = <Map<String, dynamic>>[];
    for (final univ in _hierarchy) {
      for (final col in (univ['colleges'] as List<dynamic>? ?? [])) {
        for (final coh in (col['cohorts'] as List<dynamic>? ?? [])) {
          cohorts.add({
            'id': coh['id'],
            'name': '${coh['nameAr']} (${col['code'] ?? ''})',
          });
        }
      }
    }
    return cohorts;
  }

  List<Map<String, dynamic>> _flattenColleges() {
    final colleges = <Map<String, dynamic>>[];
    for (final univ in _hierarchy) {
      for (final col in (univ['colleges'] as List<dynamic>? ?? [])) {
        colleges.add({
          'id': col['id'],
          'name': '${col['nameAr']} (${univ['code'] ?? ''})',
        });
      }
    }
    return colleges;
  }

  Future<void> _showCreateUserDialog() async {
    final l10n = AppLocalizations.of(context)!;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final fullNameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final usernameCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    final studentIdCtrl = TextEditingController();
    String selectedRole = 'Student';
    final cohorts = _flattenCohorts();
    int? selectedCohortId = cohorts.isNotEmpty ? cohorts.first['id'] as int : null;
    bool isSaving = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(isAr ? 'إنشاء حساب مستخدم جديد' : 'Create User Account'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: fullNameCtrl,
                  decoration: InputDecoration(labelText: l10n.fullName),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(labelText: isAr ? 'البريد الإلكتروني' : 'Email'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: usernameCtrl,
                  decoration: InputDecoration(labelText: isAr ? 'اسم المستخدم' : 'Username'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: passwordCtrl,
                  obscureText: true,
                  decoration: InputDecoration(labelText: l10n.password),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: studentIdCtrl,
                  decoration: InputDecoration(labelText: '${l10n.studentId} (${isAr ? "اختياري" : "Optional"})'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedRole,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.role),
                  items: const [
                    DropdownMenuItem(value: 'Student', child: Text('Student (طالب)')),
                    DropdownMenuItem(value: 'Representative', child: Text('Representative (مندوب)')),
                    DropdownMenuItem(value: 'Admin', child: Text('Admin (مدير نظام)')),
                  ],
                  onChanged: (v) => setDialogState(() => selectedRole = v ?? 'Student'),
                ),
                if (cohorts.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int?>(
                    value: selectedCohortId,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: isAr ? 'الدفعة' : 'Cohort'),
                    items: cohorts
                        .map((c) => DropdownMenuItem<int?>(
                              value: c['id'] as int,
                              child: Text(c['name'] as String, overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) => setDialogState(() => selectedCohortId = v),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: isSaving ? null : () => Navigator.pop(ctx), child: Text(l10n.cancel)),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(90, 42)),
              onPressed: isSaving
                  ? null
                  : () async {
                      if (fullNameCtrl.text.trim().isEmpty ||
                          emailCtrl.text.trim().isEmpty ||
                          usernameCtrl.text.trim().isEmpty ||
                          passwordCtrl.text.length < 6) {
                        AppFeedback.showError(
                          this.context,
                          isAr ? 'تحقق من الحقول وكلمة المرور (6 خانات على الأقل)' : 'Fill required fields (password >= 6 chars)',
                        );
                        return;
                      }
                      setDialogState(() => isSaving = true);
                      try {
                        final res = await ApiService.post(
                          ApiEndpoints.adminUsers,
                          data: {
                            'fullName': fullNameCtrl.text.trim(),
                            'email': emailCtrl.text.trim(),
                            'username': usernameCtrl.text.trim(),
                            'password': passwordCtrl.text,
                            'studentId': studentIdCtrl.text.trim().isEmpty ? null : studentIdCtrl.text.trim(),
                            'roleName': selectedRole,
                            'cohortId': selectedCohortId,
                          },
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (res.statusCode == 200 && mounted) {
                          AppFeedback.showSuccess(this.context, isAr ? 'تم إنشاء الحساب بنجاح' : 'User created');
                          _loadAdminData();
                        }
                      } catch (e) {
                        if (ctx.mounted) setDialogState(() => isSaving = false);
                        if (mounted) AppFeedback.showError(this.context, ApiErrorHelper.formatError(e, isArabic: isAr));
                      }
                    },
              child: isSaving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCreateCohortDialog() async {
    final l10n = AppLocalizations.of(context)!;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final colleges = _flattenColleges();
    if (colleges.isEmpty) {
      AppFeedback.showError(context, isAr ? 'لا توجد كليات مسجلة' : 'No colleges found');
      return;
    }

    int selectedCollegeId = colleges.first['id'] as int;
    final nameArCtrl = TextEditingController();
    final nameEnCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final joinCtrl = TextEditingController();
    final yearCtrl = TextEditingController(text: '2026/2027');

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(isAr ? 'إضافة دفعة جديدة' : 'Add Cohort'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  value: selectedCollegeId,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: isAr ? 'الكلية' : 'College'),
                  items: colleges
                      .map((c) => DropdownMenuItem<int>(
                            value: c['id'] as int,
                            child: Text(c['name'] as String, overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedCollegeId = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(controller: nameArCtrl, decoration: InputDecoration(labelText: isAr ? 'اسم الدفعة (عربي)' : 'Name (Arabic)')),
                const SizedBox(height: 10),
                TextField(controller: nameEnCtrl, decoration: InputDecoration(labelText: isAr ? 'اسم الدفعة (إنجليزي)' : 'Name (English)')),
                const SizedBox(height: 10),
                TextField(controller: codeCtrl, decoration: InputDecoration(labelText: isAr ? 'الرمز (Code)' : 'Code')),
                const SizedBox(height: 10),
                TextField(controller: joinCtrl, decoration: InputDecoration(labelText: l10n.cohortJoiningCode)),
                const SizedBox(height: 10),
                TextField(controller: yearCtrl, decoration: InputDecoration(labelText: isAr ? 'العام الدراسي' : 'Academic Year')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l10n.cancel)),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(90, 42)),
              onPressed: () async {
                if (nameArCtrl.text.trim().isEmpty || joinCtrl.text.trim().isEmpty) return;
                try {
                  final res = await ApiService.post(
                    ApiEndpoints.createCohort,
                    data: {
                      'id': 0,
                      'collegeId': selectedCollegeId,
                      'nameAr': nameArCtrl.text.trim(),
                      'nameEn': nameEnCtrl.text.trim().isEmpty ? nameArCtrl.text.trim() : nameEnCtrl.text.trim(),
                      'code': codeCtrl.text.trim(),
                      'joiningCode': joinCtrl.text.trim().toUpperCase(),
                      'academicYear': yearCtrl.text.trim(),
                    },
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (res.statusCode == 200 && mounted) {
                    AppFeedback.showSuccess(this.context, isAr ? 'تم إنشاء الدفعة بنجاح' : 'Cohort created');
                    _loadAdminData();
                  }
                } catch (e) {
                  if (mounted) AppFeedback.showError(this.context, ApiErrorHelper.formatError(e, isArabic: isAr));
                }
              },
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCreateCourseDialog() async {
    final l10n = AppLocalizations.of(context)!;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final cohorts = _flattenCohorts();
    if (cohorts.isEmpty) {
      AppFeedback.showError(context, isAr ? 'أنشئ دفعة أولاً' : 'Create a cohort first');
      return;
    }

    int selectedCohortId = cohorts.first['id'] as int;
    final nameArCtrl = TextEditingController();
    final nameEnCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final doctorCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(isAr ? 'إضافة مقرر دراسي' : 'Add Course'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  value: selectedCohortId,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: isAr ? 'الدفعة' : 'Cohort'),
                  items: cohorts
                      .map((c) => DropdownMenuItem<int>(
                            value: c['id'] as int,
                            child: Text(c['name'] as String, overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedCohortId = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(controller: nameArCtrl, decoration: InputDecoration(labelText: isAr ? 'اسم المقرر (عربي)' : 'Course Name (AR)')),
                const SizedBox(height: 10),
                TextField(controller: nameEnCtrl, decoration: InputDecoration(labelText: isAr ? 'اسم المقرر (إنجليزي)' : 'Course Name (EN)')),
                const SizedBox(height: 10),
                TextField(controller: codeCtrl, decoration: InputDecoration(labelText: isAr ? 'رمز المقرر (مثل CS405)' : 'Course Code')),
                const SizedBox(height: 10),
                TextField(controller: doctorCtrl, decoration: InputDecoration(labelText: isAr ? 'أستاذ المقرر' : 'Instructor')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l10n.cancel)),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(90, 42)),
              onPressed: () async {
                if (nameArCtrl.text.trim().isEmpty || codeCtrl.text.trim().isEmpty) return;
                try {
                  final res = await ApiService.post(
                    ApiEndpoints.createCourse,
                    data: {
                      'id': 0,
                      'cohortId': selectedCohortId,
                      'nameAr': nameArCtrl.text.trim(),
                      'nameEn': nameEnCtrl.text.trim().isEmpty ? nameArCtrl.text.trim() : nameEnCtrl.text.trim(),
                      'code': codeCtrl.text.trim().toUpperCase(),
                      'doctorName': doctorCtrl.text.trim(),
                    },
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (res.statusCode == 200 && mounted) {
                    AppFeedback.showSuccess(this.context, isAr ? 'تم إضافة المقرر بنجاح' : 'Course created');
                    _loadAdminData();
                  }
                } catch (e) {
                  if (mounted) AppFeedback.showError(this.context, ApiErrorHelper.formatError(e, isArabic: isAr));
                }
              },
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _changeRoleDialog(int userId, String currentRole) async {
    String selectedRole = currentRole;
    final l10n = AppLocalizations.of(context)!;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(l10n.changeRole),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RadioListTile<String>(
                title: const Text('طالب (Student)'),
                value: 'Student',
                groupValue: selectedRole,
                onChanged: (v) => setDialogState(() => selectedRole = v!),
              ),
              RadioListTile<String>(
                title: const Text('مندوب دفعة (Representative)'),
                value: 'Representative',
                groupValue: selectedRole,
                onChanged: (v) => setDialogState(() => selectedRole = v!),
              ),
              RadioListTile<String>(
                title: const Text('مدير نظام (Admin)'),
                value: 'Admin',
                groupValue: selectedRole,
                onChanged: (v) => setDialogState(() => selectedRole = v!),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(84, 42)),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );

    if (confirm == true) {
      try {
        final res = await ApiService.post(
          ApiEndpoints.assignUserRole(userId),
          data: {'roleName': selectedRole},
        );
        if (res.statusCode == 200) {
          _loadAdminData();
          if (mounted) {
            AppFeedback.showSuccess(context, isAr ? 'تم تحديث دور المستخدم بنجاح' : 'Role updated');
          }
        }
      } catch (e) {
        if (mounted) AppFeedback.showError(context, ApiErrorHelper.formatError(e, isArabic: isAr));
      }
    }
  }

  Future<void> _toggleUserActive(int userId, bool currentStatus) async {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    try {
      final res = await ApiService.post(
        ApiEndpoints.updateUserStatus(userId),
        data: {'isActive': !currentStatus},
      );
      if (res.statusCode == 200) {
        _loadAdminData();
        if (mounted) {
          AppFeedback.showSuccess(
            context,
            !currentStatus ? (isAr ? 'تم تفعيل الحساب' : 'Account activated') : (isAr ? 'تم تعطيل الحساب' : 'Account deactivated'),
          );
        }
      }
    } catch (e) {
      if (mounted) AppFeedback.showError(context, ApiErrorHelper.formatError(e, isArabic: isAr));
    }
  }

  Widget _buildStatsBar(bool isAr) {
    if (_stats == null) return const SizedBox.shrink();
    final colorScheme = Theme.of(context).colorScheme;

    final items = [
      (label: isAr ? 'المستخدمون' : 'Users', value: '${_stats!['totalUsers'] ?? 0}', icon: Icons.people),
      (label: isAr ? 'الدفعات' : 'Cohorts', value: '${_stats!['totalCohorts'] ?? 0}', icon: Icons.groups),
      (label: isAr ? 'المقررات' : 'Courses', value: '${_stats!['totalCourses'] ?? 0}', icon: Icons.menu_book),
      (label: isAr ? 'التكاليف' : 'Tasks', value: '${_stats!['totalAssignments'] ?? 0}', icon: Icons.assignment),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      child: Row(
        children: items
            .map(
              (item) => Expanded(
                child: Card(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                    child: Column(
                      children: [
                        Icon(item.icon, size: 18, color: colorScheme.primary),
                        const SizedBox(height: 4),
                        Text(item.value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 10.5, color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      drawer: const MainDrawer(currentRoute: 'admin'),
      appBar: AppBar(
        title: Text(l10n.admin),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_alt_1_outlined),
            tooltip: isAr ? 'إضافة مستخدم' : 'Create User',
            onPressed: _showCreateUserDialog,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAdminData,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(icon: const Icon(Icons.people_alt_outlined), text: l10n.userManagement),
            Tab(icon: const Icon(Icons.account_tree_outlined), text: l10n.academicHierarchy),
            Tab(icon: const Icon(Icons.history_outlined), text: l10n.auditLogs),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null && _users.isEmpty && _hierarchy.isEmpty
              ? EmptyStateWidget(
                  icon: Icons.cloud_off_rounded,
                  title: isAr ? 'تعذر تحميل بيانات الإدارة' : 'Failed to Load Admin Data',
                  subtitle: _errorMessage,
                  buttonText: l10n.retry,
                  onButtonPressed: _loadAdminData,
                )
              : Column(
                  children: [
                    _buildStatsBar(isAr),
                    Expanded(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          // Tab 1: Users Management
                          Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(12),
                                child: TextField(
                                  controller: _searchController,
                                  decoration: InputDecoration(
                                    hintText: isAr ? 'بحث باسم المستخدم أو البريد...' : 'Search by username or email...',
                                    prefixIcon: const Icon(Icons.search),
                                    suffixIcon: IconButton(
                                      icon: const Icon(Icons.clear),
                                      onPressed: () {
                                        _searchController.clear();
                                        _loadAdminData();
                                      },
                                    ),
                                  ),
                                  onSubmitted: (_) => _loadAdminData(),
                                ),
                              ),
                              Expanded(
                                child: RefreshIndicator(
                                  onRefresh: _loadAdminData,
                                  child: _users.isEmpty
                                      ? ListView(
                                          children: [
                                            Center(
                                              child: Padding(
                                                padding: const EdgeInsets.all(32),
                                                child: Text(isAr ? 'لا يوجد مستخدمون مطابقون' : 'No matching users'),
                                              ),
                                            ),
                                          ],
                                        )
                                      : ListView.builder(
                                          itemCount: _users.length,
                                          itemBuilder: (context, index) {
                                            final u = _users[index];
                                            final isActive = u['isActive'] as bool? ?? true;
                                            final role = u['role'] as String? ?? 'Student';

                                            return Card(
                                              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                              child: ListTile(
                                                leading: CircleAvatar(
                                                  backgroundColor: isActive
                                                      ? colorScheme.primary.withValues(alpha: 0.14)
                                                      : Colors.red.withValues(alpha: 0.14),
                                                  child: Icon(
                                                    isActive ? Icons.person : Icons.person_off,
                                                    color: isActive ? colorScheme.primary : Colors.red.shade700,
                                                  ),
                                                ),
                                                title: Text(
                                                  u['fullName'] as String? ?? '',
                                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                                ),
                                                subtitle: Text('${u['email']} • $role\n${u['cohortName'] ?? ""}'),
                                                isThreeLine: true,
                                                trailing: PopupMenuButton<String>(
                                                  onSelected: (val) {
                                                    if (val == 'role') {
                                                      _changeRoleDialog(u['id'] as int, role);
                                                    } else if (val == 'status') {
                                                      _toggleUserActive(u['id'] as int, isActive);
                                                    }
                                                  },
                                                  itemBuilder: (ctx) => [
                                                    PopupMenuItem(value: 'role', child: Text(l10n.changeRole)),
                                                    PopupMenuItem(
                                                      value: 'status',
                                                      child: Text(isActive
                                                          ? (isAr ? 'تعطيل الحساب' : 'Deactivate')
                                                          : (isAr ? 'تفعيل الحساب' : 'Activate')),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                ),
                              ),
                            ],
                          ),

                          // Tab 2: Academic Hierarchy
                          Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
                                        onPressed: _showCreateCohortDialog,
                                        icon: const Icon(Icons.group_add_outlined, size: 18),
                                        label: Text(isAr ? 'إضافة دفعة' : 'Add Cohort', style: const TextStyle(fontSize: 13)),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
                                        onPressed: _showCreateCourseDialog,
                                        icon: const Icon(Icons.library_add_outlined, size: 18),
                                        label: Text(isAr ? 'إضافة مقرر' : 'Add Course', style: const TextStyle(fontSize: 13)),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: _hierarchy.isEmpty
                                    ? EmptyStateWidget(
                                        icon: Icons.account_tree_outlined,
                                        title: l10n.academicHierarchy,
                                        subtitle: isAr
                                            ? 'الجامعات والكليات والدفعات والمقررات المسجلة.'
                                            : 'Registered universities, colleges, cohorts, and courses.',
                                      )
                                    : RefreshIndicator(
                                        onRefresh: _loadAdminData,
                                        child: ListView.builder(
                                          padding: const EdgeInsets.all(12),
                                          itemCount: _hierarchy.length,
                                          itemBuilder: (context, index) {
                                            final univ = _hierarchy[index];
                                            final colleges = univ['colleges'] as List<dynamic>? ?? [];

                                            return Card(
                                              margin: const EdgeInsets.only(bottom: 12),
                                              child: ExpansionTile(
                                                leading: Icon(Icons.account_balance, color: colorScheme.primary),
                                                title: Text(univ['nameAr'] as String? ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                                                subtitle: Text(univ['code'] as String? ?? ''),
                                                children: colleges.map((col) {
                                                  final cohorts = col['cohorts'] as List<dynamic>? ?? [];
                                                  return Padding(
                                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                                    child: ExpansionTile(
                                                      leading: const Icon(Icons.school, color: Colors.indigo),
                                                      title: Text(col['nameAr'] as String? ?? ''),
                                                      subtitle: Text(col['code'] as String? ?? ''),
                                                      children: cohorts.map((coh) {
                                                        final courses = coh['courses'] as List<dynamic>? ?? [];
                                                        return Padding(
                                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                                          child: Column(
                                                            crossAxisAlignment: CrossAxisAlignment.start,
                                                            children: [
                                                              Text(
                                                                'الدفعة: ${coh['nameAr']} (رمز الانضمام: ${coh['joiningCode']})',
                                                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                                              ),
                                                              const SizedBox(height: 6),
                                                              ...courses.map((cr) => Padding(
                                                                    padding: const EdgeInsets.only(left: 12, bottom: 4),
                                                                    child: Text(
                                                                      '• ${cr['code']}: ${cr['nameAr']} (${cr['doctorName']})',
                                                                      style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
                                                                    ),
                                                                  )),
                                                              const Divider(),
                                                            ],
                                                          ),
                                                        );
                                                      }).toList(),
                                                    ),
                                                  );
                                                }).toList(),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                              ),
                            ],
                          ),

                          // Tab 3: Audit Logs
                          RefreshIndicator(
                            onRefresh: _loadAdminData,
                            child: _auditLogs.isEmpty
                                ? ListView(
                                    children: [
                                      Center(
                                        child: Padding(
                                          padding: const EdgeInsets.all(32),
                                          child: Text(isAr ? 'لا توجد سجلات تدقيق حالياً' : 'No audit logs yet'),
                                        ),
                                      ),
                                    ],
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.all(12),
                                    itemCount: _auditLogs.length,
                                    itemBuilder: (context, index) {
                                      final log = _auditLogs[index];
                                      return Card(
                                        margin: const EdgeInsets.symmetric(vertical: 4),
                                        child: ListTile(
                                          leading: Icon(Icons.security, color: colorScheme.primary),
                                          title: Text(log['action'] as String? ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                                          subtitle: Text('${log['details']}\nبواسطة: ${log['userName']} • ${log['timestampUtc']}'),
                                          isThreeLine: true,
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}

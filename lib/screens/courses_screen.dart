import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/design/design_system.dart';
import '../l10n/app_localizations.dart';
import '../providers/assignment_provider.dart';
import '../providers/course_provider.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/main_drawer.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CourseProvider>().fetchCourses();
      context.read<AssignmentProvider>().fetchAssignments();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final courseProvider = context.watch<CourseProvider>();
    final assignmentProvider = context.watch<AssignmentProvider>();
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      drawer: const MainDrawer(currentRoute: 'courses'),
      appBar: AppBar(
        title: Text(l10n.courses),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => courseProvider.fetchCourses(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => courseProvider.fetchCourses(),
        child: courseProvider.isLoading
            ? const Center(child: CircularProgressIndicator())
            : courseProvider.courses.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      EmptyStateWidget(
                        icon: Icons.school_outlined,
                        title: isAr ? 'لا توجد مقررات دراسية' : 'No Academic Courses',
                        subtitle: isAr
                            ? 'لم يتم تسجيل أي مقررات لهذه الدفعة الأكاديمية بعد.'
                            : 'No academic courses registered for this academic batch yet.',
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: courseProvider.courses.length,
                    itemBuilder: (context, index) {
                      final c = courseProvider.courses[index];
                      final courseAssignments = assignmentProvider.assignments
                          .where((a) => a.courseId == c.id)
                          .toList();

                      return AppCard(
                        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                    vertical: AppSpacing.xs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLight,
                                    borderRadius: BorderRadius.circular(AppBorderRadius.small),
                                  ),
                                  child: Text(
                                    c.code,
                                    style: AppTypography.titleSmall.copyWith(
                                      color: AppColors.primaryDark,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                    vertical: AppSpacing.xs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.shade50,
                                    borderRadius: BorderRadius.circular(AppBorderRadius.small),
                                  ),
                                  child: Text(
                                    '${courseAssignments.length} ${l10n.assignments}',
                                    style: AppTypography.labelMedium.copyWith(
                                      color: Colors.blue.shade800,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              c.localizedName(isAr ? 'ar' : 'en'),
                              style: AppTypography.titleMedium.copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              children: [
                                Icon(
                                  Icons.person_pin,
                                  size: 16,
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Expanded(
                                  child: Text(
                                    c.doctorName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}

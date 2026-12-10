import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/design/design_system.dart';
import '../core/services/api_service.dart';
import '../l10n/app_localizations.dart';
import '../models/assignment.dart';
import '../providers/assignment_provider.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/main_drawer.dart';

class FilesScreen extends StatefulWidget {
  const FilesScreen({super.key});

  @override
  State<FilesScreen> createState() => _FilesScreenState();
}

class _FilesScreenState extends State<FilesScreen> {
  String? _downloadingFileName;
  double _progress = 0.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AssignmentProvider>().fetchAssignments();
    });
  }

  Future<void> _download(AssignmentAttachment att) async {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    setState(() {
      _downloadingFileName = att.fileName;
      _progress = 0.0;
    });

    final file = await ApiService.downloadFile(
      att.downloadUrl,
      att.fileName,
      onProgress: (rec, total) {
        if (total > 0 && mounted) {
          setState(() => _progress = rec / total);
        }
      },
    );

    if (mounted) {
      setState(() => _downloadingFileName = null);
      if (file != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isAr ? 'تم تنزيل ${att.fileName} بنجاح' : 'Downloaded ${att.fileName} successfully',
            ),
            backgroundColor: Colors.green.shade700,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isAr ? 'فشل تنزيل الملف' : 'Failed to download file'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  IconData _getFileIcon(String ext) {
    switch (ext.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'doc':
      case 'docx':
        return Icons.description;
      case 'ppt':
      case 'pptx':
        return Icons.slideshow;
      case 'xls':
      case 'xlsx':
        return Icons.table_chart;
      case 'zip':
      case 'rar':
        return Icons.folder_zip;
      case 'png':
      case 'jpg':
      case 'jpeg':
        return Icons.image;
      default:
        return Icons.insert_drive_file;
    }
  }

  Color _getFileColor(String ext) {
    switch (ext.toLowerCase()) {
      case 'pdf':
        return AppColors.warningDark;
      case 'doc':
      case 'docx':
        return AppColors.primaryAccent;
      case 'ppt':
      case 'pptx':
        return Colors.orange;
      case 'xls':
      case 'xlsx':
        return AppColors.secondaryDark;
      case 'zip':
      case 'rar':
        return Colors.purple;
      default:
        return Colors.teal;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final assignmentProvider = context.watch<AssignmentProvider>();
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    // Collect all attachments across assignments
    final allAttachments = <Map<String, dynamic>>[];
    for (final a in assignmentProvider.assignments) {
      for (final att in a.attachments) {
        allAttachments.add({
          'attachment': att,
          'assignmentTitle': a.title,
          'courseCode': a.courseCode,
        });
      }
    }

    return Scaffold(
      drawer: const MainDrawer(currentRoute: 'files'),
      appBar: AppBar(
        title: Text(l10n.files),
      ),
      body: RefreshIndicator(
        onRefresh: () => assignmentProvider.fetchAssignments(),
        child: allAttachments.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  EmptyStateWidget(
                    icon: Icons.folder_open_outlined,
                    title: isAr ? 'لا توجد مرفقات حالياً' : 'No Files Available',
                    subtitle: isAr
                        ? 'الملفات والمستندات المرفقة بالتكاليف ستظهر هنا تلقائياً لسهولة الوصول إليها.'
                        : 'Files and documents attached to assignments will appear here automatically.',
                  ),
                ],
              )
            : ListView.builder(
                padding: const EdgeInsets.all(AppSpacing.md),
                itemCount: allAttachments.length,
                itemBuilder: (context, index) {
                  final item = allAttachments[index];
                  final att = item['attachment'] as AssignmentAttachment;
                  final assignmentTitle = item['assignmentTitle'] as String;
                  final courseCode = item['courseCode'] as String;

                  final ext = att.fileName.contains('.') ? att.fileName.split('.').last : '';
                  final icon = _getFileIcon(ext);
                  final color = _getFileColor(ext);
                  final sizeMb = (att.fileSize / (1024 * 1024)).toStringAsFixed(2);
                  final isDownloading = _downloadingFileName == att.fileName;

                  return AppCard(
                    margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                    child: ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(AppBorderRadius.small),
                        ),
                        child: Icon(icon, color: color, size: 28),
                      ),
                      title: Text(
                        att.fileName,
                        style: AppTypography.bodyMedium.copyWith(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 2),
                          Text(
                            '$courseCode • $assignmentTitle',
                            style: AppTypography.bodySmall.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            '$sizeMb MB • ${ext.toUpperCase()}',
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColors.neutralMedium,
                            ),
                          ),
                        ],
                      ),
                      trailing: isDownloading
                          ? SizedBox(
                              width: 28,
                              height: 28,
                              child: CircularProgressIndicator(
                                value: _progress > 0 ? _progress : null,
                                strokeWidth: 2.5,
                              ),
                            )
                          : IconButton(
                              icon: const Icon(Icons.download_rounded, color: AppColors.primaryMedium),
                              onPressed: () => _download(att),
                            ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

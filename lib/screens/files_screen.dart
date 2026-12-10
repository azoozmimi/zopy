import 'package:flutter/material.dart';
import 'package:provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/file_provider.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/main_drawer.dart';
import '../core/design/design_system.dart';

class FilesScreen extends StatefulWidget {
  const FilesScreen({super.key});

  @override
  State<FilesScreen> createState() => _FilesScreenState();
}

class _FilesScreenState extends State<FilesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FileProvider>().fetchFiles();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final fileProvider = context.watch<FileProvider>();
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      drawer: const MainDrawer(currentRoute: 'files'),
      appBar: AppBar(
        title: Text(l10n.files),
        actions: [
          IconButton(
            icon: const Icon(Icons.upload),
            onPressed: () {
              // Upload functionality
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<FileProvider>().fetchFiles(),
        child: fileProvider.isLoading
            ? const Center(child: CircularProgressIndicator())
            : fileProvider.files.isEmpty
                ? EmptyStateWidget.emptyState(
                    icon: Icons.folder_open,
                    title: isAr ? 'لا توجد ملفات' : 'No Files',
                    subtitle: isAr
                        ? 'لا توجد ملفات تم تحميلها حتى الآن.'
                        : 'No files have been uploaded yet.',
                    buttonText: isAr ? 'موافق' : 'OK',
                    onButtonPressed: () {},
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: fileProvider.files.length,
                    itemBuilder: (context, index) {
                      final f = fileProvider.files[index];

                      return AppCard(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Row(
                            children: [
                              // File type icon
                              Container(
                                padding: const EdgeInsets.all(AppSpacing.sm),
                                decoration: BoxDecoration(
                                  color: _getFileTypeColor(extension: f.extension).withValues(alpha: 0.1),
                                  borderRadius: BorderRadiusRadiusRadius(AppBorderRadius.small),
                                ),
                                child: Icon(
                                  _getFileTypeIcon(extension: f.extension),
                                  color: _getFileTypeColor(extension: f.extension),
                                  size: 28,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                                    Text(
                                      f.formattedName ?? f.originalFileName,
                                      style: AppTypography.bodyMedium.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      '${f.fileSizeDisplay} - ${_getDateText(createdAt: f.createdAtUtc, isAr: isAr)}',
                                      style: AppTypography.labelSmall.copyWith(
                                        color: AppColors.neutralMedium,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Spacer(),
                              // Action buttons
                              PopupMenuButton<String>(
                                onSelected: (value) {
                                  // Action selected
                                },
                                itemBuilder: (context) => [
                                  PopupMenuItem(
                                    value: 'download',
                                    child: Row(
                                      children: [
                                        Icon(Icons.download, size: 16),
                                        const SizedBox(width: 6),
                                        Text(l10n.download),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Row(
                                      children: [
                                        Icon(Icons.delete, size: 16, color: Colors.red),
                                        const SizedBox(width: 6),
                                        Text(l10n.delete),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }

  Color _getFileTypeColor({required String extension}) {
    final lowerExt = extension.toLowerCase();
    if (lowerExt.endsWith('.pdf')) return AppColors.primaryAccent;
    if (lowerExt.endsWith('.doc') || lowerExt.endsWith('.docx')) return Colors.blue;
    if (lowerExt.endsWith('.xlsx') || lowerExt.endsWith('.xls')) return Colors.green;
    if (lowerExt.endsWith('.ppt') || lowerExt.endsWith('.pptx')) return Colors.purple;
    if (lowerExt.endsWith('.zip') || lowerExt.endsWith('.rar')) return Colors.orange;
    if (lowerExt.endsWith('.jpg') || lowerExt.endsWith('.jpeg')) return Colors.deepOrange;
    if (lowerExt.endsWith('.png')) return Colors.teal;
    if (lowerExt.endsWith('.txt')) return AppColors.neutralDark;
    return AppColors.neutralMedium;
  }

  IconData _getFileTypeIcon({required String extension}) {
    final lowerExt = extension.toLowerCase();
    if (lowerExt.endsWith('.pdf')) return Icons.picture_as_pdf;
    if (lowerExt.endsWith('.doc') || lowerExt.endsWith('.docx')) return Icons.description;
    if (lowerExt.endsWith('.xlsx') || lowerExt.endsWith('.xls')) return Icons.table_chart;
    if (lowerExt.endsWith('.ppt') || lowerExt.endsWith('.pptx')) return Icons.presentation;
    if (lowerExt.endsWith('.zip') || lowerExt.endsWith('.rar')) return Icons.upload_file;
    if (lowerExt.endsWith('.jpg') || lowerExt.endsWith('.jpeg')) return Icons.image;
    if (lowerExt.endsWith('.png')) return Icons.image;
    if (lowerExt.endsWith('.txt')) return Icons.remove;
    return Icons.insert_drive_file;
  }

  String _getDateText({required DateTime createdAtUtc, required bool isAr}) {
    if (isAr) {
      return '${createdAtUtc.day}/${createdAtUtc.month}/${createdAtUtc.year}';
    } else {
      return '${createdAtUtc.month}/${createdAtUtc.day}/${createdAtUtc.year}';
    }
  }
}
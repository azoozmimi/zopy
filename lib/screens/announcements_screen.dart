import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../core/services/api_service.dart';
import '../core/utils/app_feedback.dart';
import '../l10n/app_localizations.dart';
import '../models/announcement.dart';
import '../providers/announcement_provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/main_drawer.dart';

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  String? _downloadingFileName;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AnnouncementProvider>().fetchAnnouncements();
    });
  }

  Future<void> _downloadAttachment(String url, String fileName) async {
    setState(() => _downloadingFileName = fileName);
    final file = await ApiService.downloadFile(url, fileName);
    if (!mounted) return;
    setState(() => _downloadingFileName = null);
    if (file != null) {
      AppFeedback.showSuccess(context, 'تم تنزيل $fileName بنجاح');
    } else {
      AppFeedback.showError(context, 'فشل تنزيل الملف');
    }
  }

  void _showCreateAnnouncementDialog() {
    final titleController = TextEditingController();
    final contentController = TextEditingController();
    AnnouncementPriority selectedPriority = AnnouncementPriority.normal;
    File? pickedAttachment;
    final l10n = AppLocalizations.of(context)!;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(l10n.createAnnouncement),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: titleController,
                  decoration: InputDecoration(labelText: l10n.announcementTitle),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: contentController,
                  maxLines: 3,
                  decoration: InputDecoration(labelText: l10n.announcementContent),
                ),
                const SizedBox(height: 14),
                Text(l10n.priority, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                DropdownButtonFormField<AnnouncementPriority>(
                  value: selectedPriority,
                  isExpanded: true,
                  items: [
                    DropdownMenuItem(value: AnnouncementPriority.normal, child: Text(l10n.priorityNormal)),
                    DropdownMenuItem(value: AnnouncementPriority.important, child: Text(l10n.priorityImportant)),
                    DropdownMenuItem(value: AnnouncementPriority.urgent, child: Text(l10n.priorityUrgent)),
                  ],
                  onChanged: (val) {
                    if (val != null) setDialogState(() => selectedPriority = val);
                  },
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
                  icon: const Icon(Icons.attach_file, size: 18),
                  label: Text(
                    pickedAttachment != null
                        ? pickedAttachment!.path.split(Platform.pathSeparator).last
                        : (isAr ? 'إرفاق ملف (اختياري)' : 'Attach File (Optional)'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                  onPressed: () async {
                    final res = await FilePicker.pickFiles();
                    if (res != null && res.files.single.path != null) {
                      setDialogState(() {
                        pickedAttachment = File(res.files.single.path!);
                      });
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: isSubmitting ? null : () => Navigator.pop(ctx), child: Text(l10n.cancel)),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(90, 42)),
              onPressed: isSubmitting
                  ? null
                  : () async {
                      if (titleController.text.trim().isEmpty || contentController.text.trim().isEmpty) return;
                      setDialogState(() => isSubmitting = true);
                      final success = await context.read<AnnouncementProvider>().createAnnouncement(
                            title: titleController.text.trim(),
                            content: contentController.text.trim(),
                            priority: selectedPriority,
                            attachment: pickedAttachment,
                          );
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted) {
                        if (success) {
                          AppFeedback.showSuccess(context, isAr ? 'تم نشر الإعلان بنجاح' : 'Announcement published');
                        } else {
                          AppFeedback.showError(context, isAr ? 'تعذر نشر الإعلان' : 'Failed to publish announcement');
                        }
                      }
                    },
              child: isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmCancelAnnouncement(Announcement item) async {
    final l10n = AppLocalizations.of(context)!;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.cancel),
        content: Text(isAr ? 'هل تريد إلغاء الإعلان "${item.title}"؟' : 'Cancel announcement "${item.title}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      final success = await context.read<AnnouncementProvider>().cancelAnnouncement(item.id);
      if (mounted) {
        if (success) {
          AppFeedback.showSuccess(context, isAr ? 'تم إلغاء الإعلان' : 'Announcement cancelled');
        } else {
          AppFeedback.showError(context, isAr ? 'تعذر إلغاء الإعلان' : 'Failed to cancel announcement');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final announcementProvider = context.watch<AnnouncementProvider>();
    final auth = context.watch<AuthProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final dateFormat = DateFormat('yyyy-MM-dd • hh:mm a');

    return Scaffold(
      drawer: const MainDrawer(currentRoute: 'announcements'),
      appBar: AppBar(
        title: Text(l10n.announcements),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => announcementProvider.fetchAnnouncements(),
          ),
        ],
      ),
      floatingActionButton: auth.user?.isRepresentative == true
          ? FloatingActionButton.extended(
              onPressed: _showCreateAnnouncementDialog,
              icon: const Icon(Icons.campaign),
              label: Text(l10n.createAnnouncement),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () => announcementProvider.fetchAnnouncements(),
        child: announcementProvider.isLoading
            ? const Center(child: CircularProgressIndicator())
            : announcementProvider.errorMessage != null && announcementProvider.announcements.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      EmptyStateWidget(
                        icon: Icons.cloud_off_rounded,
                        title: isAr ? 'تعذر تحميل الإعلانات' : 'Failed to Load Announcements',
                        subtitle: announcementProvider.errorMessage,
                        buttonText: l10n.retry,
                        onButtonPressed: () => announcementProvider.fetchAnnouncements(),
                      ),
                    ],
                  )
                : announcementProvider.announcements.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          EmptyStateWidget(
                            icon: Icons.campaign_outlined,
                            title: l10n.noAnnouncements,
                            subtitle: isAr
                                ? 'لم يتم نشر أي إعلانات أكاديمية لهذه الدفعة بعد.'
                                : 'No academic announcements have been published yet.',
                          ),
                        ],
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: announcementProvider.announcements.length,
                        itemBuilder: (context, index) {
                          final item = announcementProvider.announcements[index];

                          final priorityColor = item.priority == AnnouncementPriority.urgent
                              ? Colors.red
                              : (item.priority == AnnouncementPriority.important ? Colors.orange : colorScheme.primary);

                          final priorityLabel = item.priority == AnnouncementPriority.urgent
                              ? l10n.priorityUrgent
                              : (item.priority == AnnouncementPriority.important
                                  ? l10n.priorityImportant
                                  : l10n.priorityNormal);

                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 6),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(color: priorityColor.withValues(alpha: 0.35), width: 1),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: priorityColor.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          priorityLabel,
                                          style: TextStyle(
                                            color: priorityColor,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      Flexible(
                                        child: Text(
                                          dateFormat.format(item.publicationDateUtc.toLocal()),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    item.title,
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    item.content,
                                    style: TextStyle(
                                      fontSize: 14,
                                      height: 1.45,
                                      color: colorScheme.onSurface.withValues(alpha: 0.88),
                                    ),
                                  ),
                                  if (item.attachments.isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: item.attachments.map((att) {
                                        final isDownloading = _downloadingFileName == att.fileName;
                                        return ActionChip(
                                          avatar: isDownloading
                                              ? const SizedBox(
                                                  width: 14,
                                                  height: 14,
                                                  child: CircularProgressIndicator(strokeWidth: 2),
                                                )
                                              : Icon(Icons.download, size: 16, color: colorScheme.primary),
                                          label: Text(att.fileName, overflow: TextOverflow.ellipsis),
                                          onPressed: isDownloading
                                              ? null
                                              : () => _downloadAttachment(att.downloadUrl, att.fileName),
                                        );
                                      }).toList(),
                                    ),
                                  ],
                                  const Divider(height: 20),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Row(
                                          children: [
                                            CircleAvatar(
                                              radius: 12,
                                              backgroundColor: colorScheme.primary.withValues(alpha: 0.14),
                                              child: Icon(Icons.person, size: 14, color: colorScheme.primary),
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                item.createdByUserName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (auth.user?.isRepresentative == true && !item.isCancelled)
                                        TextButton.icon(
                                          style: TextButton.styleFrom(foregroundColor: Colors.red),
                                          icon: const Icon(Icons.delete_outline, size: 16),
                                          label: Text(l10n.cancel, style: const TextStyle(fontSize: 12)),
                                          onPressed: () => _confirmCancelAnnouncement(item),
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
}

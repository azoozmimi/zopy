import 'package:flutter/material.dart';
import '../../core/config/api_config.dart';
import '../../core/services/api_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/utils/app_feedback.dart';

class ServerConfigDialog {
  ServerConfigDialog._();

  static Future<void> show(BuildContext context, {VoidCallback? onSaved}) async {
    final controller = TextEditingController(text: ApiConfig.baseUrl);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    bool isTesting = false;
    bool? testOk;
    String? testMessage;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.dns_outlined, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isAr ? 'إعداد عنوان الخادم' : 'Server Configuration',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isAr
                      ? 'يمكنك تعديل رابط الاتصال بالخادم عند تحديث النطاق أو رابط Cloudflare Tunnel، دون التأثير على بياناتك.'
                      : 'Update the backend API URL when changing domains or tunnel links without losing your data.',
                  style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: controller,
                  keyboardType: TextInputType.url,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: 'API Base URL',
                    hintText: ApiConfig.defaultBaseUrl,
                    prefixIcon: const Icon(Icons.link),
                  ),
                ),
                const SizedBox(height: 10),
                if (testMessage != null)
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: (testOk == true ? Colors.green : Colors.red).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: (testOk == true ? Colors.green : Colors.red).withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          testOk == true ? Icons.check_circle : Icons.warning_amber_rounded,
                          size: 18,
                          color: testOk == true ? Colors.green.shade700 : Colors.red.shade700,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            testMessage!,
                            style: TextStyle(
                              fontSize: 12,
                              color: testOk == true ? Colors.green.shade800 : Colors.red.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                        icon: isTesting
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.wifi_tethering, size: 18),
                        label: Text(isAr ? 'اختبار الاتصال' : 'Test', style: const TextStyle(fontSize: 12)),
                        onPressed: isTesting
                            ? null
                            : () async {
                                setDialogState(() {
                                  isTesting = true;
                                  testMessage = null;
                                });
                                final res = await ApiService.checkServerHealth(controller.text);
                                if (ctx.mounted) {
                                  setDialogState(() {
                                    isTesting = false;
                                    testOk = res.ok;
                                    testMessage = res.message;
                                  });
                                }
                              },
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () {
                        controller.text = ApiConfig.defaultBaseUrl;
                        setDialogState(() {
                          testOk = null;
                          testMessage = null;
                        });
                      },
                      child: Text(isAr ? 'الافتراضي' : 'Default', style: const TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(isAr ? 'إلغاء' : 'Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(96, 42)),
              onPressed: () async {
                final raw = controller.text.trim();
                if (!ApiConfig.isValidHttpUrl(raw)) {
                  setDialogState(() {
                    testOk = false;
                    testMessage = isAr
                        ? 'يرجى إدخال رابط صحيح يبدأ بـ https:// أو http://'
                        : 'Please enter a valid URL starting with https:// or http://';
                  });
                  return;
                }
                final normalized = ApiConfig.normalizeUrl(raw);
                if (normalized == ApiConfig.defaultBaseUrl) {
                  await StorageService.resetBaseUrl();
                } else {
                  ApiConfig.setBaseUrl(normalized);
                  await StorageService.saveBaseUrl(normalized);
                }
                if (ctx.mounted) Navigator.pop(ctx);
                onSaved?.call();
                if (context.mounted) {
                  AppFeedback.showSuccess(
                    context,
                    isAr ? 'تم حفظ عنوان الخادم بنجاح' : 'Server URL saved successfully',
                  );
                }
              },
              child: Text(isAr ? 'حفظ' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }
}

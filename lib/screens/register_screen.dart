import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/utils/app_feedback.dart';
import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import 'home_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _studentIdController = TextEditingController();
  final _joiningCodeController = TextEditingController();
  bool _obscurePassword = true;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _studentIdController.dispose();
    _joiningCodeController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    final auth = context.read<AuthProvider>();
    final success = await auth.register(
      fullName: _fullNameController.text.trim(),
      email: _emailController.text.trim(),
      username: _usernameController.text.trim(),
      password: _passwordController.text,
      studentId: _studentIdController.text.trim().isEmpty ? null : _studentIdController.text.trim(),
      joiningCode: _joiningCodeController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (success) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
        (route) => false,
      );
    } else if (auth.errorMessage != null) {
      AppFeedback.showError(context, auth.errorMessage!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final auth = context.watch<AuthProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final isBusy = _isSubmitting || auth.status == AuthStatus.loading;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.register),
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isAr ? 'انضم إلى دفعتك الأكاديمية' : 'Join Your Academic Cohort',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isAr
                          ? 'أدخل بياناتك ورمز الانضمام المعتمد من الكلية أو المندوب'
                          : 'Enter your academic details and cohort joining code',
                      style: TextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 20),

                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Full Name
                            TextFormField(
                              controller: _fullNameController,
                              enabled: !isBusy,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: l10n.fullName,
                                prefixIcon: const Icon(Icons.badge_outlined),
                              ),
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) return l10n.fieldRequired;
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),

                            // Email
                            TextFormField(
                              controller: _emailController,
                              enabled: !isBusy,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: isAr ? 'البريد الإلكتروني' : 'Email',
                                prefixIcon: const Icon(Icons.email_outlined),
                              ),
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) return l10n.fieldRequired;
                                if (!val.contains('@') || !val.contains('.')) return l10n.invalidEmail;
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),

                            // Username
                            TextFormField(
                              controller: _usernameController,
                              enabled: !isBusy,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: isAr ? 'اسم المستخدم' : 'Username',
                                prefixIcon: const Icon(Icons.alternate_email),
                              ),
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) return l10n.fieldRequired;
                                if (val.trim().length < 3 || val.contains(' ')) {
                                  return isAr
                                      ? '3 أحرف على الأقل بدون مسافات'
                                      : 'At least 3 characters with no spaces';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),

                            // Password
                            TextFormField(
                              controller: _passwordController,
                              enabled: !isBusy,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: l10n.password,
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                ),
                              ),
                              validator: (val) {
                                if (val == null || val.isEmpty) return l10n.fieldRequired;
                                if (val.length < 6) return l10n.passwordTooShort;
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),

                            // Student ID
                            TextFormField(
                              controller: _studentIdController,
                              enabled: !isBusy,
                              keyboardType: TextInputType.text,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: isAr ? '${l10n.studentId} (اختياري)' : '${l10n.studentId} (Optional)',
                                prefixIcon: const Icon(Icons.numbers),
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Cohort Joining Code
                            TextFormField(
                              controller: _joiningCodeController,
                              enabled: !isBusy,
                              textCapitalization: TextCapitalization.characters,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _submit(),
                              decoration: InputDecoration(
                                labelText: l10n.cohortJoiningCode,
                                prefixIcon: const Icon(Icons.vpn_key_outlined),
                              ),
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) return l10n.fieldRequired;
                                return null;
                              },
                            ),
                            const SizedBox(height: 24),

                            // Register Button
                            ElevatedButton(
                              onPressed: isBusy ? null : _submit,
                              child: isBusy
                                  ? const SizedBox(
                                      height: 22,
                                      width: 22,
                                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                                    )
                                  : Text(l10n.register),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    TextButton(
                      onPressed: isBusy ? null : () => Navigator.pop(context),
                      child: Text(l10n.hasAccount),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

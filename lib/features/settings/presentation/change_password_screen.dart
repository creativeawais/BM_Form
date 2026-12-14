import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/providers/supabase_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../auth/presentation/providers/auth_providers.dart';
import 'providers/settings_providers.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirm = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _current.dispose();
    _newPassword.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final email = ref.read(currentProfileProvider).valueOrNull?.email;
    if (email == null) {
      setState(() => _isSaving = false);
      _showMessage(AppStrings.genericError, isError: true);
      return;
    }

    try {
      await ref.read(authRepositoryProvider).signIn(email: email, password: _current.text);

      final client = ref.read(supabaseClientProvider);
      await client.auth.updateUser(UserAttributes(password: _newPassword.text));
      await ref.read(settingsRepositoryProvider).syncOwnPasswordCredential(_newPassword.text);

      if (!mounted) return;
      _showMessage(AppStrings.passwordChangedSuccess);
      context.pop();
    } on AuthException {
      _showMessage(AppStrings.currentPasswordIncorrect, isError: true);
    } catch (_) {
      _showMessage(AppStrings.genericError, isError: true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: isError ? AppColors.expenseRed : AppColors.primaryDarkGreen),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(title: const Text(AppStrings.changePassword)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _current,
              textAlign: TextAlign.right,
              obscureText: true,
              decoration: InputDecoration(labelText: AppStrings.currentPassword, filled: true, fillColor: AppColors.white),
              validator: (v) => (v == null || v.isEmpty) ? AppStrings.fieldRequired : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _newPassword,
              textAlign: TextAlign.right,
              obscureText: true,
              decoration: InputDecoration(labelText: AppStrings.newPassword, filled: true, fillColor: AppColors.white),
              validator: (v) => (v == null || v.length < 6) ? AppStrings.passwordTooShort : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _confirm,
              textAlign: TextAlign.right,
              obscureText: true,
              decoration: InputDecoration(labelText: AppStrings.confirmNewPassword, filled: true, fillColor: AppColors.white),
              validator: (v) => (v != _newPassword.text) ? AppStrings.passwordsDoNotMatch : null,
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _submit,
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryGreen),
                child: _isSaving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.white),
                      )
                    : Text(AppStrings.save, style: AppTextStyles.button),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

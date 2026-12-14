import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../auth/presentation/providers/auth_providers.dart';
import 'providers/settings_providers.dart';

class DefaultValuesScreen extends ConsumerStatefulWidget {
  const DefaultValuesScreen({super.key});

  @override
  ConsumerState<DefaultValuesScreen> createState() => _DefaultValuesScreenState();
}

class _DefaultValuesScreenState extends ConsumerState<DefaultValuesScreen> {
  static const _keyBagWeight = 'default_bag_weight';
  static const _keyCurrencyLabel = 'currency_label';
  static const _keyUnitLabel = 'unit_label';

  final _bagWeight = TextEditingController();
  final _currencyLabel = TextEditingController();
  final _unitLabel = TextEditingController();
  bool _isSaving = false;
  bool _prefilled = false;

  @override
  void dispose() {
    _bagWeight.dispose();
    _currencyLabel.dispose();
    _unitLabel.dispose();
    super.dispose();
  }

  void _prefill(Map<String, String> settings) {
    if (_prefilled) return;
    _prefilled = true;
    _bagWeight.text = settings[_keyBagWeight] ?? '';
    _currencyLabel.text = settings[_keyCurrencyLabel] ?? '';
    _unitLabel.text = settings[_keyUnitLabel] ?? '';
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      final farmId = ref.read(currentProfileProvider).valueOrNull!.farmId;
      final repo = ref.read(settingsRepositoryProvider);
      await Future.wait([
        repo.upsertAppSetting(farmId: farmId, key: _keyBagWeight, value: _bagWeight.text.trim()),
        repo.upsertAppSetting(farmId: farmId, key: _keyCurrencyLabel, value: _currencyLabel.text.trim()),
        repo.upsertAppSetting(farmId: farmId, key: _keyUnitLabel, value: _unitLabel.text.trim()),
      ]);
      ref.invalidate(appSettingsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.settingsSavedSuccess), backgroundColor: AppColors.primaryDarkGreen),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.genericError), backgroundColor: AppColors.expenseRed),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(appSettingsProvider);

    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(title: const Text(AppStrings.defaultValues)),
      body: settingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen)),
        error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(appSettingsProvider)),
        data: (settings) {
          _prefill(settings);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _bagWeight,
                textAlign: TextAlign.right,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: AppStrings.fieldDefaultBagWeight, filled: true, fillColor: AppColors.white),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _currencyLabel,
                textAlign: TextAlign.right,
                decoration: InputDecoration(labelText: AppStrings.fieldCurrencyLabel, filled: true, fillColor: AppColors.white),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _unitLabel,
                textAlign: TextAlign.right,
                decoration: InputDecoration(labelText: AppStrings.fieldUnitLabel, filled: true, fillColor: AppColors.white),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _save,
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
          );
        },
      ),
    );
  }
}

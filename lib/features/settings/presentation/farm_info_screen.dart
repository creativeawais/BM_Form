import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/error_state_view.dart';
import '../data/settings_repository.dart';
import 'providers/settings_providers.dart';

class FarmInfoScreen extends ConsumerStatefulWidget {
  const FarmInfoScreen({super.key});

  @override
  ConsumerState<FarmInfoScreen> createState() => _FarmInfoScreenState();
}

class _FarmInfoScreenState extends ConsumerState<FarmInfoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _ownerName = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _milkPrice = TextEditingController();
  bool _isSaving = false;
  bool _isUploadingLogo = false;
  bool _prefilled = false;
  File? _pickedLogo;

  @override
  void dispose() {
    _name.dispose();
    _ownerName.dispose();
    _phone.dispose();
    _address.dispose();
    _milkPrice.dispose();
    super.dispose();
  }

  void _prefill(FarmInfo farm) {
    if (_prefilled) return;
    _prefilled = true;
    _name.text = farm.name;
    _ownerName.text = farm.ownerName ?? '';
    _phone.text = farm.phone ?? '';
    _address.text = farm.address ?? '';
    _milkPrice.text = farm.defaultMilkPrice?.toString() ?? '';
  }

  Future<void> _pickLogo(String farmId) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 800);
    if (file == null) return;
    setState(() {
      _pickedLogo = File(file.path);
      _isUploadingLogo = true;
    });
    try {
      await ref.read(settingsRepositoryProvider).uploadLogo(farmId: farmId, file: _pickedLogo!);
      ref.invalidate(farmInfoProvider);
      ref.invalidate(farmLogoUrlProvider);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.genericError), backgroundColor: AppColors.expenseRed),
      );
    } finally {
      if (mounted) setState(() => _isUploadingLogo = false);
    }
  }

  Future<void> _save(String farmId) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await ref.read(settingsRepositoryProvider).updateFarmInfo(
            farmId: farmId,
            name: _name.text.trim(),
            ownerName: _ownerName.text.trim().isEmpty ? null : _ownerName.text.trim(),
            phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
            address: _address.text.trim().isEmpty ? null : _address.text.trim(),
            defaultMilkPrice: double.tryParse(_milkPrice.text.trim()),
          );
      ref.invalidate(farmInfoProvider);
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
    final farmAsync = ref.watch(farmInfoProvider);
    final logoUrlAsync = ref.watch(farmLogoUrlProvider);

    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(title: const Text(AppStrings.farmInfo)),
      body: farmAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen)),
        error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(farmInfoProvider)),
        data: (farm) {
          _prefill(farm);
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Center(
                  child: GestureDetector(
                    onTap: _isUploadingLogo ? null : () => _pickLogo(farm.id),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircleAvatar(
                          radius: 48,
                          backgroundColor: AppColors.lightGreenBg,
                          backgroundImage: _pickedLogo != null
                              ? FileImage(_pickedLogo!)
                              : (logoUrlAsync.valueOrNull != null
                                  ? NetworkImage(logoUrlAsync.valueOrNull!)
                                  : null) as ImageProvider?,
                          child: _isUploadingLogo
                              ? const CircularProgressIndicator(color: AppColors.primaryGreen)
                              : (_pickedLogo == null && logoUrlAsync.valueOrNull == null)
                                  ? const Icon(Icons.storefront_outlined, color: AppColors.primaryGreen, size: 36)
                                  : null,
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            width: 28,
                            height: 28,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(color: AppColors.primaryGreen, shape: BoxShape.circle),
                            child: const Icon(Icons.camera_alt_outlined, color: AppColors.white, size: 16),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _name,
                  textAlign: TextAlign.right,
                  decoration: InputDecoration(labelText: AppStrings.fieldFarmName, filled: true, fillColor: AppColors.white),
                  validator: (v) => (v == null || v.trim().isEmpty) ? AppStrings.fieldRequired : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _ownerName,
                  textAlign: TextAlign.right,
                  decoration: InputDecoration(labelText: AppStrings.fieldOwnerName, filled: true, fillColor: AppColors.white),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _phone,
                  textAlign: TextAlign.right,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(labelText: AppStrings.phone, filled: true, fillColor: AppColors.white),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _address,
                  textAlign: TextAlign.right,
                  maxLines: 2,
                  decoration: InputDecoration(labelText: AppStrings.fieldAddress, filled: true, fillColor: AppColors.white),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _milkPrice,
                  textAlign: TextAlign.right,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: AppStrings.fieldPricePerLitre, filled: true, fillColor: AppColors.white),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : () => _save(farm.id),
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
          );
        },
      ),
    );
  }
}

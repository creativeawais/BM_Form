import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/section_heading.dart';
import '../../auth/presentation/providers/auth_providers.dart';
import '../domain/animal.dart';
import 'animal_status_display.dart';
import 'providers/animal_form_controller.dart';
import 'providers/animal_providers.dart';
import 'widgets/animal_avatar.dart';

enum _ImageAction { camera, gallery, remove }

class AnimalFormScreen extends ConsumerWidget {
  const AnimalFormScreen({this.animalId, super.key});

  final String? animalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentProfileProvider);
    final farmId = profileAsync.valueOrNull?.farmId;

    if (farmId == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.primaryGreen)));
    }

    if (animalId == null) {
      return _AnimalFormBody(farmId: farmId, existing: null);
    }

    final animalAsync = ref.watch(animalByIdProvider(animalId!));
    return animalAsync.when(
      data: (animal) => _AnimalFormBody(farmId: farmId, existing: animal),
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.primaryGreen)),
      ),
      error: (_, _) => Scaffold(
        appBar: AppBar(title: Text(AppStrings.editAnimalTitle)),
        body: Center(child: Text(AppStrings.genericError, style: AppTextStyles.body)),
      ),
    );
  }
}

class _AnimalFormBody extends ConsumerStatefulWidget {
  const _AnimalFormBody({required this.farmId, required this.existing});

  final String farmId;
  final Animal? existing;

  @override
  ConsumerState<_AnimalFormBody> createState() => _AnimalFormBodyState();
}

class _AnimalFormBodyState extends ConsumerState<_AnimalFormBody> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _tagController;
  late final TextEditingController _breedController;
  late final TextEditingController _colorController;
  late final TextEditingController _weightController;
  late final TextEditingController _purchasePriceController;
  late final TextEditingController _sourceSellerController;
  late final TextEditingController _notesController;

  String _animalType = 'cow';
  String _gender = 'female';
  String _status = 'milking';
  String _healthStatus = 'healthy';
  bool _isMilking = false;
  bool _isPregnant = false;
  DateTime? _dateOfBirth;
  DateTime? _purchaseDate;
  File? _pickedImage;
  bool _removeExistingImage = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final a = widget.existing;
    _nameController = TextEditingController(text: a?.name ?? '');
    _tagController = TextEditingController(text: a?.tagNumber ?? '');
    _breedController = TextEditingController(text: a?.breed ?? '');
    _colorController = TextEditingController(text: a?.color ?? '');
    _weightController = TextEditingController(text: a?.weight?.toString() ?? '');
    _purchasePriceController =
        TextEditingController(text: a?.purchasePrice?.toString() ?? '');
    _sourceSellerController = TextEditingController(text: a?.sourceSeller ?? '');
    _notesController = TextEditingController(text: a?.notes ?? '');
    _animalType = a?.animalType ?? 'cow';
    _gender = a?.gender ?? 'female';
    _status = a?.status ?? 'milking';
    _healthStatus = a?.healthStatus ?? 'healthy';
    _isMilking = a?.isMilking ?? false;
    _isPregnant = a?.isPregnant ?? false;
    _dateOfBirth = a?.dateOfBirth;
    _purchaseDate = a?.purchaseDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _tagController.dispose();
    _breedController.dispose();
    _colorController.dispose();
    _weightController.dispose();
    _purchasePriceController.dispose();
    _sourceSellerController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  bool get _hasAnyImage =>
      _pickedImage != null || (!_removeExistingImage && widget.existing?.imagePath != null);

  Future<void> _pickImage() async {
    final choice = await showModalBottomSheet<_ImageAction>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(AppStrings.takePhoto, textAlign: TextAlign.right),
              onTap: () => Navigator.of(context).pop(_ImageAction.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(AppStrings.chooseFromGallery, textAlign: TextAlign.right),
              onTap: () => Navigator.of(context).pop(_ImageAction.gallery),
            ),
            if (_hasAnyImage)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: AppColors.expenseRed),
                title: Text(
                  AppStrings.removePhoto,
                  textAlign: TextAlign.right,
                  style: const TextStyle(color: AppColors.expenseRed),
                ),
                onTap: () => Navigator.of(context).pop(_ImageAction.remove),
              ),
          ],
        ),
      ),
    );
    if (choice == null) return;

    if (choice == _ImageAction.remove) {
      setState(() {
        _pickedImage = null;
        _removeExistingImage = true;
      });
      return;
    }

    final source = choice == _ImageAction.camera ? ImageSource.camera : ImageSource.gallery;
    final picker = ImagePicker();
    final file = await picker.pickImage(source: source, imageQuality: 80, maxWidth: 1200);
    if (file == null) return;
    setState(() {
      _pickedImage = File(file.path);
      _removeExistingImage = false;
    });
  }

  Future<void> _pickDate({
    required DateTime? initial,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial ?? now,
      firstDate: DateTime(1990),
      lastDate: now,
      locale: const Locale('ur'),
    );
    if (picked != null) onPicked(picked);
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) return AppStrings.fieldRequired;
    return null;
  }

  String? _nonNegativeValidator(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final parsed = double.tryParse(value.trim());
    if (parsed == null) return AppStrings.invalidNumber;
    if (parsed < 0) return AppStrings.negativeValueError;
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    if (_dateOfBirth != null && _dateOfBirth!.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.futureDateError), backgroundColor: AppColors.expenseRed),
      );
      return;
    }

    final animal = Animal(
      id: widget.existing?.id ?? '',
      farmId: widget.farmId,
      tagNumber: _tagController.text.trim(),
      name: _nameController.text.trim(),
      imagePath: widget.existing?.imagePath,
      animalType: _animalType,
      breed: _breedController.text.trim().isEmpty ? null : _breedController.text.trim(),
      gender: _gender,
      dateOfBirth: _dateOfBirth,
      purchaseDate: _purchaseDate,
      purchasePrice: double.tryParse(_purchasePriceController.text.trim()),
      sourceSeller:
          _sourceSellerController.text.trim().isEmpty ? null : _sourceSellerController.text.trim(),
      color: _colorController.text.trim().isEmpty ? null : _colorController.text.trim(),
      weight: double.tryParse(_weightController.text.trim()),
      status: _status,
      isMilking: _isMilking,
      isPregnant: _isPregnant,
      healthStatus: _healthStatus,
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      isActive: widget.existing?.isActive ?? true,
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
      updatedAt: widget.existing?.updatedAt ?? DateTime.now(),
      createdBy: widget.existing?.createdBy,
      deletedAt: widget.existing?.deletedAt,
    );

    await ref.read(animalFormControllerProvider(widget.farmId).notifier).save(
          animal: animal,
          existingId: widget.existing?.id,
          imageFile: _pickedImage,
          removeImage: _removeExistingImage,
        );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AnimalFormState>(animalFormControllerProvider(widget.farmId), (previous, next) {
      if (next.status == AnimalFormStatus.success && previous?.status != AnimalFormStatus.success) {
        ref.invalidate(animalListProvider);
        if (widget.existing != null) ref.invalidate(animalByIdProvider(widget.existing!.id));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppStrings.animalSavedSuccess),
            backgroundColor: AppColors.primaryDarkGreen,
          ),
        );
        Navigator.of(context).pop();
      } else if (next.errorMessage != null && next.errorMessage != previous?.errorMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(next.errorMessage!), backgroundColor: AppColors.expenseRed),
        );
      }
    });

    final formState = ref.watch(animalFormControllerProvider(widget.farmId));

    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(
        title: Text(_isEditing ? AppStrings.editAnimalTitle : AppStrings.addAnimalTitle),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            Center(
              child: _ImagePickerAvatar(
                file: _pickedImage,
                existingPath: _removeExistingImage ? null : widget.existing?.imagePath,
                updatedAt: widget.existing?.updatedAt,
                onTap: _pickImage,
              ),
            ),
            const SizedBox(height: 24),
            _FormSection(
              title: AppStrings.sectionBasicInfo,
              children: [
                _FormField(
                  label: AppStrings.fieldAnimalName,
                  controller: _nameController,
                  validator: _requiredValidator,
                ),
                _FormField(
                  label: AppStrings.fieldTagNumber,
                  controller: _tagController,
                  validator: _requiredValidator,
                ),
                _DropdownField(
                  label: AppStrings.fieldAnimalType,
                  value: _animalType,
                  items: const {
                    'cow': AppStrings.animalTypeCow,
                    'buffalo': AppStrings.animalTypeBuffalo,
                    'goat': AppStrings.animalTypeGoat,
                    'sheep': AppStrings.animalTypeSheep,
                    'other': AppStrings.animalTypeOther,
                  },
                  onChanged: (v) => setState(() => _animalType = v),
                ),
                _FormField(label: AppStrings.fieldBreed, controller: _breedController),
                _DropdownField(
                  label: AppStrings.fieldGender,
                  value: _gender,
                  items: const {'male': AppStrings.genderMale, 'female': AppStrings.genderFemale},
                  onChanged: (v) => setState(() => _gender = v),
                ),
                _FormField(label: AppStrings.fieldColor, controller: _colorController),
                _FormField(
                  label: AppStrings.fieldWeight,
                  controller: _weightController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: _nonNegativeValidator,
                ),
              ],
            ),
            const SizedBox(height: 20),
            _FormSection(
              title: AppStrings.sectionDates,
              children: [
                _DateField(
                  label: AppStrings.fieldDateOfBirth,
                  value: _dateOfBirth,
                  onTap: () => _pickDate(
                    initial: _dateOfBirth,
                    onPicked: (d) => setState(() => _dateOfBirth = d),
                  ),
                ),
                _DateField(
                  label: AppStrings.fieldPurchaseDate,
                  value: _purchaseDate,
                  onTap: () => _pickDate(
                    initial: _purchaseDate,
                    onPicked: (d) => setState(() => _purchaseDate = d),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _FormSection(
              title: AppStrings.sectionPurchase,
              children: [
                _FormField(
                  label: AppStrings.fieldPurchasePrice,
                  controller: _purchasePriceController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: _nonNegativeValidator,
                ),
                _FormField(label: AppStrings.fieldSourceSeller, controller: _sourceSellerController),
              ],
            ),
            const SizedBox(height: 20),
            _FormSection(
              title: AppStrings.sectionCondition,
              children: [
                _DropdownField(
                  label: AppStrings.fieldStatus,
                  value: _status,
                  items: const {
                    'milking': AppStrings.statusMilking,
                    'dry': AppStrings.statusDryFull,
                    'pregnant': AppStrings.statusPregnantFull,
                    'sick': AppStrings.statusSickFull,
                    'under_treatment': AppStrings.statusUnderTreatment,
                    'sold': AppStrings.statusSold,
                    'dead': AppStrings.statusDead,
                  },
                  onChanged: (v) => setState(() => _status = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: AppColors.primaryGreen,
                  value: _isMilking,
                  onChanged: (v) => setState(() => _isMilking = v),
                  title: Text(AppStrings.fieldIsMilking, style: AppTextStyles.body, textAlign: TextAlign.right),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: AppColors.primaryGreen,
                  value: _isPregnant,
                  onChanged: (v) => setState(() => _isPregnant = v),
                  title: Text(AppStrings.fieldIsPregnant, style: AppTextStyles.body, textAlign: TextAlign.right),
                ),
                _DropdownField(
                  label: AppStrings.fieldHealthStatus,
                  value: _healthStatus,
                  items: {
                    for (final v in AnimalStatusDisplay.healthStatusValues)
                      v: AnimalStatusDisplay.healthStatusLabel(v),
                  },
                  onChanged: (v) => setState(() => _healthStatus = v),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _FormSection(
              title: AppStrings.notes,
              children: [
                _FormField(
                  label: AppStrings.notes,
                  controller: _notesController,
                  maxLines: 4,
                ),
              ],
            ),
            const SizedBox(height: 28),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: formState.isSaving ? null : _save,
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryGreen),
                child: formState.isSaving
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

class _ImagePickerAvatar extends ConsumerWidget {
  const _ImagePickerAvatar({
    required this.file,
    required this.existingPath,
    required this.updatedAt,
    required this.onTap,
  });

  final File? file;
  final String? existingPath;
  final DateTime? updatedAt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget content;
    if (file != null) {
      content = ClipOval(child: Image.file(file!, width: 104, height: 104, fit: BoxFit.cover));
    } else {
      content = AnimalAvatar(imagePath: existingPath, updatedAt: updatedAt, size: 104);
    }

    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Stack(
        children: [
          Container(
            width: 104,
            height: 104,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColors.lightGreenBg, shape: BoxShape.circle),
            child: content,
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: AppColors.primaryGreen, shape: BoxShape.circle),
              child: const Icon(Icons.camera_alt_rounded, color: AppColors.white, size: 16),
            ),
          ),
        ],
      ),
    );
  }
}

class _FormSection extends StatelessWidget {
  const _FormSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(title: title, icon: Icons.article_outlined),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0) const SizedBox(height: 14),
                  children[i],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FormField extends StatelessWidget {
  const _FormField({
    required this.label,
    required this.controller,
    this.validator,
    this.keyboardType,
    this.maxLines = 1,
  });

  final String label;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      maxLines: maxLines,
      textAlign: TextAlign.right,
      decoration: InputDecoration(labelText: label),
    );
  }
}

class _DropdownField extends StatelessWidget {
  const _DropdownField({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final String value;
  final Map<String, String> items;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final entry in items.entries)
          DropdownMenuItem(value: entry.key, child: Text(entry.value)),
      ],
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({required this.label, required this.value, required this.onTap});

  final String label;
  final DateTime? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.calendar_month_outlined),
        ),
        child: Text(
          value != null ? DateFormat('d MMMM yyyy', 'ur').format(value!) : AppStrings.selectDate,
          textAlign: TextAlign.right,
          style: AppTextStyles.body,
        ),
      ),
    );
  }
}

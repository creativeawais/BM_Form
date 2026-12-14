import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../auth/presentation/providers/auth_providers.dart';
import 'providers/worker_providers.dart';

class WorkerFormScreen extends ConsumerStatefulWidget {
  const WorkerFormScreen({this.workerId, super.key});

  final String? workerId;

  @override
  ConsumerState<WorkerFormScreen> createState() => _WorkerFormScreenState();
}

class _WorkerFormScreenState extends ConsumerState<WorkerFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _cnic = TextEditingController();
  final _role = TextEditingController();
  final _monthlySalary = TextEditingController();
  final _notes = TextEditingController();
  DateTime? _joinDate;
  bool _isActive = true;
  bool _isSaving = false;
  bool _prefilled = false;

  bool get _isEditing => widget.workerId != null;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _cnic.dispose();
    _role.dispose();
    _monthlySalary.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _prefill(dynamic worker) {
    if (_prefilled) return;
    _prefilled = true;
    _name.text = worker.name;
    _phone.text = worker.phone ?? '';
    _cnic.text = worker.cnic ?? '';
    _role.text = worker.role ?? '';
    _monthlySalary.text = worker.monthlySalary?.toString() ?? '';
    _notes.text = worker.notes ?? '';
    _joinDate = worker.joinDate;
    _isActive = worker.isActive;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final writeMap = {
      'name': _name.text.trim(),
      'phone': _phone.text.trim().isEmpty ? null : _phone.text.trim(),
      'cnic': _cnic.text.trim().isEmpty ? null : _cnic.text.trim(),
      'role': _role.text.trim().isEmpty ? null : _role.text.trim(),
      'monthly_salary': double.tryParse(_monthlySalary.text.trim()),
      'join_date': _joinDate != null
          ? '${_joinDate!.year}-${_joinDate!.month.toString().padLeft(2, '0')}-${_joinDate!.day.toString().padLeft(2, '0')}'
          : null,
      'notes': _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      'is_active': _isActive,
    };

    try {
      final repo = ref.read(workerRepositoryProvider);
      if (_isEditing) {
        await repo.update(widget.workerId!, writeMap);
        ref.invalidate(workerByIdProvider(widget.workerId!));
      } else {
        final farmId = ref.read(currentProfileProvider).valueOrNull!.farmId;
        await repo.create(writeMap, farmId);
      }
      ref.invalidate(workersProvider);
      ref.invalidate(workerBalancesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.workerSavedSuccess), backgroundColor: AppColors.primaryDarkGreen),
      );
      context.pop();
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
    final body = Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            controller: _name,
            textAlign: TextAlign.right,
            decoration: InputDecoration(labelText: AppStrings.fieldWorkerName, filled: true, fillColor: AppColors.white),
            validator: (v) => (v == null || v.trim().isEmpty) ? AppStrings.fieldRequired : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _phone,
            textAlign: TextAlign.right,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(labelText: AppStrings.phone, filled: true, fillColor: AppColors.white),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return null;
              final digits = v.trim().replaceAll(RegExp(r'[\s-]'), '');
              return RegExp(r'^\+?\d{7,15}$').hasMatch(digits) ? null : AppStrings.invalidPhone;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _cnic,
            textAlign: TextAlign.right,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(labelText: AppStrings.fieldCnic, filled: true, fillColor: AppColors.white),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _role,
            textAlign: TextAlign.right,
            decoration: InputDecoration(labelText: AppStrings.fieldRole, filled: true, fillColor: AppColors.white),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _monthlySalary,
            textAlign: TextAlign.right,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,8}(\.\d{0,2})?'))],
            decoration: InputDecoration(labelText: AppStrings.fieldMonthlySalary, filled: true, fillColor: AppColors.white),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return null;
              final n = double.tryParse(v.trim());
              if (n == null || n < 0) return AppStrings.negativeValueError;
              return null;
            },
          ),
          const SizedBox(height: 14),
          InkWell(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _joinDate ?? DateTime.now(),
                firstDate: DateTime(2000),
                lastDate: DateTime.now(),
                locale: const Locale('ur'),
              );
              if (picked != null) setState(() => _joinDate = picked);
            },
            child: InputDecorator(
              decoration: InputDecoration(labelText: AppStrings.fieldJoinDate, filled: true, fillColor: AppColors.white),
              child: Text(
                _joinDate != null
                    ? '${_joinDate!.year}-${_joinDate!.month.toString().padLeft(2, '0')}-${_joinDate!.day.toString().padLeft(2, '0')}'
                    : AppStrings.selectDate,
                textDirection: TextDirection.ltr,
                style: AppTextStyles.body,
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _notes,
            textAlign: TextAlign.right,
            maxLines: 3,
            decoration: InputDecoration(labelText: AppStrings.notes, filled: true, fillColor: AppColors.white),
          ),
          const SizedBox(height: 10),
          SwitchListTile(
            value: _isActive,
            onChanged: (v) => setState(() => _isActive = v),
            activeThumbColor: AppColors.primaryGreen,
            title: Text(AppStrings.active, style: AppTextStyles.body, textAlign: TextAlign.right),
            contentPadding: EdgeInsets.zero,
          ),
          const SizedBox(height: 20),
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
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(title: Text(_isEditing ? AppStrings.editWorkerTitle : AppStrings.addWorkerTitle)),
      body: !_isEditing
          ? body
          : ref.watch(workerByIdProvider(widget.workerId!)).when(
                data: (worker) {
                  _prefill(worker);
                  return body;
                },
                loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen)),
                error: (_, _) => ErrorStateView(onRetry: () => ref.invalidate(workerByIdProvider(widget.workerId!))),
              ),
    );
  }
}

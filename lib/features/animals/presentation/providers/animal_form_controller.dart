import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../data/animal_repository.dart';
import '../../domain/animal.dart';
import '../../domain/animal_exceptions.dart';
import 'animal_providers.dart';

enum AnimalFormStatus { idle, saving, success }

class AnimalFormState {
  const AnimalFormState({
    this.status = AnimalFormStatus.idle,
    this.errorMessage,
    this.savedAnimal,
  });

  final AnimalFormStatus status;
  final String? errorMessage;
  final Animal? savedAnimal;

  bool get isSaving => status == AnimalFormStatus.saving;

  AnimalFormState copyWith({
    AnimalFormStatus? status,
    String? errorMessage,
    bool clearError = false,
    Animal? savedAnimal,
  }) {
    return AnimalFormState(
      status: status ?? this.status,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      savedAnimal: savedAnimal ?? this.savedAnimal,
    );
  }
}

class AnimalFormController extends StateNotifier<AnimalFormState> {
  AnimalFormController(this._repository, this._farmId) : super(const AnimalFormState());

  final AnimalRepository _repository;
  final String _farmId;

  /// [existingId] null -> create. Non-null -> update that row.
  /// Image is uploaded after the row exists, since the storage path is
  /// keyed by the animal's id. [removeImage] deletes the previous photo
  /// (ignored if [imageFile] is also set -- a new photo always wins).
  Future<void> save({
    required Animal animal,
    String? existingId,
    File? imageFile,
    bool removeImage = false,
  }) async {
    state = state.copyWith(status: AnimalFormStatus.saving, clearError: true);
    try {
      final tagTaken = await _repository.isTagNumberTaken(
        _farmId,
        animal.tagNumber,
        excludeId: existingId,
      );
      if (tagTaken) {
        state = state.copyWith(
          status: AnimalFormStatus.idle,
          errorMessage: AppStrings.duplicateTagNumber,
        );
        return;
      }

      final writeMap = animal.toWriteMap();

      Animal saved;
      if (existingId == null) {
        saved = await _repository.create(writeMap, _farmId);
      } else {
        saved = await _repository.update(existingId, writeMap);
      }

      if (imageFile != null) {
        final path = await _repository.uploadImage(
          farmId: _farmId,
          animalId: saved.id,
          file: imageFile,
        );
        await _repository.setImagePath(saved.id, path);
        saved = saved.copyWith(imagePath: path, updatedAt: DateTime.now());
      } else if (removeImage && animal.imagePath != null) {
        await _repository.deleteImage(animal.imagePath!);
        await _repository.setImagePath(saved.id, null);
        saved = saved.copyWith(clearImagePath: true, updatedAt: DateTime.now());
      }

      state = state.copyWith(status: AnimalFormStatus.success, savedAnimal: saved);
    } on DuplicateTagNumberException {
      state = state.copyWith(
        status: AnimalFormStatus.idle,
        errorMessage: AppStrings.duplicateTagNumber,
      );
    } catch (_) {
      state = state.copyWith(
        status: AnimalFormStatus.idle,
        errorMessage: AppStrings.genericError,
      );
    }
  }
}

final animalFormControllerProvider = StateNotifierProvider.autoDispose
    .family<AnimalFormController, AnimalFormState, String>((ref, farmId) {
  return AnimalFormController(ref.watch(animalRepositoryProvider), farmId);
});

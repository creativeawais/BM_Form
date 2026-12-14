import 'animal_sort.dart';

class AnimalFilters {
  const AnimalFilters({
    this.search = '',
    this.status,
    this.breed,
    this.healthStatuses,
    this.isMilking,
    this.isPregnant,
    this.sort = AnimalSort.createdDesc,
  });

  final String search;
  final String? status;
  final String? breed;
  // A list so the dashboard's "بیمار جانور" tap can filter on both 'sick'
  // and 'under_treatment' at once, matching what the dashboard card counts.
  final List<String>? healthStatuses;
  final bool? isMilking;
  final bool? isPregnant;
  final AnimalSort sort;

  bool get hasAdvancedFilters =>
      breed != null ||
      (healthStatuses != null && healthStatuses!.isNotEmpty) ||
      isMilking != null ||
      isPregnant != null;

  AnimalFilters copyWith({
    String? search,
    String? status,
    bool clearStatus = false,
    String? breed,
    bool clearBreed = false,
    List<String>? healthStatuses,
    bool clearHealthStatuses = false,
    bool? isMilking,
    bool clearIsMilking = false,
    bool? isPregnant,
    bool clearIsPregnant = false,
    AnimalSort? sort,
  }) {
    return AnimalFilters(
      search: search ?? this.search,
      status: clearStatus ? null : (status ?? this.status),
      breed: clearBreed ? null : (breed ?? this.breed),
      healthStatuses: clearHealthStatuses ? null : (healthStatuses ?? this.healthStatuses),
      isMilking: clearIsMilking ? null : (isMilking ?? this.isMilking),
      isPregnant: clearIsPregnant ? null : (isPregnant ?? this.isPregnant),
      sort: sort ?? this.sort,
    );
  }
}

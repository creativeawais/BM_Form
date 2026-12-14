enum AnimalSort {
  milkDesc('milk_desc'),
  milkAsc('milk_asc'),
  createdDesc('created_desc'),
  age('age');

  const AnimalSort(this.value);

  final String value;
}

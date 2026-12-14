/// Thrown when a tag_number already exists for the farm (either caught via
/// a pre-save check or the DB's own unique constraint as a fallback).
class DuplicateTagNumberException implements Exception {
  const DuplicateTagNumberException();
}

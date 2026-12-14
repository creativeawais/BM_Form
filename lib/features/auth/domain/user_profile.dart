class UserProfile {
  const UserProfile({
    required this.id,
    required this.farmId,
    required this.fullName,
    required this.role,
    required this.isActive,
    this.phone,
    this.email,
  });

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'] as String,
      farmId: map['farm_id'] as String,
      fullName: map['full_name'] as String? ?? '',
      phone: map['phone'] as String?,
      email: map['email'] as String?,
      role: map['role'] as String,
      isActive: map['is_active'] as bool,
    );
  }

  final String id;
  final String farmId;
  final String fullName;
  final String? phone;
  final String? email;
  final String role;
  final bool isActive;

  bool get isAdmin => role == 'admin';
}

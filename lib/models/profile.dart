import 'user_role.dart';

class Profile {
  const Profile({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    required this.status,
    this.phone,
    this.departmentId,
    this.branchId,
    this.theme = 'light',
  });

  final String id;
  final String email;
  final String fullName;
  final UserRole role;
  final String status;
  final String? phone;
  final String? departmentId;
  final String? branchId;
  final String theme;

  bool get isActive => status == 'active';

  /// Throws if the role is missing or unknown (no silent fallback).
  factory Profile.fromMap(Map<String, dynamic> m) {
    final role = UserRole.tryParse(m['role'] as String?);
    if (role == null) {
      throw StateError('Unknown role "${m['role']}" in your profile.');
    }
    return Profile(
      id: m['id'] as String,
      email: (m['email'] as String?) ?? '',
      fullName: (m['full_name'] as String?) ?? '',
      role: role,
      status: (m['status'] as String?) ?? 'active',
      phone: m['phone'] as String?,
      departmentId: m['department_id'] as String?,
      branchId: m['branch_id'] as String?,
      theme: (m['theme'] as String?) ?? 'light',
    );
  }
}
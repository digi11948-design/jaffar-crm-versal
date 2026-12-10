/// The five primary roles. The value must match profiles.role in the database.
enum UserRole {
  admin('admin', 'Admin'),
  manager('manager', 'Manager'),
  salesAgent('sales_agent', 'Sales Agent'),
  departmentHead('department_head', 'Department Head'),
  departmentMember('department_member', 'Department Team Member');

  const UserRole(this.value, this.label);
  final String value;
  final String label;

  /// Returns null for anything unknown. We never guess a default role.
  static UserRole? tryParse(String? raw) {
    final v = raw?.trim().toLowerCase();
    for (final r in UserRole.values) {
      if (r.value == v) return r;
    }
    return null;
  }
}

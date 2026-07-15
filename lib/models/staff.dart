/// Data model representing a staff member in the POS system.
///
/// Staff can have one of two roles:
/// - **Cashier**: Can process orders and manage the cart.
/// - **Manager**: Has full access including reports, menu management, and staff oversight.
class Staff {
  /// Unique identifier for the staff member (e.g., 'STF001', 'MGR001').
  final String staffId;

  /// Display name of the staff member.
  final String name;

  /// Username used for login authentication.
  final String username;

  /// Password used for login authentication.
  final String password;

  /// Role of the staff member — either 'Cashier' or 'Manager'.
  final String role;

  /// Creates a new [Staff] instance.
  const Staff({
    required this.staffId,
    required this.name,
    required this.username,
    required this.password,
    required this.role,
  });

  /// Creates a [Staff] instance from a Firestore document map.
  ///
  /// The [map] should contain keys: `staff_id`, `name`, `username`,
  /// `password`, and `role`.
  factory Staff.fromMap(Map<String, dynamic> map) {
    return Staff(
      staffId: map['staff_id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      username: map['username'] as String? ?? '',
      password: map['password'] as String? ?? '',
      role: map['role'] as String? ?? 'Cashier',
    );
  }

  /// Converts this [Staff] instance to a Firestore-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'staff_id': staffId,
      'name': name,
      'username': username,
      'password': password,
      'role': role,
    };
  }

  /// Creates a copy of this [Staff] with the given fields replaced.
  Staff copyWith({
    String? staffId,
    String? name,
    String? username,
    String? password,
    String? role,
  }) {
    return Staff(
      staffId: staffId ?? this.staffId,
      name: name ?? this.name,
      username: username ?? this.username,
      password: password ?? this.password,
      role: role ?? this.role,
    );
  }

  /// Whether this staff member has the Manager role.
  bool get isManager => role == 'Manager';

  /// Whether this staff member has the Cashier role.
  bool get isCashier => role == 'Cashier';

  @override
  String toString() {
    return 'Staff(staffId: $staffId, name: $name, username: $username, role: $role)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Staff && other.staffId == staffId;
  }

  @override
  int get hashCode => staffId.hashCode;
}

enum UserRole { admin, student }

extension UserRoleValue on UserRole {
  String get value => this == UserRole.admin ? 'admin' : 'student';

  static UserRole fromValue(String value) =>
      value == 'admin' ? UserRole.admin : UserRole.student;
}

class AppUser {
  final String id;
  final String username;
  final String fullName;
  final UserRole role;
  final String? className;

  const AppUser({
    required this.id,
    required this.username,
    required this.fullName,
    required this.role,
    this.className,
  });

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      id: map['id'] as String,
      username: map['username'] as String,
      fullName: map['full_name'] as String,
      role: UserRoleValue.fromValue(map['role'] as String),
      className: map['class_name'] as String?,
    );
  }
}

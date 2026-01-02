class User {
  final String id;
  final String name;
  final String email;
  final String phone;
  final UserRole role;
  final DateTime createdAt;
  final String membershipType;
  final bool isActive;

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.createdAt,
    required this.membershipType,
    this.isActive = true,
  });

  String get roleName => role.displayName;
}

enum UserRole { admin, organizer, player, referee }

extension UserRoleExtension on UserRole {
  String get displayName {
    switch (this) {
      case UserRole.admin:
        return 'Admin';
      case UserRole.organizer:
        return 'Organizer';
      case UserRole.player:
        return 'Player';
      case UserRole.referee:
        return 'Referee';
    }
  }
}

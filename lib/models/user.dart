// User Role Enum
enum UserRole { reader, author, admin }

// Article Status Enum
enum ArticleStatus { draft, published, archived, scheduled, underReview }

// Base User Model (shared fields)
abstract class User {
  final String id;
  final String name;
  final String email;
  final String? profileImage;
  final DateTime joinedDate;
  final UserRole role;
  final bool isActive;

  User({
    required this.id,
    required this.name,
    required this.email,
    this.profileImage,
    required this.joinedDate,
    required this.role,
    this.isActive = true,
  });
}

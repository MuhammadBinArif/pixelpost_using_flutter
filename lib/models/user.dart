import 'package:flutter/foundation.dart';

/// Represents user roles in the system.
///
/// Uses explicit string values for stable Firestore storage.
/// Changing enum names won't break existing database records.
enum UserRole {
  reader('reader'),
  author('author'),
  admin('admin');

  final String value;
  const UserRole(this.value);

  /// Safe parsing from Firestore with fallback to reader.
  static UserRole fromString(String? value) {
    return UserRole.values.firstWhere(
      (e) => e.value == value,
      orElse: () => UserRole.reader,
    );
  }
}

/// Represents article publication states.
enum ArticleStatus {
  draft('draft'),
  published('published'),
  archived('archived'),
  scheduled('scheduled'),
  underReview('under_review'); // snake_case for Firestore consistency

  final String value;
  const ArticleStatus(this.value);

  static ArticleStatus fromString(String? value) {
    return ArticleStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => ArticleStatus.draft,
    );
  }
}

/// Abstract base class for all user types.
///
/// This class defines the core contract for User entities.
/// It is immutable (all fields final) to ensure thread safety
/// and prevent accidental state mutations across the app.
///
/// Note: Since this is abstract, use [User.fromFirestore] factory
/// or specific subclasses (Author, Reader) for instantiation.
@immutable
abstract class User {
  final String id;
  final String name;
  final String email;
  final String? profileImage;
  final DateTime joinedDate;
  final UserRole role;
  final bool isActive;

  const User({
    required this.id,
    required this.name,
    required this.email,
    this.profileImage,
    required this.joinedDate,
    required this.role,
    this.isActive = true,
  });

  /// Serializes to Firestore-compatible Map.
  ///
  /// Note: Document ID is NOT included in the map since Firestore
  /// stores it separately as document metadata. Including it creates
  /// data duplication and sync issues.
  Map<String, dynamic> toMap();

  /// Creates a copy with modified fields (abstract).
  /// Implementations must handle immutability properly.
  User copyWith({
    String? name,
    String? email,
    String? profileImage,
    bool? isActive,
  });

  @override
  String toString() => 'User(id: $id, name: $name, role: ${role.value})';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is User &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          email == other.email;

  @override
  int get hashCode => Object.hash(id, email);
}

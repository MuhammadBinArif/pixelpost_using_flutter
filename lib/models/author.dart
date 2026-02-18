import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:pixelpost_using_flutter/models/user.dart';

/// Immutable model representing a content author.
///
/// Extends [User] base class with analytics and content management fields.
/// Note: [articleIds] array has 20,000 item limit in Firestore.
@immutable
class Author extends User {
  final String? bio;
  final List<String> articleIds;
  final int followerCount;
  final int followingCount;
  final bool isVerified;
  final int totalViews;
  final int totalLikes;
  final String? socialLinks;

  const Author({
    required super.id,
    required super.name,
    required super.email,
    super.profileImage,
    required super.joinedDate,
    super.isActive = true,
    this.bio,
    this.articleIds = const [],
    this.followerCount = 0,
    this.followingCount = 0,
    this.isVerified = false,
    this.totalViews = 0,
    this.totalLikes = 0,
    this.socialLinks,
  }) : super(role: UserRole.author);

  /// Serializes to Firestore Map.
  ///
  /// ⚠️ CRITICAL: Does NOT include 'id' field. Firestore stores document ID
  /// separately as metadata. Including it creates sync issues when copying documents.
  @override
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'profileImage': profileImage,
      'joinedDate': joinedDate, // Firestore handles DateTime conversion
      'role': role.value, // Stable string, NOT .name
      'isActive': isActive,
      'bio': bio,
      'articleIds': articleIds,
      'followerCount': followerCount,
      'followingCount': followingCount,
      'isVerified': isVerified,
      'totalViews': totalViews,
      'totalLikes': totalLikes,
      'socialLinks': socialLinks,
    };
  }

  /// Deserializes from Map with defensive type checking.
  ///
  /// Requires [documentId] from Firestore snapshot to ensure ID consistency.
  /// Throws [FormatException] if required fields are missing.
  factory Author.fromMap(
    Map<String, dynamic> map, {
    required String documentId,
  }) {
    // Validate critical identity fields
    if (map['email'] is! String) {
      throw FormatException('Author data missing valid email');
    }

    return Author(
      id: documentId, // Use Firestore document ID, NOT map['id']
      name: map['name'] as String? ?? 'Unknown Author',
      email: map['email'] as String,
      profileImage: map['profileImage'] as String?,
      joinedDate: _parseTimestamp(map['joinedDate']) ?? DateTime.now(),
      isActive: map['isActive'] as bool? ?? true,
      bio: map['bio'] as String?,
      articleIds: _parseStringList(map['articleIds']),
      followerCount: (map['followerCount'] as num?)?.toInt() ?? 0,
      followingCount: (map['followingCount'] as num?)?.toInt() ?? 0,
      isVerified: map['isVerified'] as bool? ?? false,
      totalViews: (map['totalViews'] as num?)?.toInt() ?? 0,
      totalLikes: (map['totalLikes'] as num?)?.toInt() ?? 0,
      socialLinks: map['socialLinks'] as String?,
    );
  }

  /// Factory from Firestore DocumentSnapshot.
  ///
  /// Extracts document ID from snapshot metadata.
  factory Author.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return Author.fromMap(data, documentId: doc.id);
  }

  /// Immutable update operations.

  /// Updates profile fields.
  Author updateProfile({String? name, String? bio, String? profileImage}) {
    return Author(
      id: id,
      name: name ?? this.name,
      email: email,
      profileImage: profileImage ?? this.profileImage,
      joinedDate: joinedDate,
      bio: bio ?? this.bio,
      articleIds: articleIds,
      followerCount: followerCount,
      followingCount: followingCount,
      isVerified: isVerified,
      totalViews: totalViews,
      totalLikes: totalLikes,
      socialLinks: socialLinks,
      isActive: isActive,
    );
  }

  /// Adds article ID to author's collection.
  /// Prevents duplicates.
  Author addArticle(String articleId) {
    if (articleIds.contains(articleId)) return this;
    return copyWith(articleIds: [...articleIds, articleId]);
  }

  /// Removes article ID (e.g., on article deletion).
  Author removeArticle(String articleId) {
    return copyWith(
      articleIds: articleIds.where((id) => id != articleId).toList(),
    );
  }

  /// Increments analytics counters immutably.
  Author incrementViews() => copyWith(totalViews: totalViews + 1);
  Author incrementLikes() => copyWith(totalLikes: totalLikes + 1);
  Author incrementFollowers() => copyWith(followerCount: followerCount + 1);

  /// Creates modified copy.
  @override
  Author copyWith({
    String? name,
    String? email,
    String? profileImage,
    String? bio,
    List<String>? articleIds,
    int? followerCount,
    int? followingCount,
    bool? isVerified,
    int? totalViews,
    int? totalLikes,
    bool? isActive,
    String? socialLinks,
  }) {
    return Author(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      profileImage: profileImage ?? this.profileImage,
      joinedDate: joinedDate,
      bio: bio ?? this.bio,
      articleIds: articleIds ?? this.articleIds,
      followerCount: followerCount ?? this.followerCount,
      followingCount: followingCount ?? this.followingCount,
      isVerified: isVerified ?? this.isVerified,
      totalViews: totalViews ?? this.totalViews,
      totalLikes: totalLikes ?? this.totalLikes,
      socialLinks: socialLinks ?? this.socialLinks,
      isActive: isActive ?? this.isActive,
    );
  }

  /// Safe timestamp parser.
  static DateTime? _parseTimestamp(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  /// Safe string list parser.
  /// Filters non-string values to prevent type crashes.
  static List<String> _parseStringList(dynamic value) {
    if (value == null) return const [];
    if (value is! List) return const [];
    return value.whereType<String>().toList();
  }

  @override
  String toString() =>
      'Author(id: $id, name: $name, articles: ${articleIds.length})';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Author && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

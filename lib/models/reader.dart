import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:pixelpost_using_flutter/models/user.dart';

/// Reader model with reading tracking and personalization.
///
/// ⚠️ ARCHITECTURE WARNING: This model stores reading history in the user document.
/// For active readers (>1000 articles), this approaches Firestore's 1MB document limit.
/// Consider migrating readingHistory to a subcollection 'users/{id}/history'.
@immutable
class Reader extends User {
  final List<String> favouriteArticleIds;
  final List<String> readArticleIds;
  final List<String> followingAuthorIds;
  final Map<String, DateTime> readingHistory;
  final List<String> bookmarkedArticleIds;
  final List<String> likedArticleIds;
  final Map<String, double> readingProgress;
  final List<String> preferredCategories;

  const Reader({
    required super.id,
    required super.name,
    required super.email,
    super.profileImage,
    required super.joinedDate,
    super.isActive = true,
    this.favouriteArticleIds = const [],
    this.readArticleIds = const [],
    this.followingAuthorIds = const [],
    this.readingHistory = const {},
    this.bookmarkedArticleIds = const [],
    this.likedArticleIds = const [],
    this.readingProgress = const {},
    this.preferredCategories = const [],
  }) : super(role: UserRole.reader);

  /// Serializes to Firestore Map.
  ///
  /// ⚠️ Excludes 'id' to prevent data duplication with Firestore metadata.
  @override
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'profileImage': profileImage,
      'joinedDate': joinedDate,
      'role': role.value, // Stable string, NOT .name
      'isActive': isActive,
      'favouriteArticleIds': favouriteArticleIds,
      'readArticleIds': readArticleIds,
      'followingAuthorIds': followingAuthorIds,
      'readingHistory': readingHistory.map(
        (key, value) => MapEntry(key, value), // Firestore handles DateTime
      ),
      'bookmarkedArticleIds': bookmarkedArticleIds,
      'likedArticleIds': likedArticleIds,
      'readingProgress': readingProgress,
      'preferredCategories': preferredCategories,
    };
  }

  /// Deserializes with defensive type checking.
  ///
  /// Requires [documentId] from Firestore snapshot.
  factory Reader.fromMap(
    Map<String, dynamic> map, {
    required String documentId,
  }) {
    // Validate critical fields
    if (map['email'] is! String) {
      throw FormatException('Reader data missing valid email');
    }

    return Reader(
      id: documentId, // Use Firestore document ID
      name: map['name'] as String? ?? 'Unknown Reader',
      email: map['email'] as String,
      profileImage: map['profileImage'] as String?,
      joinedDate: _parseTimestamp(map['joinedDate']) ?? DateTime.now(),
      isActive: map['isActive'] as bool? ?? true,
      favouriteArticleIds: _parseStringList(map['favouriteArticleIds']),
      readArticleIds: _parseStringList(map['readArticleIds']),
      followingAuthorIds: _parseStringList(map['followingAuthorIds']),
      readingHistory: _parseTimestampMap(map['readingHistory']),
      bookmarkedArticleIds: _parseStringList(map['bookmarkedArticleIds']),
      likedArticleIds: _parseStringList(map['likedArticleIds']),
      readingProgress: _parseDoubleMap(map['readingProgress']),
      preferredCategories: _parseStringList(map['preferredCategories']),
    );
  }

  factory Reader.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return Reader.fromMap(data, documentId: doc.id);
  }

  // Safe parsing helpers

  static List<String> _parseStringList(dynamic value) {
    if (value == null) return const [];
    if (value is! List) return const [];
    return value.whereType<String>().toList();
  }

  static Map<String, DateTime> _parseTimestampMap(dynamic value) {
    if (value == null) return const {};
    if (value is! Map) return const {};

    return value.map((key, val) {
      final date = _parseTimestamp(val);
      return MapEntry(key.toString(), date ?? DateTime.now());
    });
  }

  static Map<String, double> _parseDoubleMap(dynamic value) {
    if (value == null) return const {};
    if (value is! Map) return const {};

    return value.map((key, val) {
      final doubleVal = (val is num) ? val.toDouble() : 0.0;
      return MapEntry(key.toString(), doubleVal);
    });
  }

  static DateTime? _parseTimestamp(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  /// Adds article to read list with timestamp.
  ///
  /// ⚠️ This increases document size. Monitor for large readers.
  Reader markAsRead(String articleId) {
    if (readArticleIds.contains(articleId)) return this;

    final newHistory = Map<String, DateTime>.from(readingHistory)
      ..[articleId] = DateTime.now();

    return copyWith(
      readArticleIds: [...readArticleIds, articleId],
      readingHistory: newHistory,
    );
  }

  /// Toggle bookmark immutably.
  Reader toggleBookmark(String articleId) {
    final bookmarks = List<String>.from(bookmarkedArticleIds);
    if (bookmarks.contains(articleId)) {
      bookmarks.remove(articleId);
    } else {
      bookmarks.add(articleId);
    }
    return copyWith(bookmarkedArticleIds: bookmarks);
  }

  /// Update reading progress (0.0 to 1.0).
  Reader updateProgress(String articleId, double progress) {
    final newProgress = Map<String, double>.from(readingProgress)
      ..[articleId] = progress.clamp(0.0, 1.0);
    return copyWith(readingProgress: newProgress);
  }

  /// Follow/unfollow author.
  Reader toggleFollowAuthor(String authorId) {
    final following = List<String>.from(followingAuthorIds);
    if (following.contains(authorId)) {
      following.remove(authorId);
    } else {
      following.add(authorId);
    }
    return copyWith(followingAuthorIds: following);
  }

  @override
  Reader copyWith({
    String? name,
    String? email,
    String? profileImage,
    List<String>? favouriteArticleIds,
    List<String>? readArticleIds,
    List<String>? followingAuthorIds,
    Map<String, DateTime>? readingHistory,
    List<String>? bookmarkedArticleIds,
    List<String>? likedArticleIds,
    Map<String, double>? readingProgress,
    List<String>? preferredCategories,
    bool? isActive,
  }) {
    return Reader(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      profileImage: profileImage ?? this.profileImage,
      joinedDate: joinedDate,
      favouriteArticleIds: favouriteArticleIds ?? this.favouriteArticleIds,
      readArticleIds: readArticleIds ?? this.readArticleIds,
      followingAuthorIds: followingAuthorIds ?? this.followingAuthorIds,
      readingHistory: readingHistory ?? this.readingHistory,
      bookmarkedArticleIds: bookmarkedArticleIds ?? this.bookmarkedArticleIds,
      likedArticleIds: likedArticleIds ?? this.likedArticleIds,
      readingProgress: readingProgress ?? this.readingProgress,
      preferredCategories: preferredCategories ?? this.preferredCategories,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  String toString() =>
      'Reader(id: $id, name: $name, readCount: ${readArticleIds.length})';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Reader && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

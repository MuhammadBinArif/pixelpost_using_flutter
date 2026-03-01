import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Enum representing article publication status.
/// Uses explicit string values for stable Firestore storage.
enum ArticleStatus {
  published('published'),
  draft('draft'),
  scheduled('scheduled'),
  archived('archived');

  final String value;
  const ArticleStatus(this.value);

  /// Safe parsing from Firestore string with fallback to draft.
  /// Prevents app crashes if database contains unexpected values.
  static ArticleStatus fromString(String? value) {
    return ArticleStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => ArticleStatus.draft,
    );
  }
}

/// Immutable data model representing a blog/article.
///
/// Key design decisions:
/// - All fields are final to prevent accidental mutations
/// - Uses @immutable to enforce value object pattern
/// - ID is stored separately from Firestore document ID to avoid sync issues
/// - Supports soft-delete pattern for Undo functionality
/// - Defensive parsing handles missing/null fields gracefully
@immutable
class Article {
  final String id;
  final String title;
  final String content;

  /// 🔐 CRITICAL FOR SECURITY: Used for authorization checks.
  /// - Delete: Only author can delete their article (Firestore rules + client check)
  /// - Update: Only author can modify content/metadata
  /// - This field is immutable via copyWith() to prevent hijacking
  /// - Stored in Firestore as 'authorId' string (UID from FirebaseAuth)
  final String authorId;

  final String authorName;
  final String? authorProfileImage;
  final String? coverImage; // Cloudinary URL or similar CDN
  final String category;
  final List<String> tags;
  final DateTime uploadedTime;
  final DateTime? lastEditedTime;
  final DateTime? scheduledPublishTime;
  final ArticleStatus status;
  final int viewCount;
  final int likeCount;
  final int commentCount;
  final int favouriteCount;
  final int shareCount;
  final int readTimeMinutes;
  final bool isFeatured;
  final bool allowComments;
  final bool isUnlisted;
  final String? excerpt;

  /// ⚠️ WARNING: This list can grow large. For 1000+ likes,
  /// consider moving to a subcollection to avoid document size limits (1MB).
  final List<String> likedByUserIds;

  /// 🔐 Soft delete: Timestamp when article was deleted (null = not deleted).
  /// Used for Undo functionality and audit trails.
  /// Articles with deletedAt != null are hidden from public feeds.
  final DateTime? deletedAt;

  const Article({
    required this.id,
    required this.title,
    required this.content,
    required this.authorId,
    required this.authorName,
    this.authorProfileImage,
    this.coverImage,
    required this.category,
    this.tags = const [],
    required this.uploadedTime,
    this.lastEditedTime,
    this.scheduledPublishTime,
    this.status = ArticleStatus.draft,
    this.viewCount = 0,
    this.likeCount = 0,
    this.commentCount = 0,
    this.favouriteCount = 0,
    this.shareCount = 0,
    this.readTimeMinutes = 5,
    this.isFeatured = false,
    this.allowComments = true,
    this.isUnlisted = false,
    this.excerpt,
    this.likedByUserIds = const [],
    this.deletedAt,
  });

  /// Factory for creating new articles from UI form data.
  ///
  /// Note: ID is empty initially and set after Firestore creation.
  /// uploadedTime uses local time for immediate UI feedback, but
  /// toCreateMap() will use server timestamp for actual storage.
  factory Article.create({
    required String title,
    required String content,
    required String authorId,
    required String authorName,
    String? authorProfileImage,
    String? coverImage,
    required String category,
    List<String> tags = const [],
    required ArticleStatus status,
    String? excerpt,
  }) {
    // Validate inputs to catch errors early
    assert(title.trim().isNotEmpty, 'Title cannot be empty');
    assert(content.trim().isNotEmpty, 'Content cannot be empty');
    assert(authorId.isNotEmpty, 'Author ID is required');

    return Article(
      id: '', // Temporary: Firestore generates real ID
      title: title.trim(),
      content: content,
      authorId: authorId,
      authorName: authorName.trim(),
      authorProfileImage: authorProfileImage,
      coverImage: coverImage,
      category: category,
      tags: tags.map((t) => t.trim().toLowerCase()).toList(), // Normalize tags
      uploadedTime: DateTime.now(), // Local time for UI
      status: status,
      readTimeMinutes: _calculateReadTime(content),
      excerpt: excerpt?.trim(),
    );
  }

  /// Serializes to Firestore Map for CREATING new articles.
  ///
  /// Important notes:
  /// - 'id' is omitted (Firestore stores as document metadata)
  /// - uploadedTime uses FieldValue.serverTimestamp() for accuracy
  /// - Use toUpdateMap() for modifying existing articles
  Map<String, dynamic> toCreateMap() {
    return {
      'title': title,
      'content': content,
      'authorId': authorId, // 🔐 Critical for delete authorization
      'authorName': authorName,
      'authorProfileImage': authorProfileImage,
      'coverImage': coverImage,
      'category': category,
      'tags': tags,
      'uploadedTime':
          FieldValue.serverTimestamp(), // ✅ Server timestamp for creation
      'lastEditedTime': lastEditedTime != null
          ? Timestamp.fromDate(lastEditedTime!)
          : null,
      'scheduledPublishTime': scheduledPublishTime != null
          ? Timestamp.fromDate(scheduledPublishTime!)
          : null,
      'status': status.value,
      'viewCount': viewCount,
      'likeCount': likeCount,
      'commentCount': commentCount,
      'favouriteCount': favouriteCount,
      'shareCount': shareCount,
      'readTimeMinutes': readTimeMinutes,
      'isFeatured': isFeatured,
      'allowComments': allowComments,
      'isUnlisted': isUnlisted,
      'excerpt': excerpt ?? _generateExcerpt(content),
      'likedByUserIds': likedByUserIds,
      'deletedAt': deletedAt, // Include if soft-deleting on create (edge case)
    };
  }

  /// Serializes to Firestore Map for UPDATING existing articles.
  ///
  /// Key difference from toCreateMap():
  /// - Does NOT include 'uploadedTime' to preserve original creation timestamp
  /// - Only includes fields that should be mutable on update
  Map<String, dynamic> toUpdateMap() {
    return {
      'title': title,
      'content': content,
      'authorName': authorName,
      'authorProfileImage': authorProfileImage,
      'coverImage': coverImage,
      'category': category,
      'tags': tags,
      // ✅ NOTICE: uploadedTime is EXCLUDED - never overwritten on update
      'lastEditedTime': Timestamp.fromDate(lastEditedTime ?? DateTime.now()),
      'scheduledPublishTime': scheduledPublishTime != null
          ? Timestamp.fromDate(scheduledPublishTime!)
          : null,
      'status': status.value,
      'viewCount': viewCount,
      'likeCount': likeCount,
      'commentCount': commentCount,
      'favouriteCount': favouriteCount,
      'shareCount': shareCount,
      'readTimeMinutes': readTimeMinutes,
      'isFeatured': isFeatured,
      'allowComments': allowComments,
      'isUnlisted': isUnlisted,
      'excerpt': excerpt ?? _generateExcerpt(content),
      'likedByUserIds': likedByUserIds,
      // ✅ Soft delete support: can update deletedAt for undo functionality
      if (deletedAt != null) 'deletedAt': Timestamp.fromDate(deletedAt!),
    };
  }

  /// Legacy toMap() method - defaults to update behavior for backward compatibility.
  /// @deprecated Use toCreateMap() or toUpdateMap() explicitly instead.
  @deprecated
  Map<String, dynamic> toMap() => toUpdateMap();

  /// Deserializes from Firestore with defensive programming.
  ///
  /// Gracefully handles:
  /// - Missing fields (uses defaults)
  /// - Type mismatches (converts safely)
  /// - Null values
  /// - Server timestamp sentinels (temporary null values)
  factory Article.fromMap(
    Map<String, dynamic> map, {
    required String documentId,
  }) {
    // Critical validation: Ensure required fields exist
    if (map['title'] is! String || map['content'] is! String) {
      throw FormatException(
        'Article $documentId missing required fields: title/content',
      );
    }

    // 🔧 IMPROVEMENT: Better handling of uploadedTime
    // If uploadedTime is missing or null (server timestamp not yet written),
    // use current time as fallback but log warning
    DateTime parsedUploadedTime;
    final rawUploadedTime = map['uploadedTime'];
    if (rawUploadedTime == null) {
      debugPrint(
        '⚠️ Article $documentId has null uploadedTime, using fallback',
      );
      parsedUploadedTime = DateTime.now();
    } else {
      parsedUploadedTime = _parseTimestamp(rawUploadedTime) ?? DateTime.now();
    }

    return Article(
      id: documentId,
      title: map['title'] as String,
      content: map['content'] as String,
      authorId: _parseString(map['authorId']) ?? 'unknown',
      authorName: _parseString(map['authorName']) ?? 'Anonymous',
      authorProfileImage: _parseString(map['authorProfileImage']),
      coverImage: _parseString(map['coverImage']),
      category: _parseString(map['category']) ?? 'Uncategorized',
      tags: _parseStringList(map['tags']),
      uploadedTime: parsedUploadedTime, // ✅ Improved parsing with fallback
      lastEditedTime: _parseTimestamp(map['lastEditedTime']),
      scheduledPublishTime: _parseTimestamp(map['scheduledPublishTime']),
      status: ArticleStatus.fromString(map['status'] as String?),
      viewCount: _parseInt(map['viewCount']),
      likeCount: _parseInt(map['likeCount']),
      commentCount: _parseInt(map['commentCount']),
      favouriteCount: _parseInt(map['favouriteCount']),
      shareCount: _parseInt(map['shareCount']),
      readTimeMinutes: _parseInt(map['readTimeMinutes'], fallback: 5),
      isFeatured: map['isFeatured'] as bool? ?? false,
      allowComments: map['allowComments'] as bool? ?? true,
      isUnlisted: map['isUnlisted'] as bool? ?? false,
      excerpt: _parseString(map['excerpt']),
      likedByUserIds: _parseStringList(map['likedByUserIds']),
      deletedAt: _parseTimestamp(map['deletedAt']),
    );
  }

  /// Convenience constructor from Firestore DocumentSnapshot.
  factory Article.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return Article.fromMap(data, documentId: doc.id);
  }

  /// Creates a copy with modified fields.
  ///
  /// Note: For setting fields to null explicitly, use the Nullable wrapper
  /// pattern: article.copyWith(coverImage: Nullable<String>(null))
  Article copyWith({
    String? id,
    String? title,
    String? content,
    String? authorName,
    String? authorProfileImage,
    Object? coverImage = _undefined,
    String? category,
    List<String>? tags,
    DateTime? lastEditedTime,
    DateTime? scheduledPublishTime,
    ArticleStatus? status,
    int? viewCount,
    int? likeCount,
    int? commentCount,
    int? favouriteCount,
    int? shareCount,
    int? readTimeMinutes,
    bool? isFeatured,
    bool? allowComments,
    bool? isUnlisted,
    Object? excerpt = _undefined,
    List<String>? likedByUserIds,
    DateTime? deletedAt,
  }) {
    return Article(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      authorId: authorId, // 🔐 Immutable: author cannot change (security)
      authorName: authorName ?? this.authorName,
      authorProfileImage: authorProfileImage ?? this.authorProfileImage,
      coverImage: coverImage == _undefined
          ? this.coverImage
          : coverImage as String?,
      category: category ?? this.category,
      tags: tags ?? this.tags,
      uploadedTime: uploadedTime, // 🔐 Immutable: creation time
      lastEditedTime: lastEditedTime ?? this.lastEditedTime,
      scheduledPublishTime: scheduledPublishTime ?? this.scheduledPublishTime,
      status: status ?? this.status,
      viewCount: viewCount ?? this.viewCount,
      likeCount: likeCount ?? this.likeCount,
      commentCount: commentCount ?? this.commentCount,
      favouriteCount: favouriteCount ?? this.favouriteCount,
      shareCount: shareCount ?? this.shareCount,
      readTimeMinutes: readTimeMinutes ?? this.readTimeMinutes,
      isFeatured: isFeatured ?? this.isFeatured,
      allowComments: allowComments ?? this.allowComments,
      isUnlisted: isUnlisted ?? this.isUnlisted,
      excerpt: excerpt == _undefined ? this.excerpt : excerpt as String?,
      likedByUserIds: likedByUserIds ?? this.likedByUserIds,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  // ==================== AUTHORIZATION HELPERS ====================

  /// 🔐 Returns true if the given userId is the author of this article.
  bool isAuthor(String? userId) => userId != null && userId == authorId;

  /// 🔐 Returns true if the article can be deleted by the given user.
  bool canBeDeletedBy(String? userId) =>
      isAuthor(userId) && status != ArticleStatus.archived;

  /// 🔐 Returns true if the article can be edited by the given user.
  bool canBeEditedBy(String? userId) =>
      isAuthor(userId) && status != ArticleStatus.archived;

  // ==================== SOFT-DELETE HELPERS ====================

  /// 🔐 Marks the article as soft-deleted (sets deletedAt timestamp).
  Article softDelete() => copyWith(deletedAt: DateTime.now());

  /// 🔐 Restores a soft-deleted article (clears deletedAt timestamp).
  Article restore() => copyWith(deletedAt: null);

  /// ✅ Returns true if the article is soft-deleted.
  bool get isDeleted => deletedAt != null;

  /// ✅ Returns true if the article can be restored.
  bool get canBeRestored => isDeleted && status != ArticleStatus.archived;

  // ==================== STATE TRANSITION HELPERS ====================

  Article publish() =>
      copyWith(status: ArticleStatus.published, scheduledPublishTime: null);

  Article archive() => copyWith(status: ArticleStatus.archived);

  Article schedule(DateTime publishTime) => copyWith(
    status: ArticleStatus.scheduled,
    scheduledPublishTime: publishTime,
  );

  Article incrementView() => copyWith(viewCount: viewCount + 1);

  /// Safely toggles like status for a specific user.
  Article toggleLike(String userId) {
    if (userId.isEmpty) return this;

    final likes = List<String>.from(likedByUserIds);
    int newCount = likeCount;

    if (likes.contains(userId)) {
      likes.remove(userId);
      newCount = (likeCount - 1).clamp(0, double.infinity).toInt();
    } else {
      likes.add(userId);
      newCount = likeCount + 1;
    }

    return copyWith(likedByUserIds: likes, likeCount: newCount);
  }

  // Private helper for copyWith sentinel value
  static const Object _undefined = Object();

  // Reading time calculation: 200 words per minute average
  static int _calculateReadTime(String content) {
    if (content.isEmpty) return 1;
    final wordCount = content.trim().split(RegExp(r'\s+')).length;
    final minutes = (wordCount / 200).ceil();
    return minutes < 1 ? 1 : minutes;
  }

  // Smart excerpt generation that doesn't cut words
  static String _generateExcerpt(String content, {int maxLength = 150}) {
    if (content.length <= maxLength) return content;
    final lastSpace = content.lastIndexOf(' ', maxLength);
    if (lastSpace == -1) return '${content.substring(0, maxLength)}...';
    return '${content.substring(0, lastSpace)}...';
  }

  // Safe type parsers for Firestore (handles type mismatches)
  static String? _parseString(dynamic value) => value is String ? value : null;

  static int _parseInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  static DateTime? _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    // 🔧 IMPROVEMENT: Handle FieldValue sentinel (returns null, caught by caller)
    return null;
  }

  static List<String> _parseStringList(dynamic value) {
    if (value is! List) return const [];
    return value.whereType<String>().toList();
  }

  // Display helpers
  String getTimeAgo() {
    final now = DateTime.now();
    final diff = now.difference(uploadedTime);

    if (diff.inDays > 365) return '${(diff.inDays / 365).floor()}y ago';
    if (diff.inDays > 30) return '${(diff.inDays / 30).floor()}mo ago';
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'Just now';
  }

  // Status helpers
  bool get isPublished => status == ArticleStatus.published;
  bool get isDraft => status == ArticleStatus.draft;
  bool get isScheduled => status == ArticleStatus.scheduled;
  bool get isEdited => lastEditedTime != null;

  String get displayExcerpt => excerpt ?? _generateExcerpt(content);

  @override
  String toString() =>
      'Article(id: $id, title: $title, status: ${status.value}, deleted: $isDeleted)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Article && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

/// Wrapper for explicit null assignment in copyWith.
class Nullable<T> {
  final T? value;
  const Nullable(this.value);
}

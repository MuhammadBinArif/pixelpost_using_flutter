import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

// ==========================================
// NOTIFICATION TYPE ENUM
// ==========================================

/// Types of app notifications for type-safe UI handling.
enum NotificationType {
  like('like'),
  comment('comment'),
  follow('follow'),
  newArticle('new_article'),
  mention('mention'),
  system('system');

  final String value;
  const NotificationType(this.value);

  static NotificationType fromString(String? value) {
    return NotificationType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => NotificationType.system,
    );
  }
}

// ==========================================
// COMMENT MODEL
// ==========================================

/// Represents a comment on an article with threading support.
///
/// Implements soft-delete pattern: when [isDeleted] is true,
/// [displayContent] returns placeholder text instead of actual content.
/// This preserves thread structure while removing offensive content.
@immutable
class Comment {
  final String id;
  final String articleId;
  final String userId;
  final String userName;
  final String? userProfileImage;
  final String content;
  final DateTime postedTime;
  final DateTime? editedTime;
  final int likeCount;
  final String? parentCommentId; // Null for top-level comments
  final bool isDeleted;
  final bool isReported;

  const Comment({
    required this.id,
    required this.articleId,
    required this.userId,
    required this.userName,
    this.userProfileImage,
    required this.content,
    required this.postedTime,
    this.editedTime,
    this.likeCount = 0,
    this.parentCommentId,
    this.isDeleted = false,
    this.isReported = false,
  });

  /// Serializer for Firestore.
  ///
  /// Note: [id] is NOT included since Firestore stores it as document metadata.
  /// Including it creates data duplication.
  Map<String, dynamic> toMap() {
    return {
      'articleId': articleId,
      'userId': userId,
      'userName': userName,
      'userProfileImage': userProfileImage,
      'content': content,
      'postedTime': postedTime, // Firestore handles DateTime
      'editedTime': editedTime,
      'likeCount': likeCount,
      'parentCommentId': parentCommentId,
      'isDeleted': isDeleted,
      'isReported': isReported,
    };
  }

  /// Deserializer with defensive validation.
  ///
  /// Throws [FormatException] if critical fields are missing or wrong type.
  factory Comment.fromMap(
    Map<String, dynamic> map, {
    required String documentId,
  }) {
    // Validate required relationships exist
    if (map['articleId'] is! String) {
      throw FormatException('Comment missing valid articleId');
    }
    if (map['userId'] is! String) {
      throw FormatException('Comment missing valid userId');
    }

    return Comment(
      id: documentId, // Use Firestore document ID
      articleId: map['articleId'] as String,
      userId: map['userId'] as String,
      userName: map['userName'] as String? ?? 'Unknown',
      userProfileImage: map['userProfileImage'] as String?,
      content: map['content'] as String? ?? '',
      postedTime: _parseTimestamp(map['postedTime']) ?? DateTime.now(),
      editedTime: _parseTimestamp(map['editedTime']),
      likeCount: (map['likeCount'] as num?)?.toInt() ?? 0,
      parentCommentId: map['parentCommentId'] as String?,
      isDeleted: map['isDeleted'] as bool? ?? false,
      isReported: map['isReported'] as bool? ?? false,
    );
  }

  factory Comment.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return Comment.fromMap(data, documentId: doc.id);
  }

  /// Immutable edit operation.
  /// Automatically sets [editedTime] to current time.
  Comment edit(String newContent) {
    return Comment(
      id: id,
      articleId: articleId,
      userId: userId,
      userName: userName,
      userProfileImage: userProfileImage,
      content: newContent,
      postedTime: postedTime,
      editedTime: DateTime.now(), // Auto-set edit time
      likeCount: likeCount,
      parentCommentId: parentCommentId,
      isDeleted: isDeleted,
      isReported: isReported,
    );
  }

  /// Soft delete operation.
  /// Preserves comment structure but marks content as deleted.
  Comment softDelete() {
    return copyWith(
      isDeleted: true,
      content: '[deleted]', // Replace content for safety
    );
  }

  /// Increment like counter immutably.
  Comment incrementLike() => copyWith(likeCount: likeCount + 1);

  /// Mark as reported for moderation.
  Comment report() => copyWith(isReported: true);

  /// Creates modified copy.
  Comment copyWith({
    String? content,
    DateTime? editedTime,
    int? likeCount,
    bool? isDeleted,
    bool? isReported,
  }) {
    return Comment(
      id: id,
      articleId: articleId,
      userId: userId,
      userName: userName,
      userProfileImage: userProfileImage,
      content: content ?? this.content,
      postedTime: postedTime,
      editedTime: editedTime ?? this.editedTime,
      likeCount: likeCount ?? this.likeCount,
      parentCommentId: parentCommentId,
      isDeleted: isDeleted ?? this.isDeleted,
      isReported: isReported ?? this.isReported,
    );
  }

  /// Safe display content that respects soft-delete.
  /// UI should use this instead of accessing [content] directly.
  String get displayContent =>
      isDeleted ? '[This comment was deleted]' : content;

  /// Whether this is a reply to another comment.
  bool get isReply => parentCommentId != null;

  /// Helper: Safe timestamp parsing.
  static DateTime? _parseTimestamp(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  @override
  String toString() =>
      'Comment(id: $id, user: $userName, article: $articleId, deleted: $isDeleted)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Comment && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

// ==========================================
// APP NOTIFICATION MODEL
// ==========================================

/// Immutable model for in-app notifications.
///
/// Note: Renamed from [Notification] to avoid conflict with Flutter's
/// [Notification] class used in widget tree notifications.
@immutable
class AppNotification {
  final String id;
  final String userId; // Recipient
  final NotificationType type;
  final String title;
  final String body;
  final String? articleId;
  final String? fromUserId; // Actor who triggered it
  final String? fromUserName;
  final DateTime createdTime;
  final bool isRead;

  const AppNotification({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.body,
    this.articleId,
    this.fromUserId,
    this.fromUserName,
    required this.createdTime,
    this.isRead = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'type': type.value, // Stable string value, not .name
      'title': title,
      'body': body,
      'articleId': articleId,
      'fromUserId': fromUserId,
      'fromUserName': fromUserName,
      'createdTime': createdTime, // Firestore handles conversion
      'isRead': isRead,
    };
  }

  factory AppNotification.fromMap(
    Map<String, dynamic> map, {
    required String documentId,
  }) {
    if (map['userId'] is! String) {
      throw FormatException('Notification missing valid userId');
    }

    return AppNotification(
      id: documentId,
      userId: map['userId'] as String,
      type: NotificationType.fromString(map['type'] as String?),
      title: map['title'] as String? ?? '',
      body: map['body'] as String? ?? '',
      articleId: map['articleId'] as String?,
      fromUserId: map['fromUserId'] as String?,
      fromUserName: map['fromUserName'] as String?,
      createdTime: _parseTimestamp(map['createdTime']) ?? DateTime.now(),
      isRead: map['isRead'] as bool? ?? false,
    );
  }

  factory AppNotification.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return AppNotification.fromMap(data, documentId: doc.id);
  }

  /// Mark as read immutably.
  AppNotification markAsRead() => copyWith(isRead: true);

  /// Mark as unread (for "unread" feature).
  AppNotification markAsUnread() => copyWith(isRead: false);

  AppNotification copyWith({bool? isRead, String? title, String? body}) {
    return AppNotification(
      id: id,
      userId: userId,
      type: type,
      title: title ?? this.title,
      body: body ?? this.body,
      articleId: articleId,
      fromUserId: fromUserId,
      fromUserName: fromUserName,
      createdTime: createdTime,
      isRead: isRead ?? this.isRead,
    );
  }

  /// Helper: Safe timestamp parsing (reused from Comment).
  static DateTime? _parseTimestamp(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  @override
  String toString() =>
      'AppNotification(id: $id, type: ${type.value}, user: $userId, read: $isRead)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppNotification &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}

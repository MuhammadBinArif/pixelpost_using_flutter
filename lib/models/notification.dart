import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Types of notifications to ensure type safety in UI switch cases.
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

/// Immutable model for user notifications.
///
/// Used for both in-app notifications and push notification payloads.
/// Designed for high-volume write operations (every like/comment creates one).
@immutable
class Notification {
  final String id;
  final String userId; // Recipient ID
  final NotificationType type;
  final String title;
  final String body;
  final String? articleId; // Nullable for follow notifications
  final String? fromUserId; // Who triggered it
  final String? fromUserName;
  final DateTime createdTime;
  final bool isRead;

  const Notification({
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

  /// Serializes to Firestore Map.
  ///
  /// Uses Firestore Timestamp for createdTime to enable efficient queries:
  /// .where('createdTime', '>', Timestamp.now()) etc.
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'type': type.value,
      'title': title,
      'body': body,
      'articleId': articleId,
      'fromUserId': fromUserId,
      'fromUserName': fromUserName,
      'createdTime': createdTime, // Firestore handles DateTime conversion
      'isRead': isRead,
    };
  }

  /// Deserializes from Map with defensive null-checking.
  ///
  /// Requires documentId from Firestore snapshot to ensure ID consistency.
  factory Notification.fromMap(
    Map<String, dynamic> map, {
    required String documentId,
  }) {
    // Validate critical fields to catch corrupt data early
    if (map['userId'] is! String) {
      throw FormatException('Invalid userId in Notification');
    }
    if (map['title'] is! String) {
      throw FormatException('Invalid title in Notification');
    }

    return Notification(
      id: documentId, // Use Firestore document ID
      userId: map['userId'] as String,
      type: NotificationType.fromString(map['type'] as String?),
      title: map['title'] as String,
      body: map['body'] as String? ?? '',
      articleId: map['articleId'] as String?,
      fromUserId: map['fromUserId'] as String?,
      fromUserName: map['fromUserName'] as String?,
      createdTime: _parseTimestamp(map['createdTime']) ?? DateTime.now(),
      isRead: map['isRead'] as bool? ?? false,
    );
  }

  /// Factory from Firestore DocumentSnapshot.
  factory Notification.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return Notification.fromMap(data, documentId: doc.id);
  }

  /// Creates read/unread copy for mark-as-read functionality.
  Notification copyWith({bool? isRead, String? title, String? body}) {
    return Notification(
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

  /// Utility: Mark as read immutably.
  Notification markAsRead() => copyWith(isRead: true);

  /// Safe timestamp parser handles String, Timestamp, or DateTime.
  static DateTime? _parseTimestamp(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) {
      // Try ISO8601 first, then fallback
      return DateTime.tryParse(value);
    }
    return null;
  }

  @override
  String toString() =>
      'Notification(id: $id, type: ${type.value}, user: $userId, read: $isRead)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Notification &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}

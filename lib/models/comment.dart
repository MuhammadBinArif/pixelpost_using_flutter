// Comment Model
import 'package:cloud_firestore/cloud_firestore.dart';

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
  final String? parentCommentId;
  final bool isDeleted;
  final bool isReported;

  Comment({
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

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'articleId': articleId,
      'userId': userId,
      'userName': userName,
      'userProfileImage': userProfileImage,
      'content': content,
      'postedTime': Timestamp.fromDate(postedTime),
      'editedTime': editedTime != null ? Timestamp.fromDate(editedTime!) : null,
      'likeCount': likeCount,
      'parentCommentId': parentCommentId,
      'isDeleted': isDeleted,
      'isReported': isReported,
    };
  }

  factory Comment.fromMap(Map<String, dynamic> map) {
    return Comment(
      id: map['id'] ?? '',
      articleId: map['articleId'] ?? '',
      userId: map['userId'] ?? '',
      userName: map['userName'] ?? '',
      userProfileImage: map['userProfileImage'],
      content: map['content'] ?? '',
      postedTime: (map['postedTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      editedTime: (map['editedTime'] as Timestamp?)?.toDate(),
      likeCount: map['likeCount'] ?? 0,
      parentCommentId: map['parentCommentId'],
      isDeleted: map['isDeleted'] ?? false,
      isReported: map['isReported'] ?? false,
    );
  }

  factory Comment.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Comment.fromMap(data);
  }
}

// Notification Model
class AppNotification {
  final String id;
  final String userId;
  final String type;
  final String title;
  final String body;
  final String? articleId;
  final String? fromUserId;
  final String? fromUserName;
  final DateTime createdTime;
  final bool isRead;

  AppNotification({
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
      'id': id,
      'userId': userId,
      'type': type,
      'title': title,
      'body': body,
      'articleId': articleId,
      'fromUserId': fromUserId,
      'fromUserName': fromUserName,
      'createdTime': Timestamp.fromDate(createdTime),
      'isRead': isRead,
    };
  }

  factory AppNotification.fromMap(Map<String, dynamic> map) {
    return AppNotification(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      type: map['type'] ?? '',
      title: map['title'] ?? '',
      body: map['body'] ?? '',
      articleId: map['articleId'],
      fromUserId: map['fromUserId'],
      fromUserName: map['fromUserName'],
      createdTime:
          (map['createdTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isRead: map['isRead'] ?? false,
    );
  }

  factory AppNotification.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AppNotification.fromMap(data);
  }
}

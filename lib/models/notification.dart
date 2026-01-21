// Notification Model
class Notification {
  final String id;
  final String userId; // Recipient
  final String type; // 'like', 'comment', 'follow', 'new_article', etc.
  final String title;
  final String body;
  final String? articleId;
  final String? fromUserId;
  final String? fromUserName;
  final DateTime createdTime;
  final bool isRead;

  Notification({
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
      'createdTime': createdTime.toIso8601String(),
      'isRead': isRead,
    };
  }

  factory Notification.fromMap(Map<String, dynamic> map) {
    return Notification(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      type: map['type'] ?? '',
      title: map['title'] ?? '',
      body: map['body'] ?? '',
      articleId: map['articleId'],
      fromUserId: map['fromUserId'],
      fromUserName: map['fromUserName'],
      createdTime: DateTime.parse(map['createdTime']),
      isRead: map['isRead'] ?? false,
    );
  }
}

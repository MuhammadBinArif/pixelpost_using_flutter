// Comment Model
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
  final String? parentCommentId; // For nested replies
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
      'postedTime': postedTime.toIso8601String(),
      'editedTime': editedTime?.toIso8601String(),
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
      postedTime: DateTime.parse(map['postedTime']),
      editedTime: map['editedTime'] != null
          ? DateTime.parse(map['editedTime'])
          : null,
      likeCount: map['likeCount'] ?? 0,
      parentCommentId: map['parentCommentId'],
      isDeleted: map['isDeleted'] ?? false,
      isReported: map['isReported'] ?? false,
    );
  }
}

// Article Model
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pixelpost_using_flutter/models/user.dart';

class Article {
  final String id;
  final String title;
  final String content;
  final String authorId;
  final String authorName;
  final String? authorProfileImage;
  final String? coverImage;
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
  final List<String> likedByUserIds;

  Article({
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
    this.status = ArticleStatus.published,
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
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'authorId': authorId,
      'authorName': authorName,
      'authorProfileImage': authorProfileImage,
      'coverImage': coverImage,
      'category': category,
      'tags': tags,
      'uploadedTime': Timestamp.fromDate(uploadedTime),
      'lastEditedTime': lastEditedTime != null
          ? Timestamp.fromDate(lastEditedTime!)
          : null,
      'scheduledPublishTime': scheduledPublishTime != null
          ? Timestamp.fromDate(scheduledPublishTime!)
          : null,
      'status': status.name,
      'viewCount': viewCount,
      'likeCount': likeCount,
      'commentCount': commentCount,
      'favouriteCount': favouriteCount,
      'shareCount': shareCount,
      'readTimeMinutes': readTimeMinutes,
      'isFeatured': isFeatured,
      'allowComments': allowComments,
      'isUnlisted': isUnlisted,
      'excerpt': excerpt,
      'likedByUserIds': likedByUserIds,
    };
  }

  factory Article.fromMap(Map<String, dynamic> map) {
    return Article(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      content: map['content'] ?? '',
      authorId: map['authorId'] ?? '',
      authorName: map['authorName'] ?? '',
      authorProfileImage: map['authorProfileImage'],
      coverImage: map['coverImage'],
      category: map['category'] ?? '',
      tags: List<String>.from(map['tags'] ?? []),
      uploadedTime:
          (map['uploadedTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastEditedTime: (map['lastEditedTime'] as Timestamp?)?.toDate(),
      scheduledPublishTime: (map['scheduledPublishTime'] as Timestamp?)
          ?.toDate(),
      status: ArticleStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => ArticleStatus.published,
      ),
      viewCount: map['viewCount'] ?? 0,
      likeCount: map['likeCount'] ?? 0,
      commentCount: map['commentCount'] ?? 0,
      favouriteCount: map['favouriteCount'] ?? 0,
      shareCount: map['shareCount'] ?? 0,
      readTimeMinutes: map['readTimeMinutes'] ?? 5,
      isFeatured: map['isFeatured'] ?? false,
      allowComments: map['allowComments'] ?? true,
      isUnlisted: map['isUnlisted'] ?? false,
      excerpt: map['excerpt'],
      likedByUserIds: List<String>.from(map['likedByUserIds'] ?? []),
    );
  }

  factory Article.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Article.fromMap(data);
  }

  String getTimeAgo() {
    final difference = DateTime.now().difference(uploadedTime);

    if (difference.inDays > 365) {
      return '${(difference.inDays / 365).floor()}y ago';
    } else if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()}mo ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  bool get isPublished => status == ArticleStatus.published;
  bool get isDraft => status == ArticleStatus.draft;
  bool get isEdited => lastEditedTime != null;

  Article copyWith({
    String? title,
    String? content,
    String? coverImage,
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
    bool? isFeatured,
    bool? allowComments,
    bool? isUnlisted,
    String? excerpt,
    List<String>? likedByUserIds,
  }) {
    return Article(
      id: id,
      title: title ?? this.title,
      content: content ?? this.content,
      authorId: authorId,
      authorName: authorName,
      authorProfileImage: authorProfileImage,
      coverImage: coverImage ?? this.coverImage,
      category: category ?? this.category,
      tags: tags ?? this.tags,
      uploadedTime: uploadedTime,
      lastEditedTime: lastEditedTime ?? this.lastEditedTime,
      scheduledPublishTime: scheduledPublishTime ?? this.scheduledPublishTime,
      status: status ?? this.status,
      viewCount: viewCount ?? this.viewCount,
      likeCount: likeCount ?? this.likeCount,
      commentCount: commentCount ?? this.commentCount,
      favouriteCount: favouriteCount ?? this.favouriteCount,
      shareCount: shareCount ?? this.shareCount,
      readTimeMinutes: readTimeMinutes,
      isFeatured: isFeatured ?? this.isFeatured,
      allowComments: allowComments ?? this.allowComments,
      isUnlisted: isUnlisted ?? this.isUnlisted,
      excerpt: excerpt ?? this.excerpt,
      likedByUserIds: likedByUserIds ?? this.likedByUserIds,
    );
  }
}

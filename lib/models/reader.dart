import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pixelpost_using_flutter/models/user.dart';

class Reader extends User {
  final List<String> favouriteArticleIds;
  final List<String> readArticleIds;
  final List<String> followingAuthorIds;
  final Map<String, DateTime> readingHistory;
  final List<String> bookmarkedArticleIds;
  final List<String> likedArticleIds;
  final Map<String, double> readingProgress;
  final List<String> preferredCategories;

  Reader({
    required super.id,
    required super.name,
    required super.email,
    super.profileImage,
    required super.joinedDate,
    super.isActive,
    this.favouriteArticleIds = const [],
    this.readArticleIds = const [],
    this.followingAuthorIds = const [],
    this.readingHistory = const {},
    this.bookmarkedArticleIds = const [],
    this.likedArticleIds = const [],
    this.readingProgress = const {},
    this.preferredCategories = const [],
  }) : super(role: UserRole.reader);

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'profileImage': profileImage,
      'joinedDate': Timestamp.fromDate(joinedDate),
      'role': role.name,
      'isActive': isActive,
      'favouriteArticleIds': favouriteArticleIds,
      'readArticleIds': readArticleIds,
      'followingAuthorIds': followingAuthorIds,
      'readingHistory': readingHistory.map(
        (key, value) => MapEntry(key, Timestamp.fromDate(value)),
      ),
      'bookmarkedArticleIds': bookmarkedArticleIds,
      'likedArticleIds': likedArticleIds,
      'readingProgress': readingProgress,
      'preferredCategories': preferredCategories,
    };
  }

  factory Reader.fromMap(Map<String, dynamic> map) {
    return Reader(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      profileImage: map['profileImage'],
      joinedDate: (map['joinedDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isActive: map['isActive'] ?? true,
      favouriteArticleIds: List<String>.from(map['favouriteArticleIds'] ?? []),
      readArticleIds: List<String>.from(map['readArticleIds'] ?? []),
      followingAuthorIds: List<String>.from(map['followingAuthorIds'] ?? []),
      readingHistory:
          (map['readingHistory'] as Map<String, dynamic>?)?.map(
            (key, value) => MapEntry(key, (value as Timestamp).toDate()),
          ) ??
          {},
      bookmarkedArticleIds: List<String>.from(
        map['bookmarkedArticleIds'] ?? [],
      ),
      likedArticleIds: List<String>.from(map['likedArticleIds'] ?? []),
      readingProgress:
          (map['readingProgress'] as Map<String, dynamic>?)?.map(
            (key, value) => MapEntry(key, (value as num).toDouble()),
          ) ??
          {},
      preferredCategories: List<String>.from(map['preferredCategories'] ?? []),
    );
  }

  factory Reader.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Reader.fromMap(data);
  }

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
}

class ReaderModel {
  final String id;
  final String name;
  final String email;
  final String? profileImage;
  final DateTime joinedDate;
  final List<String> favouriteArticleIds;
  final List<String> readArticleIds;
  final List<String> followingAuthorIds;
  final Map<String, DateTime> readingHistory;
  final List<String> bookmarkedArticleIds;

  ReaderModel({
    required this.id,
    required this.name,
    required this.email,
    this.profileImage,
    required this.joinedDate,
    this.favouriteArticleIds = const [],
    this.readArticleIds = const [],
    this.followingAuthorIds = const [],
    this.readingHistory = const {},
    this.bookmarkedArticleIds = const [],
  });

  // Convert reader to Map
  Map<String, dynamic> toMap() {
    return {
      "id": id,
      "name": name,
      "email": email,
      "profileImage": profileImage,
      "joinedDate": joinedDate.toIso8601String(),
      "favouriteArticleIds": favouriteArticleIds,
      "readArticleIds": readArticleIds,
      "followingAuthorIds": followingAuthorIds,
      "readingHistory": readingHistory,
      "bookmarkedAction": bookmarkedArticleIds,
    };
  }

  // Retreiving from databaase
  factory ReaderModel.fromMap(Map<String, dynamic> map) {
    return ReaderModel(
      id: map["id"] ?? "",
      name: map["name"] ?? "",
      email: map["email"] ?? "",
      profileImage: map["profileImage"],
      joinedDate: DateTime.parse(map["joinedDate"]),
      favouriteArticleIds: List<String>.from(map["favouriteArticleIds"] ?? []),
      readArticleIds: List<String>.from(map["readArticleIds"] ?? []),
      followingAuthorIds: List<String>.from(map["followingAuthorIds"] ?? []),
      readingHistory:
          (map["readingHistory"] as Map<String, dynamic>?)?.map(
            (key, value) => MapEntry(key, DateTime.parse(value)),
          ) ??
          {},
      bookmarkedArticleIds: List<String>.from(
        map["bookmarkedArticleIds"] ?? [],
      ),
    );
  }
}

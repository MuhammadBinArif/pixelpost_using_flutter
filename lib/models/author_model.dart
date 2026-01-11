import 'package:flutter/cupertino.dart';

class AuthorModel {
  final String id;
  final String name;
  final String email;
  final String? profileImage;
  final String? bio;
  final DateTime joinedDate;
  final List<String> articleIds;
  final int followerCount;
  final int followingCount;
  final bool isVerified;

  AuthorModel({
    required this.id,
    required this.name,
    required this.email,
    required this.profileImage,
    required this.bio,
    required this.joinedDate,
    required this.articleIds,
    required this.followerCount,
    required this.followingCount,
    required this.isVerified,
  });

  // Convert AuthorModel to Map(For database storage)
  Map<String, dynamic> toMap() {
    return {
      "id": id,
      "name": name,
      "email": email,
      "profileImage": profileImage,
      "bio": bio,
      "joinedData": joinedDate.toIso8601String(),
      "articleIds": articleIds,
      "followerCount": followerCount,
      "followingCount": followingCount,
      "isVerified": isVerified,
    };
  }

  // Create AuthorModel from Map(For database retrieval)
  factory AuthorModel.fromMap(Map<String, dynamic> map) {
    return AuthorModel(
      id: map["id"] ?? "",
      name: map["name"] ?? "",
      email: map["email"] ?? "",
      profileImage: map["profileImage"] ?? "",
      bio: map["bio"] ?? "",
      joinedDate: DateTime.parse(map["joinedData"] ?? ""),
      articleIds: List<String>.from(map["articleIds"] ?? []),
      followerCount: map["followerCount"] ?? 0,
      followingCount: map["followingCount"] ?? 0,
      isVerified: map["isVerified"] ?? false,
    );
  }
}

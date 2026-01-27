// Author Model
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pixelpost_using_flutter/models/user.dart';

class Author extends User {
  final String? bio;
  final List<String> articleIds;
  final int followerCount;
  final int followingCount;
  final bool isVerified;
  final int totalViews;
  final int totalLikes;
  final String? socialLinks;

  Author({
    required super.id,
    required super.name,
    required super.email,
    super.profileImage,
    required super.joinedDate,
    super.isActive,
    this.bio,
    this.articleIds = const [],
    this.followerCount = 0,
    this.followingCount = 0,
    this.isVerified = false,
    this.totalViews = 0,
    this.totalLikes = 0,
    this.socialLinks,
  }) : super(role: UserRole.author);

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'profileImage': profileImage,
      'joinedDate': Timestamp.fromDate(joinedDate),
      'role': role.name,
      'isActive': isActive,
      'bio': bio,
      'articleIds': articleIds,
      'followerCount': followerCount,
      'followingCount': followingCount,
      'isVerified': isVerified,
      'totalViews': totalViews,
      'totalLikes': totalLikes,
      'socialLinks': socialLinks,
    };
  }

  factory Author.fromMap(Map<String, dynamic> map) {
    return Author(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      profileImage: map['profileImage'],
      joinedDate: (map['joinedDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isActive: map['isActive'] ?? true,
      bio: map['bio'],
      articleIds: List<String>.from(map['articleIds'] ?? []),
      followerCount: map['followerCount'] ?? 0,
      followingCount: map['followingCount'] ?? 0,
      isVerified: map['isVerified'] ?? false,
      totalViews: map['totalViews'] ?? 0,
      totalLikes: map['totalLikes'] ?? 0,
      socialLinks: map['socialLinks'],
    );
  }

  factory Author.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Author.fromMap(data);
  }

  Author copyWith({
    String? name,
    String? email,
    String? profileImage,
    String? bio,
    List<String>? articleIds,
    int? followerCount,
    int? followingCount,
    bool? isVerified,
    int? totalViews,
    int? totalLikes,
    bool? isActive,
  }) {
    return Author(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      profileImage: profileImage ?? this.profileImage,
      joinedDate: joinedDate,
      bio: bio ?? this.bio,
      articleIds: articleIds ?? this.articleIds,
      followerCount: followerCount ?? this.followerCount,
      followingCount: followingCount ?? this.followingCount,
      isVerified: isVerified ?? this.isVerified,
      totalViews: totalViews ?? this.totalViews,
      totalLikes: totalLikes ?? this.totalLikes,
      isActive: isActive ?? this.isActive,
    );
  }
}

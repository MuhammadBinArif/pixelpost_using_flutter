import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pixelpost_using_flutter/models/author.dart';
import 'package:pixelpost_using_flutter/models/reader.dart';

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get author by ID
  Future<Author?> getAuthor(String authorId) async {
    final doc = await _firestore.collection('authors').doc(authorId).get();
    return doc.exists ? Author.fromFirestore(doc) : null;
  }

  // Get reader by ID
  Future<Reader?> getReader(String readerId) async {
    final doc = await _firestore.collection('readers').doc(readerId).get();
    return doc.exists ? Reader.fromFirestore(doc) : null;
  }

  // Update reader favorites
  Future<void> toggleFavorite(String readerId, String articleId) async {
    final readerRef = _firestore.collection('readers').doc(readerId);
    final doc = await readerRef.get();
    final favorites = List<String>.from(
      doc.data()?['favouriteArticleIds'] ?? [],
    );

    if (favorites.contains(articleId)) {
      favorites.remove(articleId);
    } else {
      favorites.add(articleId);
    }

    await readerRef.update({'favouriteArticleIds': favorites});
  }
}

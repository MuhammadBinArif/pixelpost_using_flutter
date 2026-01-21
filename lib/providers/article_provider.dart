import 'package:flutter/foundation.dart';
import 'package:pixelpost_using_flutter/models/article.dart';
import 'package:pixelpost_using_flutter/models/user.dart';

class ArticleProvider extends ChangeNotifier {
  List<Article> _articles = [];
  List<Article> _myArticles = [];
  Article? _selectedArticle;
  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  List<Article> get articles => _articles;
  List<Article> get myArticles => _myArticles;
  Article? get selectedArticle => _selectedArticle;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Get published articles
  List<Article> get publishedArticles =>
      _articles.where((a) => a.status == ArticleStatus.published).toList();

  // Get featured articles
  List<Article> get featuredArticles =>
      _articles.where((a) => a.isFeatured && a.isPublished).toList();

  // Fetch all articles
  Future<void> fetchAllArticles() async {
    _isLoading = true;
    notifyListeners();

    try {
      // TODO: Fetch from database
      await Future.delayed(const Duration(seconds: 1));

      // Mock data
      _articles = [
        Article(
          id: "1",
          title: "Getting started with Flutter..",
          content:
              "Flutter is amazing and a cross-platform development framework",
          authorId: "author1",
          authorName: "John DOe",
          category: "Technology",
          uploadedTime: DateTime.now().subtract(const Duration(days: 2)),
          readTimeMinutes: 5,
        ),
        // Add more mock Articles
      ];
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  // Fetch articles by author
  Future<void> fetchMyArticles(String authorId) async {
    _isLoading = true;
    notifyListeners();

    try {
      // TODO: Fetch author's articles from database
      await Future.delayed(const Duration(seconds: 1));

      _myArticles = _articles.where((a) => a.authorId == authorId).toList();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  // Create new article
  Future<bool> createArticle(Article article) async {
    // TODO: Save to database
    await Future.delayed(const Duration(seconds: 1));

    _articles.insert(0, article);
    _myArticles.insert(0, article);
    notifyListeners();
    return true;
  }

  // Update article
  Future<bool> updateArticle(Article updatedArticle) async {
    try {
      // TODO: Update in database
      await Future.delayed(const Duration(seconds: 1));

      // Update local data
      final index = _articles.indexWhere((a) => a.id == updatedArticle.id);
      if (index != -1) {
        _articles[index] = updatedArticle;
      }

      final myIndex = _myArticles.indexWhere((a) => a.id == updatedArticle.id);
      if (index != -1) {
        _myArticles[myIndex] = updatedArticle;
      }

      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  // Delete Article
  Future<bool> deleteArticle(String articleId) async {
    try {
      // TODO: Delete from database
      await Future.delayed(const Duration(seconds: 1));

      // Remove from local data
      _articles.removeWhere((a) => a.id == articleId);
      _myArticles.removeWhere((a) => a.id == articleId);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  // Increment view count
  Future<void> incrementViewCount(String articleId) async {
    try {
      final index = _articles.indexWhere((a) => a.id == articleId);
      if (index != -1) {
        _articles[index] = _articles[index].copyWith(
          viewCount: _articles[index].viewCount + 1,
        );
      }
      notifyListeners();

      // TODO: Update in database
    } catch (e) {
      _errorMessage = e.toString();
    }
  }

  // Set selected article
  void setSelectedArticle(Article? article) {
    _selectedArticle = article;
    notifyListeners();
  }

  // Search articles
  List<Article> searchArticles(String qeury) {
    if (qeury.isEmpty) return _articles;

    return _articles.where((article) {
      return article.title.toLowerCase().contains(qeury.toLowerCase()) ||
          article.content.toLowerCase().contains(qeury.toLowerCase()) ||
          article.tags.any(
            (tag) => tag.toLowerCase().contains(qeury.toLowerCase()),
          );
    }).toList();
  }

  // Filter by category
  List<Article> filterByCategory(String category) {
    return _articles.where((a) => a.category == category).toList();
  }
}

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:pixelpost_using_flutter/models/article.dart';

/// Manages article data with Firestore integration.
///
/// Architecture decisions:
/// - Separates real-time streams from pagination to avoid conflicts
/// - Uses optimistic updates for responsive UI with rollback on error
/// - Implements debouncing for search to reduce Firestore reads
/// - Tracks pending operations to prevent race conditions
class ArticleProvider extends ChangeNotifier {
  // State
  List<Article> _articles = [];
  List<Article> _myArticles = [];
  Article? _selectedArticle;
  bool _isLoading = false;
  bool _isLoadingMore = false;
  String? _errorMessage;

  // Pagination
  DocumentSnapshot? _lastDocument;
  static const int _pageSize = 10;
  bool _hasMoreData = true;

  // Operation tracking to prevent race conditions (e.g., rapid like clicks)
  final Set<String> _pendingOperations = {};

  // View count debounce tracking
  final Map<String, Timer> _viewCountTimers = {};

  // Subscriptions management
  StreamSubscription<QuerySnapshot>? _articlesSubscription;
  StreamSubscription<QuerySnapshot>? _myArticlesSubscription;

  // Debounce timer for search
  Timer? _searchDebounceTimer;

  // Disposal tracking to prevent setState after dispose
  bool _isDisposed = false;

  // Getters
  List<Article> get articles => List.unmodifiable(_articles);
  List<Article> get myArticles => List.unmodifiable(_myArticles);
  Article? get selectedArticle => _selectedArticle;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  String? get errorMessage => _errorMessage;
  bool get hasMoreData => _hasMoreData;

  // Computed getters
  List<Article> get publishedArticles =>
      _articles.where((a) => a.isPublished).toList();

  List<Article> get featuredArticles =>
      _articles.where((a) => a.isFeatured && a.isPublished).toList();

  /// Safely notifies listeners only if not disposed.
  void _safeNotify() {
    if (!_isDisposed) notifyListeners();
  }

  /// Initialize real-time stream for published articles.
  ///
  /// ⚠️ Important: Do not use with fetchAllArticles() - choose one pattern.
  void initArticlesStream() {
    // Cancel any existing pagination to prevent state conflicts
    _lastDocument = null;
    _hasMoreData = true;
    _articlesSubscription?.cancel();

    _articlesSubscription = FirebaseFirestore.instance
        .collection('articles')
        .where('status', isEqualTo: 'published')
        .orderBy('uploadedTime', descending: true)
        .limit(_pageSize)
        .snapshots()
        .listen(
          (snapshot) {
            if (_isDisposed) return;

            // 🔧 FIX: Defensive parsing - skip malformed documents
            final parsedArticles = <Article>[];
            for (final doc in snapshot.docs) {
              try {
                final article = Article.fromFirestore(doc);
                parsedArticles.add(article);
              } catch (e, stackTrace) {
                debugPrint('⚠️ Failed to parse article ${doc.id}: $e');
                debugPrint(stackTrace.toString());
                // Continue processing other documents instead of failing entire list
              }
            }

            _articles = parsedArticles;
            _errorMessage = null;
            _safeNotify();
          },
          onError: (error) {
            if (_isDisposed) return;
            _errorMessage = 'Failed to load articles: $error';
            _safeNotify();
            debugPrint('Articles stream error: $error');
          },
        );
  }

  // Add to ArticleProvider temporarily
  Future<void> emergencyMigrateArticles() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('articles')
        .get();

    for (final doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      if (data['uploadedTime'] == null) {
        await doc.reference.update({
          'uploadedTime': FieldValue.serverTimestamp(),
          'status': data['status'] ?? 'draft',
        });
        print('✅ Fixed: ${doc.id}');
      }
    }
  }

  /// Manual pagination for articles (use instead of stream for large datasets).
  Future<void> fetchAllArticles({bool refresh = false}) async {
    // Cancel stream if active to prevent conflicts
    await _articlesSubscription?.cancel();
    _articlesSubscription = null;

    if (refresh) {
      _lastDocument = null;
      _articles.clear();
      _hasMoreData = true;
    }

    if (!_hasMoreData || (_isLoading || _isLoadingMore)) return;

    // Set appropriate loading state
    if (_lastDocument == null) {
      _isLoading = true;
    } else {
      _isLoadingMore = true;
    }

    _safeNotify();

    try {
      var query = FirebaseFirestore.instance
          .collection('articles')
          .where('status', isEqualTo: 'published')
          .orderBy('uploadedTime', descending: true)
          .limit(_pageSize);

      if (_lastDocument != null) {
        query = query.startAfterDocument(_lastDocument!);
      }

      final snapshot = await query.get();

      if (snapshot.docs.isEmpty) {
        _hasMoreData = false;
      } else {
        // 🔧 FIX: Defensive parsing for pagination too
        final newArticles = <Article>[];
        for (final doc in snapshot.docs) {
          try {
            final article = Article.fromFirestore(doc);
            newArticles.add(article);
          } catch (e) {
            debugPrint('⚠️ Failed to parse article ${doc.id}: $e');
          }
        }

        _articles.addAll(newArticles);
        _lastDocument = snapshot.docs.last;
        _hasMoreData = snapshot.docs.length == _pageSize;
      }

      _errorMessage = null;
    } on FirebaseException catch (e) {
      _errorMessage = _handleFirestoreError(e);
      debugPrint('Fetch articles error: ${e.code} - ${e.message}');
    } catch (e) {
      _errorMessage = 'Unexpected error: $e';
    } finally {
      _isLoading = false;
      _isLoadingMore = false;
      if (!_isDisposed) notifyListeners();
    }
  }

  /// Real-time stream for specific author's articles.
  void initMyArticlesStream(String authorId) {
    assert(authorId.isNotEmpty, 'Author ID cannot be empty');

    _myArticlesSubscription?.cancel();
    _myArticlesSubscription = FirebaseFirestore.instance
        .collection('articles')
        .where('authorId', isEqualTo: authorId)
        .orderBy('uploadedTime', descending: true)
        .snapshots()
        .listen(
          (snapshot) {
            if (_isDisposed) return;

            // 🔧 FIX: Defensive parsing
            final parsedArticles = <Article>[];
            for (final doc in snapshot.docs) {
              try {
                final article = Article.fromFirestore(doc);
                parsedArticles.add(article);
              } catch (e) {
                debugPrint('⚠️ Failed to parse my article ${doc.id}: $e');
              }
            }

            _myArticles = parsedArticles;
            _safeNotify();
          },
          onError: (error) {
            if (_isDisposed) return;
            _errorMessage = 'Failed to load your articles: $error';
            _safeNotify();
          },
        );
  }

  /// Fetch single article by ID.
  Future<void> fetchArticleById(String articleId) async {
    if (articleId.isEmpty) {
      _errorMessage = 'Invalid article ID';
      _safeNotify();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final doc = await FirebaseFirestore.instance
          .collection('articles')
          .doc(articleId)
          .get();

      if (doc.exists) {
        _selectedArticle = Article.fromFirestore(doc);
      } else {
        _errorMessage = 'Article not found';
        _selectedArticle = null;
      }
    } on FirebaseException catch (e) {
      _errorMessage = _handleFirestoreError(e);
    } catch (e) {
      _errorMessage = 'Error loading article: $e';
    } finally {
      _isLoading = false;
      if (!_isDisposed) notifyListeners();
    }
  }

  /// Create new article.
  ///
  /// 🔐 CRITICAL FIX: Uses toCreateMap() to ensure uploadedTime is set with server timestamp.
  /// Without this, articles are created without uploadedTime and excluded from queries.
  Future<String?> createArticle(Article article) async {
    final operationKey = 'create_${article.title.hashCode}';
    if (_pendingOperations.contains(operationKey)) {
      return null; // Prevent duplicate submissions
    }

    _pendingOperations.add(operationKey);
    _isLoading = true;
    _safeNotify();

    try {
      // 🔧 FIX: Use toCreateMap() instead of toMap()
      // toCreateMap() includes 'uploadedTime': FieldValue.serverTimestamp()
      final docRef = await FirebaseFirestore.instance
          .collection('articles')
          .add(article.toCreateMap());

      // 🔧 FIX: Wait for server timestamp to be written
      // Firestore applies server timestamps asynchronously, so we wait briefly
      await Future.delayed(const Duration(milliseconds: 300));

      // Alternative: Use a snapshot listener to wait for the real data
      // But for simplicity, we fetch after a short delay
      final newDoc = await docRef.get();

      // Verify the document has the timestamp
      if (!newDoc.exists ||
          (newDoc.data() as Map<String, dynamic>)['uploadedTime'] == null) {
        debugPrint('⚠️ Warning: New article may not have server timestamp yet');
      }

      final newArticle = Article.fromFirestore(newDoc);

      // Update local state with real data
      _articles.insert(0, newArticle);
      _myArticles.insert(0, newArticle);

      _errorMessage = null;
      return docRef.id;
    } on FirebaseException catch (e) {
      _errorMessage = _handleFirestoreError(e);
      return null;
    } catch (e) {
      _errorMessage = 'Create failed: $e';
      return null;
    } finally {
      _pendingOperations.remove(operationKey);
      _isLoading = false;
      if (!_isDisposed) notifyListeners();
    }
  }

  /// Update existing article with optimistic update and rollback.
  ///
  /// 🔐 Uses toUpdateMap() which deliberately excludes uploadedTime to preserve creation time.
  Future<bool> updateArticle(Article updatedArticle) async {
    if (updatedArticle.id.isEmpty) {
      _errorMessage = 'Cannot update article without ID';
      return false;
    }

    // Find current indices and store rollback data
    final mainIndex = _articles.indexWhere((a) => a.id == updatedArticle.id);
    final myIndex = _myArticles.indexWhere((a) => a.id == updatedArticle.id);

    final oldMainArticle = mainIndex != -1 ? _articles[mainIndex] : null;
    final oldMyArticle = myIndex != -1 ? _myArticles[myIndex] : null;

    // Optimistic update
    if (mainIndex != -1) _articles[mainIndex] = updatedArticle;
    if (myIndex != -1) _myArticles[myIndex] = updatedArticle;
    if (_selectedArticle?.id == updatedArticle.id) {
      _selectedArticle = updatedArticle;
    }
    _safeNotify();

    try {
      // ✅ CORRECT: Use toUpdateMap() for updates (excludes uploadedTime)
      await FirebaseFirestore.instance
          .collection('articles')
          .doc(updatedArticle.id)
          .update(updatedArticle.toUpdateMap());

      _errorMessage = null;
      return true;
    } on FirebaseException catch (e) {
      // Rollback to previous state
      if (mainIndex != -1 && oldMainArticle != null) {
        _articles[mainIndex] = oldMainArticle;
      }
      if (myIndex != -1 && oldMyArticle != null) {
        _myArticles[myIndex] = oldMyArticle;
      }
      if (_selectedArticle?.id == updatedArticle.id && oldMainArticle != null) {
        _selectedArticle = oldMainArticle;
      }

      _errorMessage = _handleFirestoreError(e);
      _safeNotify();
      return false;
    }
  }

  /// Delete article with optimistic removal and rollback capability.
  Future<bool> deleteArticle(String articleId) async {
    if (articleId.isEmpty) return false;

    // Store removal info for rollback with original indices
    ArticleRollbackInfo? mainRollback;
    ArticleRollbackInfo? myRollback;

    final mainIndex = _articles.indexWhere((a) => a.id == articleId);
    if (mainIndex != -1) {
      mainRollback = ArticleRollbackInfo(
        article: _articles[mainIndex],
        index: mainIndex,
      );
    }

    final myIndex = _myArticles.indexWhere((a) => a.id == articleId);
    if (myIndex != -1) {
      myRollback = ArticleRollbackInfo(
        article: _myArticles[myIndex],
        index: myIndex,
      );
    }

    // Optimistic removal
    _articles.removeWhere((a) => a.id == articleId);
    _myArticles.removeWhere((a) => a.id == articleId);
    if (_selectedArticle?.id == articleId) _selectedArticle = null;
    _safeNotify();

    try {
      await FirebaseFirestore.instance
          .collection('articles')
          .doc(articleId)
          .delete();

      return true;
    } on FirebaseException catch (e) {
      // Rollback: Restore to original positions
      if (mainRollback != null) {
        _articles.insert(
          mainRollback.index.clamp(0, _articles.length),
          mainRollback.article,
        );
      }
      if (myRollback != null) {
        _myArticles.insert(
          myRollback.index.clamp(0, _myArticles.length),
          myRollback.article,
        );
      }

      _errorMessage = _handleFirestoreError(e);
      _safeNotify();
      return false;
    }
  }

  /// Increment view count with debouncing.
  Future<void> incrementViewCount(String articleId) async {
    if (articleId.isEmpty) return;

    final index = _articles.indexWhere((a) => a.id == articleId);
    if (index == -1) return;

    // Optimistic UI update
    final currentArticle = _articles[index];
    _articles[index] = currentArticle.incrementView();
    _safeNotify();

    // Cancel existing timer for this article if any
    _viewCountTimers[articleId]?.cancel();

    // Debounce Firestore write (wait 2 seconds)
    _viewCountTimers[articleId] = Timer(const Duration(seconds: 2), () async {
      try {
        await FirebaseFirestore.instance
            .collection('articles')
            .doc(articleId)
            .update({'viewCount': FieldValue.increment(1)});
        _viewCountTimers.remove(articleId);
      } on FirebaseException catch (e) {
        debugPrint('Failed to increment view: $e');
        // Revert UI on error
        if (index < _articles.length && _articles[index].id == articleId) {
          _articles[index] = currentArticle;
          if (!_isDisposed) notifyListeners();
        }
      }
    });
  }

  /// Toggle like with transaction safety and race condition prevention.
  Future<void> toggleLike(String articleId, String userId) async {
    if (articleId.isEmpty || userId.isEmpty) return;

    final operationKey = 'like_${articleId}_$userId';
    if (_pendingOperations.contains(operationKey)) return;

    _pendingOperations.add(operationKey);

    final index = _articles.indexWhere((a) => a.id == articleId);
    if (index == -1) {
      _pendingOperations.remove(operationKey);
      return;
    }

    final previousArticle = _articles[index];
    final isNowLiked = !previousArticle.likedByUserIds.contains(userId);

    // Optimistic update
    _articles[index] = previousArticle.toggleLike(userId);
    _safeNotify();

    try {
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final docRef = FirebaseFirestore.instance
            .collection('articles')
            .doc(articleId);

        final snapshot = await transaction.get(docRef);
        if (!snapshot.exists) throw Exception('Article not found');

        final currentLikes = List<String>.from(
          snapshot.data()?['likedByUserIds'] ?? [],
        );

        if (isNowLiked && !currentLikes.contains(userId)) {
          transaction.update(docRef, {
            'likeCount': FieldValue.increment(1),
            'likedByUserIds': FieldValue.arrayUnion([userId]),
          });
        } else if (!isNowLiked && currentLikes.contains(userId)) {
          transaction.update(docRef, {
            'likeCount': FieldValue.increment(-1),
            'likedByUserIds': FieldValue.arrayRemove([userId]),
          });
        }
      });
    } on FirebaseException catch (e) {
      // Revert on error
      _articles[index] = previousArticle;
      _errorMessage = 'Failed to update like: ${e.message}';
      _safeNotify();
    } finally {
      _pendingOperations.remove(operationKey);
    }
  }

  /// Client-side search (searches loaded articles only).
  List<Article> searchArticles(String query) {
    if (query.trim().isEmpty) return articles;

    final lowerQuery = query.toLowerCase().trim();
    return _articles.where((article) {
      return article.title.toLowerCase().contains(lowerQuery) ||
          article.excerpt?.toLowerCase().contains(lowerQuery) == true ||
          article.tags.any((tag) => tag.toLowerCase().contains(lowerQuery)) ||
          article.authorName.toLowerCase().contains(lowerQuery);
    }).toList();
  }

  /// Server-side search with debouncing.
  Future<void> searchArticlesServer(String query) async {
    // Cancel previous debounce
    _searchDebounceTimer?.cancel();

    if (query.trim().isEmpty) {
      await fetchAllArticles(refresh: true);
      return;
    }

    final completer = Completer<void>();

    _searchDebounceTimer = Timer(const Duration(milliseconds: 500), () async {
      if (_isDisposed) {
        completer.complete();
        return;
      }

      _isLoading = true;
      _safeNotify();

      try {
        final snapshot = await FirebaseFirestore.instance
            .collection('articles')
            .where('status', isEqualTo: 'published')
            .where('title', isGreaterThanOrEqualTo: query)
            .where('title', isLessThanOrEqualTo: '$query\uf8ff')
            .limit(20)
            .get();

        // 🔧 FIX: Defensive parsing for search results
        final parsedArticles = <Article>[];
        for (final doc in snapshot.docs) {
          try {
            final article = Article.fromFirestore(doc);
            parsedArticles.add(article);
          } catch (e) {
            debugPrint('⚠️ Failed to parse search result ${doc.id}: $e');
          }
        }

        _articles = parsedArticles;
        _errorMessage = null;
      } on FirebaseException catch (e) {
        _errorMessage = _handleFirestoreError(e);
      } finally {
        _isLoading = false;
        if (!_isDisposed) notifyListeners();
        completer.complete();
      }
    });

    return completer.future;
  }

  List<Article> filterByCategory(String category) {
    if (category.isEmpty) return articles;
    return _articles.where((a) => a.category == category).toList();
  }

  void setSelectedArticle(Article? article) {
    _selectedArticle = article;
    _safeNotify();
  }

  void clearError() {
    _errorMessage = null;
    _safeNotify();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _searchDebounceTimer?.cancel();
    for (var timer in _viewCountTimers.values) {
      timer.cancel();
    }
    _viewCountTimers.clear();
    _articlesSubscription?.cancel();
    _myArticlesSubscription?.cancel();
    super.dispose();
  }

  // Human-readable error handling
  String _handleFirestoreError(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'You don\'t have permission to perform this action';
      case 'not-found':
        return 'Article not found';
      case 'already-exists':
        return 'Article already exists';
      case 'resource-exhausted':
        return 'Too many requests. Please try again later';
      case 'failed-precondition':
        return 'Database index required. Check Firestore console.';
      case 'unavailable':
        return 'Service temporarily unavailable. Check connection.';
      default:
        return 'Database error: ${e.message}';
    }
  }
}

/// Helper class to store rollback information with original index.
class ArticleRollbackInfo {
  final Article article;
  final int index;

  ArticleRollbackInfo({required this.article, required this.index});
}

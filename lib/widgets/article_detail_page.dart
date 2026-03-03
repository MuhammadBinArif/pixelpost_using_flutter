// lib/pages/article_detail_page.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' hide User;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pixelpost_using_flutter/models/article.dart';
import 'package:pixelpost_using_flutter/utils/share_service.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';
import 'package:cached_network_image/cached_network_image.dart';

class ArticleDetailPage extends StatefulWidget {
  final Article article;

  const ArticleDetailPage({super.key, required this.article});

  @override
  State<ArticleDetailPage> createState() => _ArticleDetailPageState();
}

class _ArticleDetailPageState extends State<ArticleDetailPage> {
  late Article _article;
  bool _isLiked = false;
  bool _isBookmarked = false;
  bool _isLoadingActions = false;
  bool _isPostingComment = false; // ✅ NEW: Tracks if comment is being sent
  final String? _currentUserId = FirebaseAuth.instance.currentUser?.uid;

  // ✅ NEW: Controller for Comment Input
  final TextEditingController _commentController = TextEditingController();
  final ScrollController _scrollController =
      ScrollController(); // To scroll to comments

  @override
  void initState() {
    super.initState();
    _article = widget.article;
    _checkUserActions();

    // ✅ DEBUG: Log initialization
    debugPrint('🔍 [INIT] ArticleDetailPage initialized');
    debugPrint('🔍 [INIT] Current User ID: $_currentUserId');
    debugPrint('🔍 [INIT] Article ID: ${_article.id}');
    debugPrint('🔍 [INIT] Article authorId: ${_article.authorId}');
    debugPrint('🔍 [INIT] Is author? ${_article.isAuthor(_currentUserId)}');
  }

  @override
  void dispose() {
    // ✅ Dispose controllers to prevent memory leaks
    _commentController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ==================== COMMENT FUNCTIONALITY ====================

  /// Post a new comment to the subcollection.
  /// Saves author details (denormalized) for performance.
  /// Post a new comment to the subcollection.
  /// Saves author details (denormalized) for performance.
  Future<void> _addComment() async {
    final commentText = _commentController.text.trim();

    // Double check safety
    if (commentText.isEmpty) return;

    if (_currentUserId == null) {
      if (!mounted) return;
      _showLoginRequiredDialog();
      return;
    }

    // Close keyboard
    FocusScope.of(context).unfocus();

    // ✅ START LOADING STATE
    if (mounted) {
      setState(() => _isPostingComment = true);
    }

    try {
      // 1. Fetch current user details to save with the comment
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUserId)
          .get();

      if (!userDoc.exists) {
        throw Exception(
          'User profile not found. Please logout and login again.',
        );
      }

      final userData = userDoc.data() as Map<String, dynamic>;
      final authorName =
          userData['displayName'] ?? userData['name'] ?? 'Anonymous';
      final authorImage =
          userData['photoURL'] ?? userData['profileImage'] ?? '';

      // 2. Add comment to subcollection
      await FirebaseFirestore.instance
          .collection('articles')
          .doc(_article.id)
          .collection('comments')
          .add({
            'content': commentText,
            'authorId': _currentUserId,
            'authorName': authorName,
            'authorProfileImage': authorImage,
            'timestamp': FieldValue.serverTimestamp(),
          });

      // 3. Increment comment count on the parent article atomically
      await FirebaseFirestore.instance
          .collection('articles')
          .doc(_article.id)
          .update({'commentCount': FieldValue.increment(1)});

      // 4. Update local state immediately (Optimistic UI)
      if (mounted) {
        setState(() {
          _commentController.clear();
          // Try to update local article model safely
          try {
            _article = _article.copyWith(
              commentCount: _article.commentCount + 1,
            );
          } catch (e) {
            // Handle if copyWith isn't fully implemented in model yet
            debugPrint('Model copyWith warning: $e');
          }
        });

        // ✅ SUCCESS SNACKBAR
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('💬 Comment posted successfully!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      debugPrint('❌ [COMMENT ERROR] $e');
      if (mounted) {
        // ✅ ERROR SNACKBAR
        _showError('Failed to post comment: ${e.toString()}');
      }
    } finally {
      // ✅ STOP LOADING STATE
      if (mounted) {
        setState(() => _isPostingComment = false);
      }
    }
  }

  // ==================== DELETE & UNDO FUNCTIONALITY ====================

  /// Delete article - ✅ AUTHOR ONLY with Undo support & PROPER mounted checks
  Future<void> _deleteArticle() async {
    // 🔒 Security Check: Only author can delete
    if (!_article.isAuthor(_currentUserId)) {
      if (!mounted) return; // ✅ Guard before UI update
      debugPrint('❌ [DELETE] Unauthorized attempt by $_currentUserId');
      _showError('Only the author can delete this article');
      return;
    }

    // ✅ Confirmation Dialog
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Article?'),
        content: const Text(
          'This action can be undone within 30 days. Are you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    if (!mounted) return; // ✅ Guard after async dialog

    debugPrint('🔍 [DELETE] Starting soft delete for article: ${_article.id}');

    // ✅ Guard before setState
    if (!mounted) return;
    setState(() => _isLoadingActions = true);

    // ✅ Store original article for potential undo
    final originalArticle = _article;

    try {
      // ✅ STEP 1: Soft delete (mark with deletedAt timestamp)
      final deletedArticle = originalArticle.softDelete();

      await FirebaseFirestore.instance
          .collection('articles')
          .doc(_article.id)
          .update(deletedArticle.toUpdateMap());

      debugPrint('✅ [DELETE] Article soft-deleted: ${_article.id}');

      // ✅ STEP 2: Remove from author's published list (optional)
      await _removeFromAuthorPublishedList();

      // ✅ STEP 3: Show Undo SnackBar - GUARDED
      if (!mounted) return;

      final scaffoldMessenger = ScaffoldMessenger.of(context);

      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: const Text('🗑️ Article deleted'),
          backgroundColor: Colors.grey[800],
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: '↩️ Undo',
            textColor: Colors.blue[300],
            onPressed: () async {
              // ✅ GUARD inside async callback
              if (!mounted) return;
              await _restoreArticle(originalArticle);
              if (mounted) scaffoldMessenger.hideCurrentSnackBar();
            },
          ),
        ),
      );

      // ✅ Navigate back AFTER showing SnackBar - GUARDED
      if (mounted) Navigator.pop(context);
    } catch (e, stackTrace) {
      debugPrint('❌ [DELETE] ERROR: $e');
      debugPrint('❌ [DELETE] Stack: $stackTrace');

      // ✅ Guard before error UI
      if (!mounted) return;

      String errorMsg = 'Failed to delete article';
      if (e.toString().contains('PERMISSION_DENIED')) {
        errorMsg = 'Permission denied. Check Firestore rules.';
      }
      _showError(errorMsg);
    } finally {
      // ✅ FINAL GUARD
      if (mounted) {
        setState(() => _isLoadingActions = false);
      }
    }
  }

  /// ✅ Restore a soft-deleted article (Undo functionality) - PROPER mounted checks
  Future<void> _restoreArticle(Article articleToRestore) async {
    debugPrint('🔍 [UNDO] Restoring article: ${articleToRestore.id}');

    // ✅ Guard at start
    if (!mounted) return;
    setState(() => _isLoadingActions = true);

    try {
      // ✅ Restore by clearing deletedAt timestamp
      final restoredArticle = articleToRestore.restore();

      await FirebaseFirestore.instance
          .collection('articles')
          .doc(articleToRestore.id)
          .update(restoredArticle.toUpdateMap());

      debugPrint('✅ [UNDO] Article restored: ${articleToRestore.id}');

      // ✅ Re-add to author's published list (if tracked)
      await _addToAuthorPublishedList(articleToRestore.id);

      // ✅ Show success feedback - GUARDED
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Article restored successfully'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e, stackTrace) {
      debugPrint('❌ [UNDO] ERROR: $e');
      debugPrint('❌ [UNDO] Stack: $stackTrace');

      // ✅ Guard before error UI
      if (!mounted) return;
      _showError('Failed to restore article');
    } finally {
      // ✅ FINAL GUARD
      if (mounted) {
        setState(() => _isLoadingActions = false);
      }
    }
  }

  /// ✅ Remove article from author's published list (for delete)
  Future<void> _removeFromAuthorPublishedList() async {
    try {
      final authorRef = FirebaseFirestore.instance
          .collection('users')
          .doc(_article.authorId);

      final authorDoc = await authorRef.get();

      // ✅ No UI updates here, so mounted check not critical
      // But add guard if you later add UI feedback
      if (authorDoc.exists) {
        List<String> publishedIds = List<String>.from(
          authorDoc.data()?['publishedArticleIds'] ?? [],
        );

        if (publishedIds.contains(_article.id)) {
          publishedIds.remove(_article.id);
          await authorRef.update({'publishedArticleIds': publishedIds});
          debugPrint('✅ [DELETE] Removed from author\'s published list');
        }
      }
    } catch (e) {
      debugPrint('⚠️ [DELETE] Could not update author list: $e');
      // Non-critical: Don't fail the main delete operation for this
    }
  }

  /// ✅ Add article back to author's published list (for undo)
  Future<void> _addToAuthorPublishedList(String articleId) async {
    try {
      final authorRef = FirebaseFirestore.instance
          .collection('users')
          .doc(_article.authorId);

      final authorDoc = await authorRef.get();

      // ✅ No UI updates here, so mounted check not critical
      if (authorDoc.exists) {
        List<String> publishedIds = List<String>.from(
          authorDoc.data()?['publishedArticleIds'] ?? [],
        );

        if (!publishedIds.contains(articleId)) {
          publishedIds.add(articleId);
          await authorRef.update({'publishedArticleIds': publishedIds});
          debugPrint('✅ [UNDO] Added back to author\'s published list');
        }
      }
    } catch (e) {
      debugPrint('⚠️ [UNDO] Could not update author list: $e');
      // Non-critical: Don't fail restore for this
    }
  }

  // ==================== LIKE/BOOKMARK FUNCTIONALITY ====================

  /// Check if current user has liked/bookmarked this article
  void _checkUserActions() {
    if (_currentUserId == null) {
      debugPrint('⚠️ [CHECK] No user logged in');
      return;
    }

    // ✅ Safe: Called from initState(), but still guard for consistency
    if (!mounted) return;

    setState(() {
      _isLiked = _article.likedByUserIds.contains(_currentUserId);
      debugPrint('🔍 [CHECK] User has liked: $_isLiked');
    });
  }

  /// Toggle like on article - ✅ PROPER mounted checks
  Future<void> _toggleLike() async {
    if (_currentUserId == null) {
      if (!mounted) return; // ✅ Guard before dialog
      debugPrint('❌ [LIKE] No user logged in');
      _showLoginRequiredDialog();
      return;
    }

    if (_isLoadingActions) {
      debugPrint('⚠️ [LIKE] Action already in progress');
      return;
    }

    debugPrint('🔍 [LIKE] Starting toggle...');
    debugPrint('🔍 [LIKE] User ID: $_currentUserId');
    debugPrint('🔍 [LIKE] Article ID: ${_article.id}');
    debugPrint('🔍 [LIKE] Current state: $_isLiked');

    // ✅ Guard before setState
    if (!mounted) return;
    setState(() => _isLoadingActions = true);

    try {
      // ✅ Step 1: Optimistic UI update
      final newArticle = _article.toggleLike(_currentUserId);
      final newIsLiked = !_isLiked;

      debugPrint('🔍 [LIKE] New like count: ${newArticle.likeCount}');
      debugPrint('🔍 [LIKE] New liked state: $newIsLiked');

      // ✅ Guard before setState for UI update
      if (!mounted) return;
      setState(() {
        _article = newArticle;
        _isLiked = newIsLiked;
      });

      // ✅ Step 2: Update Firestore article using toUpdateMap()
      debugPrint('🔍 [LIKE] Updating article in Firestore...');
      await FirebaseFirestore.instance
          .collection('articles')
          .doc(_article.id)
          .update(newArticle.toUpdateMap());

      debugPrint('✅ [LIKE] Article updated successfully');

      // ✅ Step 3: Update reader's liked articles
      await _updateReaderLikedArticles(newIsLiked);
      debugPrint('✅ [LIKE] Reader profile updated');

      // ✅ Success feedback - GUARDED
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(newIsLiked ? '❤️ Liked!' : 'Like removed'),
          duration: const Duration(milliseconds: 500),
          backgroundColor: newIsLiked ? Colors.green : Colors.grey,
        ),
      );
    } catch (e, stackTrace) {
      debugPrint('❌ [LIKE] ERROR: $e');
      debugPrint('❌ [LIKE] Stack: $stackTrace');

      // ✅ Revert UI on error - GUARDED
      if (!mounted) return;

      setState(() {
        _article = widget.article;
        _isLiked = !_isLiked;
      });

      // ✅ Show specific error message - GUARDED
      String errorMsg = 'Failed to update like';
      if (e.toString().contains('PERMISSION_DENIED')) {
        errorMsg = 'Permission denied. Please check Firestore rules.';
      } else if (e.toString().contains('NOT_FOUND')) {
        errorMsg = 'Article not found';
      }
      _showError(errorMsg);
    } finally {
      // ✅ FINAL GUARD
      if (mounted) {
        setState(() => _isLoadingActions = false);
      }
    }
  }

  /// Toggle bookmark/save article - ✅ WITH toUpdateMap()
  Future<void> _toggleBookmark() async {
    // ✅ Guard before any UI interaction
    if (_currentUserId == null) {
      if (!mounted) return;
      debugPrint('❌ [BOOKMARK] No user logged in');
      _showLoginRequiredDialog();
      return;
    }

    if (_isLoadingActions) {
      debugPrint('⚠️ [BOOKMARK] Action already in progress');
      return;
    }

    debugPrint('🔍 [BOOKMARK] Starting toggle...');
    debugPrint('🔍 [BOOKMARK] User ID: $_currentUserId');
    debugPrint('🔍 [BOOKMARK] Article ID: ${_article.id}');
    debugPrint(
      '🔍 [BOOKMARK] Current favouriteCount: ${_article.favouriteCount}',
    );

    // ✅ Guard before setState
    if (!mounted) return;
    setState(() => _isLoadingActions = true);

    try {
      // ✅ STEP 1: Fetch fresh user data from Firestore
      debugPrint(
        '🔍 [BOOKMARK] Fetching user bookmark state from Firestore...',
      );
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUserId)
          .get();

      // ✅ CRITICAL: Guard after async operation
      if (!mounted) return;

      List<String> currentBookmarkedIds = [];
      bool userAlreadyBookmarked = false;

      if (userDoc.exists) {
        final userData = userDoc.data()!;
        currentBookmarkedIds = List<String>.from(
          userData['bookmarkedArticleIds'] ?? [],
        );
        userAlreadyBookmarked = currentBookmarkedIds.contains(_article.id);
        debugPrint(
          '🔍 [BOOKMARK] User already bookmarked: $userAlreadyBookmarked',
        );
      } else {
        debugPrint('⚠️ [BOOKMARK] User document not found, creating...');
      }

      // ✅ STEP 2: Determine toggle action
      final shouldAddBookmark = !userAlreadyBookmarked;
      final shouldRemoveBookmark = userAlreadyBookmarked;

      debugPrint('🔍 [BOOKMARK] shouldAddBookmark: $shouldAddBookmark');
      debugPrint('🔍 [BOOKMARK] shouldRemoveBookmark: $shouldRemoveBookmark');

      // ✅ STEP 3: Calculate new count
      int newFavouriteCount = _article.favouriteCount;
      if (shouldAddBookmark) {
        newFavouriteCount = _article.favouriteCount + 1;
      } else if (shouldRemoveBookmark) {
        newFavouriteCount = (_article.favouriteCount - 1)
            .clamp(0, double.infinity)
            .toInt();
      }

      // ✅ STEP 4: Update UI - GUARDED
      if (!mounted) return;
      setState(() {
        _isBookmarked = shouldAddBookmark;
        _article = _article.copyWith(favouriteCount: newFavouriteCount);
      });

      // ✅ STEP 5: Update Firestore using toUpdateMap()
      if (shouldAddBookmark || shouldRemoveBookmark) {
        debugPrint(
          '🔍 [BOOKMARK] Updating article favouriteCount in Firestore...',
        );
        await FirebaseFirestore.instance
            .collection('articles')
            .doc(_article.id)
            .update(_article.toUpdateMap());
        debugPrint('✅ [BOOKMARK] Article favouriteCount updated');
      }

      // ✅ STEP 6: Update user's bookmarkedArticleIds
      final updatedBookmarkedIds = List<String>.from(currentBookmarkedIds);
      if (shouldAddBookmark && !updatedBookmarkedIds.contains(_article.id)) {
        updatedBookmarkedIds.add(_article.id);
      } else if (shouldRemoveBookmark &&
          updatedBookmarkedIds.contains(_article.id)) {
        updatedBookmarkedIds.remove(_article.id);
      }

      final userRef = FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUserId);
      if (userDoc.exists) {
        await userRef.update({'bookmarkedArticleIds': updatedBookmarkedIds});
      } else {
        await userRef.set({
          'role': 'reader',
          'likedArticleIds': [],
          'bookmarkedArticleIds': updatedBookmarkedIds,
          'followingAuthorIds': [],
          'readArticleIds': [],
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      // ✅ Show feedback - GUARDED
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(shouldAddBookmark ? '🔖 Saved!' : 'Removed from saved'),
          duration: const Duration(seconds: 1),
          backgroundColor: shouldAddBookmark ? Colors.green : Colors.grey,
        ),
      );
    } catch (e, stackTrace) {
      debugPrint('❌ [BOOKMARK] ERROR: $e');
      debugPrint('❌ [BOOKMARK] Stack: $stackTrace');

      // ✅ Revert UI on error - GUARDED
      if (!mounted) return;

      setState(() {
        _article = widget.article;
        _isBookmarked = _article.likedByUserIds.contains(_currentUserId);
      });

      // ✅ Show error - GUARDED
      if (!mounted) return;

      String errorMsg = 'Failed to save article';
      if (e.toString().contains('PERMISSION_DENIED')) {
        errorMsg = 'Permission denied. Check Firestore rules.';
      }
      _showError(errorMsg);
    } finally {
      // ✅ FINAL GUARD
      if (mounted) {
        setState(() => _isLoadingActions = false);
      }
    }
  }

  /// Update reader's liked articles
  Future<void> _updateReaderLikedArticles(bool isLiked) async {
    try {
      debugPrint('🔍 [READER LIKE] Updating reader liked articles...');
      debugPrint('🔍 [READER LIKE] User ID: $_currentUserId');

      final readerDoc = FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUserId);

      final readerSnap = await readerDoc.get();

      if (!readerSnap.exists) {
        debugPrint('⚠️ [READER LIKE] Document doesn\'t exist, creating...');
        await readerDoc.set({
          'role': 'reader',
          'likedArticleIds': isLiked ? [_article.id] : [],
          'bookmarkedArticleIds': [],
          'followingAuthorIds': [],
          'readArticleIds': [],
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        debugPrint('✅ [READER LIKE] Document created');
        return;
      }

      final data = readerSnap.data()!;
      List<String> likedIds = List<String>.from(data['likedArticleIds'] ?? []);

      if (isLiked) {
        if (!likedIds.contains(_article.id)) {
          likedIds.add(_article.id);
        }
      } else {
        if (likedIds.contains(_article.id)) {
          likedIds.remove(_article.id);
        }
      }

      await readerDoc.update({'likedArticleIds': likedIds});
      debugPrint('✅ [READER LIKE] Updated successfully');
    } catch (e, stackTrace) {
      debugPrint('❌ [READER LIKE] ERROR: $e');
      debugPrint('❌ [READER LIKE] Stack: $stackTrace');
      rethrow;
    }
  }

  /// Update reader's bookmarked articles
  Future<void> _updateReaderBookmarkedArticles(bool isBookmarked) async {
    try {
      debugPrint('🔍 [READER BOOKMARK] Updating reader bookmarked articles...');
      debugPrint('🔍 [READER BOOKMARK] User ID: $_currentUserId');

      final readerDoc = FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUserId);

      final readerSnap = await readerDoc.get();

      if (!readerSnap.exists) {
        debugPrint('⚠️ [READER BOOKMARK] Document doesn\'t exist, creating...');
        await readerDoc.set({
          'role': 'reader',
          'likedArticleIds': [],
          'bookmarkedArticleIds': isBookmarked ? [_article.id] : [],
          'followingAuthorIds': [],
          'readArticleIds': [],
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        debugPrint('✅ [READER BOOKMARK] Document created');
        return;
      }

      final data = readerSnap.data()!;
      List<String> bookmarkedIds = List<String>.from(
        data['bookmarkedArticleIds'] ?? [],
      );

      if (isBookmarked) {
        if (!bookmarkedIds.contains(_article.id)) {
          bookmarkedIds.add(_article.id);
        }
      } else {
        if (bookmarkedIds.contains(_article.id)) {
          bookmarkedIds.remove(_article.id);
        }
      }

      await readerDoc.update({'bookmarkedArticleIds': bookmarkedIds});
      debugPrint('✅ [READER BOOKMARK] Updated successfully');
    } catch (e, stackTrace) {
      debugPrint('❌ [READER BOOKMARK] ERROR: $e');
      debugPrint('❌ [READER BOOKMARK] Stack: $stackTrace');
      rethrow;
    }
  }

  // ==================== SHARE & UTILITIES ====================

  /// Share article
  void _shareArticle() async {
    if (_isLoadingActions) {
      debugPrint('⚠️ [SHARE] Action already in progress');
      return;
    }

    debugPrint('🔍 [SHARE] Starting share...');
    debugPrint('🔍 [SHARE] Article: ${_article.title}');

    setState(() => _isLoadingActions = true);

    try {
      await ShareService.shareArticle(
        context: context,
        title: _article.title,
        author: _article.authorName,
        articleId: _article.id,
        coverImage: _article.coverImage ?? '',
      );
      debugPrint('✅ [SHARE] Share completed');
    } catch (e, stackTrace) {
      debugPrint('❌ [SHARE] ERROR: $e');
      debugPrint('❌ [SHARE] Stack: $stackTrace');
      if (mounted) {
        _showError('Failed to share article');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingActions = false);
      }
    }
  }

  /// Show login required dialog - ✅ ADD mounted guard
  void _showLoginRequiredDialog() {
    if (!mounted) return; // ✅ Prevent dialog on disposed widget

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Login Required'),
        content: const Text('Please login to like or save articles'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (!mounted) return; // ✅ Guard before navigation
              Navigator.pop(context);
              Navigator.pushNamed(context, '/login');
            },
            child: const Text('Login'),
          ),
        ],
      ),
    );
  }

  /// Show error SnackBar
  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
        action: SnackBarAction(
          label: 'Dismiss',
          textColor: Colors.white,
          onPressed: () {},
        ),
      ),
    );
  }

  // ==================== UI BUILD METHODS ====================

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final height = size.height;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          controller: _scrollController, // Attach scroll controller
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ✅ Back Button
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: IconButton.filled(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back_sharp),
                ),
              ),

              // ✅ Cover Image
              _buildCoverImage(height),

              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ✅ Category
                    if (_article.category.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue[50],
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: MyText(
                          text: _article.category,
                          fontsize: 12,
                          color: Colors.blue[700],
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                    const SizedBox(height: 16),

                    // ✅ Title
                    MyText(
                      text: _article.title,
                      fontsize: 24,
                      fontWeight: FontWeight.bold,
                    ),

                    const SizedBox(height: 16),

                    // ✅ Author & Meta
                    _buildAuthorRow(),

                    const SizedBox(height: 24),

                    // ✅ Divider
                    Divider(color: Colors.grey[300]),

                    const SizedBox(height: 24),

                    // ✅ Content
                    _buildContent(),

                    const SizedBox(height: 32),

                    // ✅ Interactive Stats with Buttons
                    _buildInteractiveStats(),

                    const SizedBox(height: 32),

                    // ✅ NEW: Comments Section
                    _buildCommentsSection(),

                    // Add bottom padding so content isn't hidden behind the nav bar
                    SizedBox(height: height * 0.1),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      // ✅ Bottom Action Bar
      bottomNavigationBar: _buildBottomActionBar(),
    );
  }

  Widget _buildCoverImage(double height) {
    if (_article.coverImage == null || _article.coverImage!.isEmpty) {
      return Container(
        height: height * 0.3,
        width: double.infinity,
        color: Colors.grey[200],
        child: const Icon(Icons.image, size: 60, color: Colors.grey),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: CachedNetworkImage(
        imageUrl: _article.coverImage ?? '',
        height: height * 0.3,
        width: double.infinity,
        fit: BoxFit.cover,
        placeholder: (context, url) => Container(
          color: Colors.grey[200],
          child: const Center(child: CircularProgressIndicator()),
        ),
        errorWidget: (context, url, error) => Container(
          color: Colors.grey[200],
          child: const Icon(Icons.broken_image, size: 50, color: Colors.grey),
        ),
      ),
    );
  }

  Widget _buildAuthorRow() {
    return Row(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: Colors.blue[100],
          backgroundImage:
              _article.authorProfileImage != null &&
                  _article.authorProfileImage!.isNotEmpty
              ? NetworkImage(_article.authorProfileImage!)
              : null,
          child:
              (_article.authorProfileImage == null ||
                  _article.authorProfileImage!.isEmpty)
              ? Text(
                  _article.authorName.isNotEmpty
                      ? _article.authorName[0].toUpperCase()
                      : 'A',
                  style: TextStyle(
                    color: Colors.blue[700],
                    fontWeight: FontWeight.bold,
                  ),
                )
              : null,
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MyText(
                text: _article.authorName,
                fontsize: 16,
                fontWeight: FontWeight.w600,
              ),
              MyText(
                text: _article.getTimeAgo(),
                fontsize: 12,
                color: Colors.grey,
              ),
            ],
          ),
        ),

        Row(
          children: [
            const Icon(Icons.access_time, size: 14, color: Colors.grey),
            const SizedBox(width: 4),
            MyText(
              text: '${_article.readTimeMinutes} min read',
              fontsize: 12,
              color: Colors.grey,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildContent() {
    final paragraphs = _article.content.split('\n\n');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: paragraphs
          .where((p) => p.trim().isNotEmpty)
          .map(
            (paragraph) => Padding(
              padding: const EdgeInsets.only(bottom: 16.0),
              child: Text(
                paragraph,
                style: const TextStyle(fontSize: 16, height: 1.6),
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildInteractiveStats() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildStatItem(Icons.visibility, _article.viewCount, 'Views', false),
        _buildLikeStatItem(),
        _buildStatItem(Icons.comment, _article.commentCount, 'Comments', false),
        _buildBookmarkStatItem(),
      ],
    );
  }

  Widget _buildLikeStatItem() {
    return Column(
      children: [
        GestureDetector(
          onTap: _isLoadingActions ? null : _toggleLike,
          child: Icon(
            _isLiked ? Icons.favorite : Icons.favorite_border,
            color: _isLiked ? Colors.red : Colors.grey[700],
            size: 24,
          ),
        ),
        const SizedBox(height: 4),
        MyText(
          text: _formatNumber(_article.likeCount),
          fontsize: 16,
          fontWeight: FontWeight.bold,
        ),
        MyText(text: 'Likes', fontsize: 12, color: Colors.grey),
      ],
    );
  }

  Widget _buildBookmarkStatItem() {
    return Column(
      children: [
        GestureDetector(
          onTap: _isLoadingActions ? null : _toggleBookmark,
          child: Icon(
            _isBookmarked ? Icons.bookmark : Icons.bookmark_border,
            color: _isBookmarked ? Colors.blue : Colors.grey[700],
            size: 24,
          ),
        ),
        const SizedBox(height: 4),
        MyText(
          text: _formatNumber(_article.favouriteCount),
          fontsize: 16,
          fontWeight: FontWeight.bold,
        ),
        MyText(text: 'Saved', fontsize: 12, color: Colors.grey),
      ],
    );
  }

  Widget _buildStatItem(
    IconData icon,
    int value,
    String label,
    bool isInteractive,
  ) {
    return Column(
      children: [
        Icon(icon, color: Colors.grey[700], size: 24),
        const SizedBox(height: 4),
        MyText(
          text: _formatNumber(value),
          fontsize: 16,
          fontWeight: FontWeight.bold,
        ),
        MyText(text: label, fontsize: 12, color: Colors.grey),
      ],
    );
  }

  // ==================== COMMENTS UI ====================

  /// Builds the comment list and input field
  Widget _buildCommentsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4.0),
          child: MyText(
            text: 'Comments (${_article.commentCount})',
            fontsize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),

        // Comments List (Real-time)
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('articles')
              .doc(_article.id)
              .collection('comments')
              .orderBy('timestamp', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 20.0),
                child: Center(
                  child: MyText(
                    text: 'No comments yet. Be the first!',
                    color: Colors.grey,
                  ),
                ),
              );
            }

            final comments = snapshot.data!.docs;
            return ListView.separated(
              shrinkWrap: true, // Important for inside SingleChildScrollView
              physics:
                  const NeverScrollableScrollPhysics(), // Disable list scrolling
              itemCount: comments.length,
              separatorBuilder: (ctx, index) => const Divider(),
              itemBuilder: (context, index) {
                final comment = comments[index].data() as Map<String, dynamic>;
                return _buildCommentItem(comment);
              },
            );
          },
        ),

        const SizedBox(height: 16),

        // Comment Input Field
        _buildCommentInput(),
      ],
    );
  }

  /// Individual Comment Item Widget
  Widget _buildCommentItem(Map<String, dynamic> comment) {
    final authorName = comment['authorName'] ?? 'Anonymous';
    final authorImage = comment['authorProfileImage'] ?? '';
    final content = comment['content'] ?? '';
    final timestamp = comment['timestamp'] as Timestamp?;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar
          CircleAvatar(
            radius: 20,
            backgroundImage: authorImage.isNotEmpty
                ? NetworkImage(authorImage)
                : null,
            child: authorImage.isEmpty
                ? Text(
                    authorName[0].toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  )
                : null,
          ),
          const SizedBox(width: 12),
          // Comment Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      authorName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (timestamp != null)
                      Text(
                        _getTimeAgo(timestamp.toDate()),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  content,
                  style: const TextStyle(fontSize: 14, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Input field for writing comments
  /// Input field for writing comments
  Widget _buildCommentInput() {
    final bool isButtonEnabled =
        _commentController.text.trim().isNotEmpty && !_isPostingComment;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _commentController,
              // ✅ FIX: Force rebuild when typing to update button state
              onChanged: (text) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Write a comment...',
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
              maxLines: null,
              textCapitalization: TextCapitalization.sentences,
            ),
          ),
          // ✅ FIX: Check enabled state and show loading indicator
          if (_isPostingComment)
            const Padding(
              padding: EdgeInsets.all(12.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            IconButton(
              onPressed: isButtonEnabled ? _addComment : null,
              icon: Icon(
                Icons.send,
                color: isButtonEnabled ? Colors.blue : Colors.grey,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomActionBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Bookmark Button
          IconButton.filledTonal(
            onPressed: _isLoadingActions ? null : _toggleBookmark,
            icon: Icon(_isBookmarked ? Icons.bookmark : Icons.bookmark_border),
            color: _isBookmarked ? Colors.blue : null,
            tooltip: 'Save Article',
          ),
          const SizedBox(width: 8),

          // Share Button
          IconButton.filledTonal(
            onPressed: _isLoadingActions ? null : _shareArticle,
            icon: const Icon(Icons.share),
            tooltip: 'Share Article',
          ),

          // ✅ DELETE BUTTON - Only visible to article author (using helper)
          if (_article.isAuthor(_currentUserId)) ...[
            IconButton.filledTonal(
              onPressed: _isLoadingActions ? null : _deleteArticle,
              icon: const Icon(Icons.delete_outline),
              color: Colors.red,
              tooltip: 'Delete Article',
            ),
            const SizedBox(width: 8),
          ],

          const Spacer(),

          // Like Button
          ElevatedButton.icon(
            onPressed: _isLoadingActions ? null : _toggleLike,
            icon: Icon(_isLiked ? Icons.favorite : Icons.favorite_border),
            label: const Text('Like'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _isLiked ? Colors.red : Colors.grey[200],
              foregroundColor: _isLiked ? Colors.white : Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  String _formatNumber(int number) {
    if (number < 1000) return number.toString();
    if (number < 1000000) return '${(number / 1000).toStringAsFixed(1)}K';
    return '${(number / 1000000).toStringAsFixed(1)}M';
  }

  // Helper to format time for comments (simple version)
  String _getTimeAgo(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    return '${difference.inDays}d ago';
  }
}

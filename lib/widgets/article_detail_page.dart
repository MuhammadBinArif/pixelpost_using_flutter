// lib/pages/article_detail_page.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' hide User;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pixelpost_using_flutter/models/article.dart';
import 'package:pixelpost_using_flutter/utils/share_service.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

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
  final String? _currentUserId = FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _article = widget.article;
    _checkUserActions();
  }

  /// Check if current user has liked/bookmarked this article
  void _checkUserActions() {
    if (_currentUserId == null) return;

    setState(() {
      _isLiked = _article.likedByUserIds.contains(_currentUserId);
      // Bookmark check would require fetching reader data
      // For now, we'll handle it on toggle
    });
  }

  /// Toggle like on article
  Future<void> _toggleLike() async {
    if (_currentUserId == null) {
      _showLoginRequiredDialog();
      return;
    }

    if (_isLoadingActions) return;

    setState(() => _isLoadingActions = true);

    try {
      // ✅ Update local state immediately (optimistic UI)
      final newArticle = _article.toggleLike(_currentUserId);
      final newIsLiked = !_isLiked;

      setState(() {
        _article = newArticle;
        _isLiked = newIsLiked;
      });

      // ✅ Update Firestore
      await FirebaseFirestore.instance
          .collection('articles')
          .doc(_article.id)
          .update(newArticle.toMap());

      // ✅ Update reader's liked articles if reader
      await _updateReaderLikedArticles(newIsLiked);

      debugPrint('✅ Like toggled: $newIsLiked');
    } catch (e, stackTrace) {
      debugPrint('❌ Like toggle error: $e\n$stackTrace');
      // Revert on error
      setState(() {
        _article = widget.article;
        _isLiked = !_isLiked;
      });
      _showError('Failed to update like');
    } finally {
      if (mounted) setState(() => _isLoadingActions = false);
    }
  }

  /// Toggle bookmark/save article
  Future<void> _toggleBookmark() async {
    if (_currentUserId == null) {
      _showLoginRequiredDialog();
      return;
    }

    if (_isLoadingActions) return;

    setState(() => _isLoadingActions = true);

    try {
      // ✅ Update local state
      final newIsBookmarked = !_isBookmarked;

      setState(() => _isBookmarked = newIsBookmarked);

      // ✅ Update Firestore article favourite count
      final updatedArticle = _article.copyWith(
        favouriteCount: newIsBookmarked
            ? _article.favouriteCount + 1
            : (_article.favouriteCount - 1).clamp(0, double.infinity).toInt(),
      );

      await FirebaseFirestore.instance
          .collection('articles')
          .doc(_article.id)
          .update(updatedArticle.toMap());

      // ✅ Update reader's bookmarked articles
      await _updateReaderBookmarkedArticles(newIsBookmarked);

      debugPrint('✅ Bookmark toggled: $newIsBookmarked');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              newIsBookmarked ? 'Article saved!' : 'Article removed from saved',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e, stackTrace) {
      debugPrint('❌ Bookmark toggle error: $e\n$stackTrace');
      setState(() => _isBookmarked = !_isBookmarked);
      _showError('Failed to save article');
    } finally {
      if (mounted) setState(() => _isLoadingActions = false);
    }
  }

  /// Update reader's liked article IDs in Firestore
  Future<void> _updateReaderLikedArticles(bool isLiked) async {
    try {
      final readerDoc = FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUserId);

      final readerSnap = await readerDoc.get();
      if (!readerSnap.exists) return;

      final data = readerSnap.data()!;
      List<String> likedIds = List<String>.from(data['likedArticleIds'] ?? []);

      if (isLiked) {
        if (!likedIds.contains(_article.id)) {
          likedIds.add(_article.id);
        }
      } else {
        likedIds.remove(_article.id);
      }

      await readerDoc.update({'likedArticleIds': likedIds});
      debugPrint('✅ Reader liked articles updated');
    } catch (e, stackTrace) {
      debugPrint('❌ Update reader liked error: $e\n$stackTrace');
    }
  }

  /// Update reader's bookmarked article IDs in Firestore
  Future<void> _updateReaderBookmarkedArticles(bool isBookmarked) async {
    try {
      final readerDoc = FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUserId);

      final readerSnap = await readerDoc.get();
      if (!readerSnap.exists) return;

      final data = readerSnap.data()!;
      List<String> bookmarkedIds = List<String>.from(
        data['bookmarkedArticleIds'] ?? [],
      );

      if (isBookmarked) {
        if (!bookmarkedIds.contains(_article.id)) {
          bookmarkedIds.add(_article.id);
        }
      } else {
        bookmarkedIds.remove(_article.id);
      }

      await readerDoc.update({'bookmarkedArticleIds': bookmarkedIds});
      debugPrint('✅ Reader bookmarked articles updated');
    } catch (e, stackTrace) {
      debugPrint('❌ Update reader bookmarked error: $e\n$stackTrace');
    }
  }

  /// Share article
  void _shareArticle() {
    // TODO: Implement share functionality using share_plus package
    debugPrint('🔗 Share article: ${_article.title}');
    _showError('Share feature coming soon!');
  }

  /// Show login required dialog
  void _showLoginRequiredDialog() {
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
              Navigator.pop(context);
              Navigator.pushNamed(context, '/login');
            },
            child: const Text('Login'),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final height = size.height;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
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
      child: Image.network(
        _article.coverImage!,
        height: height * 0.3,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            height: height * 0.3,
            color: Colors.grey[200],
            child: const Icon(Icons.broken_image, size: 50, color: Colors.grey),
          );
        },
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
          onTap: _toggleLike,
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
          onTap: _toggleBookmark,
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
          ),
          const SizedBox(width: 8),

          // ✅ Share Button (Updated)
          IconButton.filledTonal(
            // In your ArticleDetailPage
            onPressed: () async {
              await ShareService.shareArticle(
                title: _article.title,
                author: _article.authorName,
                articleId: _article.id,
                coverImage: _article.coverImage ?? '',
              );
            },
            icon: const Icon(Icons.share),
            tooltip: 'Share Article',
          ),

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
}

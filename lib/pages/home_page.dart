import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/models/article.dart';
import 'package:pixelpost_using_flutter/pages/author/write_article_page.dart';
import 'package:pixelpost_using_flutter/widgets/home/home_row.dart';
import 'package:pixelpost_using_flutter/widgets/my_posts_detail_page.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Stream<QuerySnapshot> _articlesStream;
  StreamSubscription<QuerySnapshot>? _streamSubscription;

  List<Article> _cachedArticles = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initializeStream();
  }

  void _initializeStream() {
    _articlesStream = FirebaseFirestore.instance
        .collection('articles')
        .where('status', isEqualTo: 'published')
        .orderBy('uploadedTime', descending: true)
        .snapshots();

    _streamSubscription = _articlesStream.listen(
      (snapshot) {
        if (!mounted) return;
        setState(() {
          try {
            _cachedArticles = snapshot.docs
                .map((doc) => Article.fromFirestore(doc))
                .toList();
            _isLoading = false;
            _errorMessage = null;
          } catch (e) {
            _errorMessage = 'Error loading articles';
            _isLoading = false;
            debugPrint('Error parsing articles: $e');
          }
        });
      },
      onError: (error) {
        if (!mounted) return;
        setState(() {
          _errorMessage = _getReadableError(error);
          _isLoading = false;
        });
      },
    );
  }

  Future<void> _refreshArticles() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
    });

    await _streamSubscription?.cancel();
    _initializeStream();

    await Future.delayed(const Duration(seconds: 5), () {
      if (!mounted) return;
      if (_isLoading) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Loading timeout';
        });
      }
    });
  }

  @override
  void dispose() {
    _streamSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    final width = MediaQuery.sizeOf(context).width;

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.white,
        body: RefreshIndicator(
          onRefresh: _refreshArticles,
          child: _buildContent(height),
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'write_article_fab',
          onPressed: _navigateToWrite,
          backgroundColor: const Color.fromARGB(255, 100, 125, 255),
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text("Write", style: TextStyle(color: Colors.white)),
        ),
      ),
    );
  }

  Widget _buildContent(double height) {
    if (_isLoading && _cachedArticles.isEmpty) {
      return _buildLoadingState();
    }

    if (_errorMessage != null && _cachedArticles.isEmpty) {
      return _buildErrorState();
    }

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.only(left: 15, top: 20, right: 15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Header(),
            SizedBox(height: height * 0.02),
            _buildFeaturedSection(height),
            SizedBox(height: height * 0.02),
            const HomeRow(),
            SizedBox(height: height * 0.03),
            _buildArticlesList(),
            SizedBox(height: height * 0.1),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(height: MediaQuery.sizeOf(context).height * 0.3),
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          const Text('Loading articles...'),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 60, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              _errorMessage ?? 'Error loading articles',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _refreshArticles,
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeaturedSection(double height) {
    if (_cachedArticles.isEmpty) {
      return _buildFeaturedPlaceholder(height);
    }

    final article = _cachedArticles.first;

    return GestureDetector(
      onTap: () => _navigateToDetail(article),
      child: Hero(
        tag: 'featured_${article.id}',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: height * 0.25,
                width: double.infinity,
                color: Colors.grey[200],
                child: article.coverImage != null
                    ? Image.network(
                        article.coverImage!,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Center(
                            child: CircularProgressIndicator(
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded /
                                        loadingProgress.expectedTotalBytes!
                                  : null,
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) =>
                            _buildImagePlaceholder(),
                      )
                    : _buildImagePlaceholder(),
              ),
            ),
            const SizedBox(height: 12),
            MyText(
              text: article.title,
              fontsize: 18,
              fontWeight: FontWeight.w600,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            MyText(
              text: "By ${article.authorName} • ${article.getTimeAgo()}",
              fontsize: 14,
              fontWeight: FontWeight.w300,
              color: Colors.grey,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeaturedPlaceholder(double height) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: height * 0.25,
            width: double.infinity,
            color: Colors.grey[200],
            child: const Center(child: CircularProgressIndicator()),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          height: 20,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: 14,
          width: 150,
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ],
    );
  }

  Widget _buildImagePlaceholder() {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.article_outlined, size: 40, color: Colors.grey),
        SizedBox(height: 8),
        Text('No Image', style: TextStyle(color: Colors.grey)),
      ],
    );
  }

  Widget _buildArticlesList() {
    if (_cachedArticles.length <= 1) {
      return _buildEmptyListState();
    }

    final articles = List<Article>.from(_cachedArticles)..removeAt(0);

    return Column(
      children: articles.map((article) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 20.0),
          child: GestureDetector(
            onTap: () => _navigateToDetail(article),
            child: _buildArticleListItem(article),
          ),
        );
      }).toList(),
    );
  }

  /// Builds a list item that matches the layout of MyPopularArticle
  Widget _buildArticleListItem(Article article) {
    return Container(
      color: Colors.transparent,
      height: 100,
      child: Row(
        children: [
          // Image
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 80,
              height: 100,
              color: Colors.grey[200],
              child: article.coverImage != null
                  ? Image.network(
                      article.coverImage!,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Center(
                          child: CircularProgressIndicator(
                            value: loadingProgress.expectedTotalBytes != null
                                ? loadingProgress.cumulativeBytesLoaded /
                                      loadingProgress.expectedTotalBytes!
                                : null,
                          ),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) =>
                          const Icon(Icons.image, color: Colors.grey),
                    )
                  : const Icon(Icons.article_outlined, color: Colors.grey),
            ),
          ),
          const SizedBox(width: 12),
          // Content
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MyText(
                  text: article.title,
                  fontsize: 16,
                  fontWeight: FontWeight.w600,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                MyText(
                  text: "By ${article.authorName}",
                  fontsize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyListState() {
    return const Padding(
      padding: EdgeInsets.all(20.0),
      child: Center(
        child: Text(
          'No more articles to show',
          style: TextStyle(color: Colors.grey),
        ),
      ),
    );
  }

  /// FIXED: Navigation without passing Article to MyPostsDetailPage
  void _navigateToDetail(Article article) {
    // Store the article data temporarily or use a state management solution
    // For now, we'll navigate directly and handle data differently

    // Option 1: Use Navigator with data (if you update MyPostsDetailPage)
    // Navigator.of(context).push(
    //   MaterialPageRoute(
    //     builder: (context) => MyPostsDetailPage(article: article),
    //   ),
    // );

    // Option 2: Navigate to hardcoded detail page (current implementation)
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => MyPostsDetailPage(article: article),
      ),
    );

    // Option 3: Pass data via arguments
    // Navigator.of(context).push(
    //   MaterialPageRoute(
    //     builder: (context) => MyPostsDetailPage(),
    //     settings: RouteSettings(arguments: article),
    //   ),
    // );
  }

  void _navigateToWrite() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (context) => const WriteArticlePage()));
  }

  String _getReadableError(dynamic error) {
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'Cannot load articles. Please check permissions.';
        case 'unavailable':
          return 'Network error. Check your connection.';
        default:
          return 'Failed to load articles.';
      }
    }
    return 'An error occurred.';
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MyText(
          text: "Find your\nFavourite articles",
          fontsize: 30,
          fontWeight: FontWeight.w600,
        ),
        SizedBox(height: 8),
        MyText(
          text: "Discover amazing stories from our community",
          fontsize: 16,
          fontWeight: FontWeight.w400,
          color: Colors.grey,
        ),
      ],
    );
  }
}

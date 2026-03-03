// lib/pages/saved_page.dart
import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide User;
import 'package:pixelpost_using_flutter/models/article.dart';
import 'package:pixelpost_using_flutter/pages/explore_page.dart';
import 'package:pixelpost_using_flutter/widgets/article_detail_page.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';
import 'package:pixelpost_using_flutter/utils/animations/page_animations.dart';

class SavedPage extends StatefulWidget {
  const SavedPage({super.key});

  @override
  State<SavedPage> createState() => _SavedPageState();
}

class _SavedPageState extends State<SavedPage> {
  // ✅ Animation methods are now static - no instance needed
  // final _animations = PageAnimations.instance; // ❌ Remove this

  StreamSubscription<DocumentSnapshot>? _userSubscription;
  List<Article> _savedArticles = [];
  List<Article> _filteredArticles = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _searchQuery = '';
  bool _isGridView = true;
  final String? _userId = FirebaseAuth.instance.currentUser?.uid;

  // ✅ AnimatedList key for smooth item animations
  final GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();

  // Add to _SavedPageState class
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  @override
  void initState() {
    super.initState();
    _initializeStream();

    // ✅ Listen for connectivity changes
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
      List<ConnectivityResult> results,
    ) {
      final hasInternet = !results.contains(ConnectivityResult.none);

      if (hasInternet &&
          _errorMessage?.contains('internet') == true &&
          mounted) {
        debugPrint('🔍 [NETWORK] Connection restored, retrying...');
        setState(() {
          _isLoading = true;
          _errorMessage = null;
        });
        _initializeStream();
      }
    });
  }

  /// ✅ Fetch user's bookmarked article IDs, then fetch those articles
  /// ✅ Fetch user's bookmarked article IDs, then fetch those articles
  void _initializeStream() async {
    // ✅ Made async
    // ✅ Check internet connection FIRST
    final hasInternet = await _checkInternetConnection();
    if (!hasInternet) {
      setState(() {
        _errorMessage = 'No internet connection. Please check your network.';
        _isLoading = false;
      });
      return;
    }

    if (_userId == null) {
      setState(() {
        _errorMessage = 'Please sign in to view saved stories';
        _isLoading = false;
      });
      return;
    }

    debugPrint('🔍 [SAVED] Initializing stream for user: $_userId');

    _userSubscription = FirebaseFirestore.instance
        .collection('users')
        .doc(_userId)
        .snapshots()
        .listen(
          (userSnap) async {
            if (!mounted) return;

            try {
              if (!userSnap.exists) {
                debugPrint('⚠️ [SAVED] User document not found');
                setState(() {
                  _savedArticles = [];
                  _filteredArticles = [];
                  _isLoading = false;
                });
                return;
              }

              final userData = userSnap.data()!;

              // ✅ Get bookmarked article IDs from user document
              List<String> bookmarkedIds = List<String>.from(
                userData['bookmarkedArticleIds'] ?? [],
              );

              debugPrint('🔍 [SAVED] Bookmarked article IDs: $bookmarkedIds');

              if (bookmarkedIds.isEmpty) {
                setState(() {
                  _savedArticles = [];
                  _filteredArticles = [];
                  _isLoading = false;
                  _errorMessage = null;
                });
                return;
              }

              // ✅ Fetch the actual articles from articles collection
              await _fetchBookmarkedArticles(bookmarkedIds);
            } catch (e, stackTrace) {
              debugPrint('❌ [SAVED] Error loading user: $e\n$stackTrace');
              if (mounted) {
                setState(() {
                  _errorMessage = 'Error loading saved stories';
                  _isLoading = false;
                });
              }
            }
          },
          onError: (error) {
            debugPrint('❌ [SAVED] User stream error: $error');
            if (mounted) {
              setState(() {
                _errorMessage = _getReadableError(error);
                _isLoading = false;
              });
            }
          },
        );
  }

  /// ✅ Fetch articles by their IDs from articles collection
  /// ✅ Fetch articles without requiring composite index
  Future<void> _fetchBookmarkedArticles(List<String> articleIds) async {
    try {
      debugPrint('🔍 [SAVED] Fetching ${articleIds.length} articles...');

      if (articleIds.isEmpty) {
        setState(() {
          _savedArticles = [];
          _filteredArticles = [];
          _isLoading = false;
        });
        return;
      }

      final allArticles = <Article>[];

      // ✅ Fetch each article individually (no index needed)
      for (final articleId in articleIds) {
        try {
          final doc = await FirebaseFirestore.instance
              .collection('articles')
              .doc(articleId)
              .get();

          if (doc.exists) {
            final article = Article.fromMap(doc.data()!, documentId: doc.id);

            // ✅ Only add published articles
            if (article.isPublished) {
              allArticles.add(article);
            }
          }
        } catch (e) {
          debugPrint('❌ Error fetching article $articleId: $e');
        }
      }

      // ✅ Sort by uploadedTime (newest first)
      allArticles.sort((a, b) => b.uploadedTime.compareTo(a.uploadedTime));

      debugPrint('✅ [SAVED] Loaded ${allArticles.length} articles');

      if (mounted) {
        setState(() {
          _savedArticles = allArticles;
          _applyFilters();
          _isLoading = false;
          _errorMessage = null;
        });
      }
    } catch (e, stackTrace) {
      debugPrint('❌ [SAVED] Error fetching articles: $e\n$stackTrace');
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load articles';
          _isLoading = false;
        });
      }
    }
  }

  void _applyFilters() {
    List<Article> filtered = _savedArticles;

    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((article) {
        return article.title.toLowerCase().contains(query) ||
            article.content.toLowerCase().contains(query) ||
            article.authorName.toLowerCase().contains(query) ||
            article.category.toLowerCase().contains(query);
      }).toList();
    }

    setState(() {
      _filteredArticles = filtered;
    });
  }

  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
    });
    _applyFilters();
  }

  void _clearFilters() {
    setState(() {
      _searchQuery = '';
    });
    _applyFilters();
  }

  /// ✅ Check if device has internet connection
  Future<bool> _checkInternetConnection() async {
    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      final hasInternet = connectivityResult != ConnectivityResult.none;

      debugPrint('🔍 [NETWORK] Internet connection: $hasInternet');
      return hasInternet;
    } catch (e) {
      debugPrint('❌ [NETWORK] Error checking connection: $e');
      return false;
    }
  }

  /// ✅ Unsave article - Updates BOTH article and user document
  Future<void> _unsaveArticle(String articleId) async {
    if (_userId == null) return;

    try {
      debugPrint('🔍 [UNSAVE] Removing article: $articleId');

      // ✅ Step 1: Get current article to decrement favouriteCount
      final articleDoc = await FirebaseFirestore.instance
          .collection('articles')
          .doc(articleId)
          .get();

      if (articleDoc.exists) {
        final article = Article.fromMap(
          articleDoc.data()!,
          documentId: articleDoc.id,
        );

        // ✅ Decrement favouriteCount safely
        final newCount = (article.favouriteCount - 1)
            .clamp(0, double.infinity)
            .toInt();

        await FirebaseFirestore.instance
            .collection('articles')
            .doc(articleId)
            .update({'favouriteCount': newCount});

        debugPrint('✅ [UNSAVE] Article favouriteCount updated: $newCount');
      }

      // ✅ Step 2: Remove from user's bookmarkedArticleIds
      final userRef = FirebaseFirestore.instance
          .collection('users')
          .doc(_userId);

      await userRef.update({
        'bookmarkedArticleIds': FieldValue.arrayRemove([articleId]),
      });

      debugPrint('✅ [UNSAVE] Removed from user bookmarks');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Removed from saved'),
            duration: Duration(seconds: 2),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e, stackTrace) {
      debugPrint('❌ [UNSAVE] Error: $e\n$stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to remove article'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// ✅ Navigate to article detail page with animation
  void _navigateToDetail(Article article) {
    Navigator.push(
      context,
      PageAnimations.createSlideFadeRoute(
        // ✅ Static call - works!
        ArticleDetailPage(article: article),
      ),
    );
  }

  /// ✅ Show animated unsave confirmation
  Future<bool> _showUnsaveConfirmation() async {
    return await PageAnimations.showUnsaveConfirmation(
      // ✅ Static call
      context: context,
      title: 'Remove from saved?',
      content: 'This will unsave the article.',
    );
  }

  @override
  void dispose() {
    _userSubscription?.cancel();
    _connectivitySubscription?.cancel(); // ✅ Cancel connectivity listener
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final height = size.height;
    final width = size.width;

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.white,
        body: _buildContent(width, height, context),
      ),
    );
  }

  Widget _buildContent(double width, double height, BuildContext context) {
    // In build method:
    if (_isLoading && _savedArticles.isEmpty) {
      return PageAnimations.createLoadingState(
        // ✅ Static call with context
        context: context,
        message: 'Loading your collection...',
        topSpacing: 0.3,
      );
    }

    if (_errorMessage != null && _savedArticles.isEmpty) {
      return _buildErrorState(height);
    }

    if (_savedArticles.isEmpty) {
      return _buildEmptyState(height);
    }

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.only(left: 15, top: 15, right: 15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            SizedBox(height: height * 0.015),
            // ✅ Animated search bar - ✅ STATIC CALLS
            PageAnimations.animateContainer(
              duration: PageAnimations.microDuration,
              child: _buildSearchBar(width),
              boxShadow: _searchQuery.isNotEmpty
                  ? PageAnimations.cardShadow
                  : null,
              borderRadius: PageAnimations.cardBorderRadius,
            ),
            SizedBox(height: height * 0.02),
            _buildViewToggle(width),
            SizedBox(height: height * 0.02),
            _buildFilterIndicator(),
            SizedBox(height: height * 0.02),
            _isGridView
                ? _buildMoodboardView(width, height, context)
                : _buildListView(height, context),
          ],
        ),
      ),
    );
  }

  // ✅ REMOVED _buildLoadingState method - now uses PageAnimations.createLoadingState directly

  Widget _buildErrorState(double height) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(height: height * 0.2),
            const Icon(Icons.error_outline, size: 60, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              _errorMessage ?? 'Failed to load saved stories',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 8),
            const Text(
              'Check your internet connection and try again',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                // ✅ Re-initialize with fresh network check
                setState(() {
                  _isLoading = true;
                  _errorMessage = null;
                });
                _initializeStream();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(double height) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(height: height * 0.2),
            Icon(Icons.bookmark_border, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 16),
            const Text(
              'No saved stories yet',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Stories you save will appear here',
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              // ✅ UPDATED: Navigate to ExplorePage
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ExplorePage()),
                );
              },
              icon: const Icon(Icons.explore),
              label: const Text('Explore Stories'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color.fromARGB(255, 100, 125, 255),
                //  Colors.blue, // Optional: Make it stand out
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const MyText(
          text: "Saved Stories",
          fontsize: 30,
          fontWeight: FontWeight.bold,
        ),
        const SizedBox(height: 4),
        MyText(
          text: _savedArticles.isNotEmpty
              ? "${_savedArticles.length} stories in your collection"
              : "Your personal collection",
          fontsize: 16,
          fontWeight: FontWeight.w400,
          color: Colors.grey,
        ),
      ],
    );
  }

  Widget _buildSearchBar(double width) {
    return SizedBox(
      width: width * 0.9,
      child: SearchBar(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.focused)) {
            return Colors.grey[300];
          }
          return Colors.grey[100];
        }),
        leading: const Padding(
          padding: EdgeInsets.only(left: 16),
          child: Icon(Icons.search, size: 24),
        ),
        hintText: "Search saved stories...",
        hintStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 16)),
        textStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 16)),
        onChanged: _onSearchChanged,
        trailing: _searchQuery.isNotEmpty
            ? [
                IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: _clearFilters,
                ),
              ]
            : null,
      ),
    );
  }

  Widget _buildViewToggle(double width) {
    return Row(
      children: [
        const Text(
          "Your Collections",
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
        const Spacer(),
        IconButton(
          icon: Icon(
            _isGridView ? Icons.view_list : Icons.grid_view,
            color: Colors.grey[700],
          ),
          onPressed: () {
            setState(() {
              _isGridView = !_isGridView;
            });
          },
          tooltip: _isGridView ? 'List view' : 'Grid view',
        ),
      ],
    );
  }

  Widget _buildFilterIndicator() {
    if (_searchQuery.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              '${_filteredArticles.length} story${_filteredArticles.length != 1 ? 's' : ''} found',
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const Spacer(),
            if (_searchQuery.isNotEmpty)
              TextButton(
                onPressed: _clearFilters,
                child: const Text('Clear search'),
              ),
          ],
        ),
        if (_searchQuery.isNotEmpty)
          Text(
            'Search: "$_searchQuery"',
            style: const TextStyle(
              fontSize: 14,
              fontStyle: FontStyle.italic,
              color: Colors.blue,
            ),
          ),
      ],
    );
  }

  Widget _buildMoodboardView(
    double width,
    double height,
    BuildContext context,
  ) {
    final Map<String?, List<Article>> groupedArticles = {};
    for (var article in _filteredArticles) {
      final category = article.category;
      groupedArticles.putIfAbsent(category, () => []).add(article);
    }

    return Column(
      children: groupedArticles.entries.map((entry) {
        final category = entry.key;
        final articles = entry.value;

        return Padding(
          padding: const EdgeInsets.only(bottom: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ✅ Animated category header - ✅ STATIC CALL
              PageAnimations.animateOpacity(
                visible: true,
                duration: PageAnimations.microDuration,
                child: Row(
                  children: [
                    MyText(
                      text: category ?? 'Uncategorized',
                      fontsize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                    const Spacer(),
                    MyText(
                      text: "${articles.length} Saved",
                      fontsize: 14,
                      color: Colors.grey,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // ✅ Animated grid with staggered items - ✅ STATIC CALLS
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.8,
                ),
                itemCount: articles.length,
                itemBuilder: (context, index) {
                  final article = articles[index];

                  // ✅ Use animation utility for staggered entrance - ✅ STATIC CALL
                  return PageAnimations.animateGridItem(
                    // ✅ Named required parameters - matches updated signature
                    child: GestureDetector(
                      onTap: () => _navigateToDetail(article),
                      child: PageAnimations.createArticleHero(
                        articleId: article.id,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: PageAnimations.cardBorderRadius,
                            image:
                                article.coverImage != null &&
                                    article.coverImage!.isNotEmpty
                                ? DecorationImage(
                                    image: NetworkImage(article.coverImage!),
                                    fit: BoxFit.cover,
                                  )
                                : null,
                            color: Colors.grey[200],
                          ),
                          child:
                              article.coverImage == null ||
                                  article.coverImage!.isEmpty
                              ? const Center(
                                  child: Icon(
                                    Icons.article,
                                    color: Colors.grey,
                                  ),
                                )
                              : null,
                        ),
                      ),
                    ),
                    index: index, // ✅ Named parameter
                    baseDuration: PageAnimations.mediumDuration,
                    staggerDelay: const Duration(milliseconds: 100),
                  );
                },
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildListView(double height, BuildContext context) {
    if (_filteredArticles.isEmpty) {
      return _buildEmptyListState();
    }

    // ✅ Use AnimatedList for smooth item animations
    return AnimatedList(
      key: _listKey,
      initialItemCount: _filteredArticles.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (context, index, animation) {
        final article = _filteredArticles[index];

        // ✅ Wrap item with animation utility - ✅ STATIC CALL
        return PageAnimations.buildAnimatedListItem(
          // ✅ Static method
          animation: animation,
          index: index,
          staggerDelay: const Duration(milliseconds: 50),
          child: _buildListItem(article, height, context),
        );
      },
    );
  }

  /// ✅ Extracted list item widget (without animation wrapper)
  Widget _buildListItem(Article article, double height, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Dismissible(
        key: Key('saved_${article.id}'),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          decoration: BoxDecoration(
            color: Colors.red,
            borderRadius: PageAnimations.cardBorderRadius,
          ),
          child: const Icon(Icons.bookmark_remove, color: Colors.white),
        ),
        confirmDismiss: (direction) async => await _showUnsaveConfirmation(),
        onDismissed: (_) => _unsaveArticle(article.id),
        child: GestureDetector(
          onTap: () => _navigateToDetail(article),
          // ✅ Animated container - ✅ STATIC CALL
          child: PageAnimations.animateContainer(
            // ✅ Static method
            duration: PageAnimations.microDuration,
            borderRadius: PageAnimations.cardBorderRadius,
            boxShadow: PageAnimations.cardShadow,
            color: Colors.grey[50],
            border: Border.all(color: Colors.grey[200]!),
            child: SizedBox(
              height: 100,
              child: Row(
                children: [
                  // ✅ Hero animation for cover image - ✅ STATIC CALL
                  PageAnimations.createArticleHero(
                    // ✅ Static method
                    articleId: article.id,
                    child: ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        bottomLeft: Radius.circular(12),
                      ),
                      child: Container(
                        width: 80,
                        height: 100,
                        color: Colors.grey[200],
                        child:
                            article.coverImage != null &&
                                article.coverImage!.isNotEmpty
                            ? Image.network(
                                article.coverImage!,
                                fit: BoxFit.cover,
                                loadingBuilder:
                                    (context, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return const Center(
                                        child: CircularProgressIndicator(
                                          color: Color.fromARGB(
                                            255,
                                            100,
                                            125,
                                            255,
                                          ),
                                          strokeWidth: 2,
                                        ),
                                      );
                                    },
                                errorBuilder: (context, error, stackTrace) =>
                                    const Icon(Icons.image, color: Colors.grey),
                              )
                            : const Icon(
                                Icons.article_outlined,
                                color: Colors.grey,
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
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
                          color: Colors.grey,
                        ),
                      ],
                    ),
                  ),
                  // ✅ Bookmark button
                  IconButton(
                    icon: const Icon(Icons.bookmark, color: Colors.blue),
                    onPressed: () => _unsaveArticle(article.id),
                    tooltip: 'Remove from saved',
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyListState() {
    return const Padding(
      padding: EdgeInsets.all(20.0),
      child: Center(
        child: Text(
          'No saved stories found',
          style: TextStyle(color: Colors.grey),
        ),
      ),
    );
  }

  String _getReadableError(dynamic error) {
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'Cannot access saved stories. Sign in required.';
        case 'unavailable':
          return 'Network error. Check your connection.';
        default:
          return 'Failed to load saved stories.';
      }
    }
    return 'An error occurred.';
  }
}

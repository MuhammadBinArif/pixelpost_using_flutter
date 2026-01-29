import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pixelpost_using_flutter/models/article.dart';
import 'package:pixelpost_using_flutter/widgets/my_moodboard_image.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class SavedPage extends StatefulWidget {
  const SavedPage({super.key});

  @override
  State<SavedPage> createState() => _SavedPageState();
}

class _SavedPageState extends State<SavedPage> {
  StreamSubscription<QuerySnapshot>? _streamSubscription;

  List<Article> _savedArticles = [];
  List<Article> _filteredArticles = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _searchQuery = '';
  bool _isGridView = true;
  final String? _userId = FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _initializeStream();
  }

  void _initializeStream() {
    if (_userId == null) {
      setState(() {
        _errorMessage = 'Please sign in to view saved stories';
        _isLoading = false;
      });
      return;
    }

    // FIX: Use correct Firestore path based on your structure
    // Assuming you have a 'savedArticles' collection or subcollection
    final stream = FirebaseFirestore.instance
        .collection('articles') // Main articles collection
        .where(
          'savedBy',
          arrayContains: _userId,
        ) // If you store saved users in array
        .orderBy('uploadedTime', descending: true)
        .snapshots();

    // OR if you have a separate saved articles subcollection:
    // final stream = FirebaseFirestore.instance
    //     .collection('users')
    //     .doc(_userId)
    //     .collection('savedArticles')
    //     .orderBy('savedAt', descending: true)
    //     .snapshots()
    //     .asyncMap((snapshot) async {
    //       // Fetch actual articles from saved references
    //       final articles = await Future.wait(snapshot.docs.map((doc) async {
    //         final articleId = doc.id; // or doc.data()['articleId']
    //         final articleDoc = await FirebaseFirestore.instance
    //             .collection('articles')
    //             .doc(articleId)
    //             .get();
    //         return Article.fromFirestore(articleDoc);
    //       }));
    //       return articles;
    //     });

    _streamSubscription = stream.listen(
      (snapshot) {
        if (!mounted) return;
        setState(() {
          try {
            _savedArticles = snapshot.docs
                .map((doc) => Article.fromFirestore(doc))
                .toList();
            _applyFilters();
            _isLoading = false;
            _errorMessage = null;
          } catch (e) {
            _errorMessage = 'Error loading saved stories';
            _isLoading = false;
            debugPrint('Error parsing saved articles: $e');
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

  void _applyFilters() {
    List<Article> filtered = _savedArticles;

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((article) {
        return article.title.toLowerCase().contains(query) ||
            (article.content?.toLowerCase().contains(query) ?? false) ||
            article.authorName.toLowerCase().contains(query) ||
            (article.category?.toLowerCase().contains(query) ?? false);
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

  Future<void> _unsaveArticle(String articleId) async {
    try {
      // FIX: Update your Firestore structure accordingly
      await FirebaseFirestore.instance
          .collection('articles')
          .doc(articleId)
          .update({
            'savedBy': FieldValue.arrayRemove([_userId]),
          });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Removed from saved'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to remove article')),
        );
      }
    }
  }

  void _navigateToDetail(Article article) {
    // Replace with your actual navigation
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Opening: ${article.title}'),
        duration: const Duration(milliseconds: 500),
      ),
    );
  }

  @override
  void dispose() {
    _streamSubscription?.cancel();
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
    if (_isLoading && _savedArticles.isEmpty) {
      return _buildLoadingState(height);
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
            _buildSearchBar(width),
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

  Widget _buildLoadingState(double height) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(height: height * 0.3),
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          const Text('Loading your collection...'),
        ],
      ),
    );
  }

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
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _isLoading = true;
                  _errorMessage = null;
                });
                _initializeStream();
              },
              child: const Text('Try Again'),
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
              onPressed: () {
                // Navigate to ExplorePage
                // Navigator.of(context).pushNamed('/explore');
              },
              icon: const Icon(Icons.explore),
              label: const Text('Explore Stories'),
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
    // Group articles by category for moodboard display
    final Map<String?, List<Article>> groupedArticles = {};
    for (var article in _filteredArticles) {
      final category = article.category ?? 'Uncategorized';
      groupedArticles.putIfAbsent(category, () => []).add(article);
    }

    return Column(
      children: groupedArticles.entries.map((entry) {
        final category = entry.key!;
        final articles = entry.value;

        return Padding(
          padding: const EdgeInsets.only(bottom: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  MyText(
                    text: category,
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
              const SizedBox(height: 12),
              // Use your MyMoodboardImage widget
              GestureDetector(
                onTap: () {
                  // Navigate to first article or category view
                  if (articles.isNotEmpty) {
                    _navigateToDetail(articles.first);
                  }
                },
                child: MyMoodboardImage(
                  // Pass articles or other required properties
                ),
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

    return Column(
      children: _filteredArticles.map((article) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12.0),
          child: Dismissible(
            key: Key(article.id),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 20),
              color: Colors.red,
              child: const Icon(Icons.delete, color: Colors.white),
            ),
            onDismissed: (_) => _unsaveArticle(article.id),
            child: GestureDetector(
              onTap: () => _navigateToDetail(article),
              child: Container(
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[200]!),
                ),
                child: Row(
                  children: [
                    // Article image
                    ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        bottomLeft: Radius.circular(12),
                      ),
                      child: Container(
                        width: 80,
                        height: 100,
                        color: Colors.grey[200],
                        child: article.coverImage != null
                            ? Image.network(
                                article.coverImage!,
                                fit: BoxFit.cover,
                                loadingBuilder:
                                    (context, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return Center(
                                        child: CircularProgressIndicator(
                                          value:
                                              loadingProgress
                                                      .expectedTotalBytes !=
                                                  null
                                              ? loadingProgress
                                                        .cumulativeBytesLoaded /
                                                    loadingProgress
                                                        .expectedTotalBytes!
                                              : null,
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
                    const SizedBox(width: 12),
                    // Article details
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
                    // Save/Unsave button
                    IconButton(
                      icon: const Icon(Icons.bookmark, color: Colors.blue),
                      onPressed: () => _unsaveArticle(article.id),
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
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

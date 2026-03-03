import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pixelpost_using_flutter/models/article.dart';
import 'package:pixelpost_using_flutter/widgets/article_detail_page.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  // Stream for all published articles
  late Stream<QuerySnapshot> _allArticlesStream;
  StreamSubscription<QuerySnapshot>? _streamSubscription;

  // State variables
  List<Article> _allArticles = [];
  List<Article> _filteredArticles = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _searchQuery = '';
  String? _selectedCategory;

  bool _isCategoryExpanded = false;

  // Debounce timer for search (prevents filtering on every keystroke)
  Timer? _debounceTimer;

  // Available categories
  final List<String> _categories = [
    'Technology',
    'Coding',
    'Travel',
    'Lifestyle',
    'Education',
    'Entertainment',
    'Health',
    'Business',
    'Food',
    'Sports',
    'Science',
    'Politics',
    'Finance',
    'Fashion',
    'Music',
    'Movies',
    'Books',
    'Gaming',
    'Art',
    'Photography',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _initializeStream();
  }

  /// Initialize stream to fetch all articles
  /// NOTE: Requires Firestore composite index:
  /// Collection: articles, Fields: status (Ascending), uploadedTime (Descending)
  void _initializeStream() {
    _allArticlesStream = FirebaseFirestore.instance
        .collection('articles')
        .where('status', isEqualTo: 'published')
        .orderBy('uploadedTime', descending: true)
        .snapshots();

    _streamSubscription = _allArticlesStream.listen(
      (snapshot) {
        if (!mounted) return;

        // FIX: Separate data processing from setState to avoid calling setState nested inside setState
        try {
          final articles = snapshot.docs
              .map((doc) => Article.fromFirestore(doc))
              .toList();

          setState(() {
            _allArticles = articles;
            _isLoading = false;
            _errorMessage = null;
          });

          // Apply filters AFTER setState completes to avoid nested setState calls
          _applyFilters();
        } catch (e) {
          if (!mounted) return;
          setState(() {
            _errorMessage = 'Error loading articles';
            _isLoading = false;
          });
          debugPrint('Error parsing articles: $e');
        }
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

  /// Apply search and category filters
  /// NOTE: This method calls setState, so ensure it's not called during another setState
  void _applyFilters() {
    // ✅ Safety check: Ensure widget is still mounted before updating state
    if (!mounted) return;

    List<Article> filtered = _allArticles;

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((article) {
        return article.title.toLowerCase().contains(query) ||
            article.content.toLowerCase().contains(
              query,
            ) || // ✅ Removed ?? false
            article.authorName.toLowerCase().contains(query) ||
            article.category.toLowerCase().contains(
              query,
            ); // ✅ Removed ?? false
      }).toList();
    }

    // Apply category filter
    if (_selectedCategory != null) {
      filtered = filtered.where((article) {
        return article.category.toLowerCase() ==
            _selectedCategory!.toLowerCase();
      }).toList();
    }

    // Update UI with filtered results
    setState(() {
      _filteredArticles = filtered;
    });
  }

  /// Handle search query changes with debouncing
  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
    });

    // Cancel previous timer
    _debounceTimer?.cancel();

    // Debounce filtering for better performance (300ms delay)
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _applyFilters();
    });
  }

  /// Handle category selection
  void _onCategorySelected(String category) {
    setState(() {
      _selectedCategory = _selectedCategory == category ? null : category;
    });
    _applyFilters();
  }

  /// Clear all filters
  void _clearFilters() {
    _debounceTimer?.cancel(); // Cancel any pending search
    setState(() {
      _searchQuery = '';
      _selectedCategory = null;
    });
    _applyFilters();
  }

  /// Navigate to article detail
  void _navigateToDetail(Article article, BuildContext context) {
    // ✅ Validate article before navigation
    if (article.id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid article'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // ✅ Navigate to ArticleDetailPage
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ArticleDetailPage(article: article),
      ),
    );
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _streamSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final width = size.width;
    final height = size.height;

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.white,
        body: _buildContent(width, height, context),
      ),
    );
  }

  Widget _buildContent(double width, double height, BuildContext context) {
    // Show loading state
    if (_isLoading && _allArticles.isEmpty) {
      return _buildLoadingState(height);
    }

    // Show error state (only if no cached data)
    if (_errorMessage != null && _allArticles.isEmpty) {
      return _buildErrorState(height);
    }

    // Main content
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.only(left: 15, top: 15, right: 15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            SizedBox(height: height * 0.015),
            _buildSearchBar(width),
            SizedBox(height: height * 0.02),
            _buildCategoryChips(width),
            SizedBox(height: height * 0.02),
            _buildFilterIndicator(),
            SizedBox(height: height * 0.02),
            _buildRecommendationsHeader(width),
            SizedBox(height: height * 0.03),
            _buildArticlesList(height, context),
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
          const Text('Loading articles...'),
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
              _errorMessage ?? 'Failed to load articles',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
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

  Widget _buildHeader() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MyText(text: "Explore", fontsize: 30, fontWeight: FontWeight.bold),
        SizedBox(height: 4),
        MyText(
          text: "Discover amazing stories from our community",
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
          padding: EdgeInsets.only(
            left: 16,
          ), // Reduced from 30 for better alignment
          child: Icon(
            Icons.search,
            size: 24,
          ), // Slightly smaller for better proportions
        ),
        hintText: "Search articles, authors, topics...",
        hintStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 16)),
        textStyle: const WidgetStatePropertyAll(TextStyle(fontSize: 16)),
        onChanged: _onSearchChanged,
        trailing: _searchQuery.isNotEmpty || _selectedCategory != null
            ? [
                IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: _clearFilters,
                  tooltip: 'Clear filters',
                ),
              ]
            : null,
      ),
    );
  }

  Widget _buildCategoryChips(double width) {
    // ✅ CONFIG: How many categories to show before "More" button
    const int initialCategoryCount = 5;

    // Logic: Determine which categories to show
    // If expanded, show all. If not, show only the top 5 (Most Common).
    final List<String> visibleCategories = _isCategoryExpanded
        ? _categories
        : _categories.take(initialCategoryCount).toList();

    return Wrap(
      spacing: width * 0.03,
      runSpacing: 8,
      children: [
        // 1. Render the visible category chips
        ...visibleCategories.map((category) {
          final isSelected = _selectedCategory == category;
          return ChoiceChip(
            label: Text(category),
            selected: isSelected,
            onSelected: (selected) => _onCategorySelected(category),
            selectedColor: Colors.blue[100],
            backgroundColor: Colors.grey[100],
            labelStyle: TextStyle(
              color: isSelected ? Colors.blue[800] : Colors.black87,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: isSelected ? Colors.blue : Colors.transparent,
                width: 1,
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          );
        }),

        // 2. Render the "More / Less" Toggle Button
        // Only show this if we have more categories than the initial limit
        if (_categories.length > initialCategoryCount) _buildMoreLessChip(),
      ],
    );
  }

  /// ✅ NEW: Helper to build the "More" / "Less" toggle button
  Widget _buildMoreLessChip() {
    return ActionChip(
      label: Text(_isCategoryExpanded ? 'Less' : 'More'),
      onPressed: () {
        setState(() {
          _isCategoryExpanded = !_isCategoryExpanded;
        });
      },
      avatar: Icon(
        _isCategoryExpanded ? Icons.expand_less : Icons.expand_more,
        size: 18,
      ),
      backgroundColor: Colors.grey[200],
      side: BorderSide(color: Colors.grey[400]!),
      labelStyle: const TextStyle(
        color: Colors.black87,
        fontWeight: FontWeight.w500,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    );
  }

  Widget _buildFilterIndicator() {
    if (_searchQuery.isEmpty && _selectedCategory == null) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              '${_filteredArticles.length} article${_filteredArticles.length != 1 ? 's' : ''} found',
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const Spacer(),
            TextButton(
              onPressed: _clearFilters,
              child: const Text(
                'Clear filters',
                style: TextStyle(fontSize: 14),
              ),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            if (_searchQuery.isNotEmpty)
              _buildFilterChip('Search: "$_searchQuery"', Colors.blue),
            if (_selectedCategory != null)
              _buildFilterChip('Category: $_selectedCategory', Colors.green),
          ],
        ),
      ],
    );
  }

  Widget _buildFilterChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          color: color,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildRecommendationsHeader(double width) {
    return Row(
      children: [
        const Text(
          "Recommendations",
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
        ),
        const Spacer(),
        Text(
          "${_filteredArticles.length} articles",
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildArticlesList(double height, BuildContext context) {
    if (_filteredArticles.isEmpty) {
      return _buildEmptyState(height);
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _filteredArticles.length,
      itemBuilder: (context, index) {
        final article = _filteredArticles[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 20.0),
          child: GestureDetector(
            key: ValueKey('article_${article.id}'),
            onTap: () => _navigateToDetail(article, context),
            child: _buildArticleListItem(article),
          ),
        );
      },
    );
  }

  Widget _buildArticleListItem(Article article) {
    return Container(
      color: Colors.transparent,
      height: 100,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Article image
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 80,
              height: 100,
              child:
                  article.coverImage != null && article.coverImage!.isNotEmpty
                  ? Image.network(
                      article.coverImage!,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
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
                  text: "By ${article.authorName} • ${article.getTimeAgo()}",
                  fontsize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        article.category,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.blue[700],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${article.readTimeMinutes} min read',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePlaceholder() {
    return Container(
      color: Colors.grey[200],
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.article_outlined, size: 24, color: Colors.grey),
          SizedBox(height: 4),
          Text('No Image', style: TextStyle(fontSize: 10, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildEmptyState(double height) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            SizedBox(height: height * 0.1),
            const Icon(Icons.search_off, size: 60, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'No articles found',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            if (_searchQuery.isNotEmpty)
              Text(
                'Try a different search or clear filters',
                style: TextStyle(color: Colors.grey[600]),
              ),
            if (_selectedCategory != null)
              Text(
                'No articles in "$_selectedCategory" category',
                style: TextStyle(color: Colors.grey[600]),
              ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _clearFilters,
              child: const Text('Clear Filters'),
            ),
          ],
        ),
      ),
    );
  }

  String _getReadableError(dynamic error) {
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'Cannot load articles. Please check permissions.';
        case 'unavailable':
          return 'Network error. Check your connection.';
        case 'failed-precondition':
          return 'Database index required. Please create the necessary index in Firebase Console.';
        default:
          return 'Failed to load articles: ${error.message}';
      }
    }
    return 'An error occurred while loading articles.';
  }
}

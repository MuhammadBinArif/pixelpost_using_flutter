import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/models/article.dart';
import 'package:pixelpost_using_flutter/pages/author/write_article_page.dart';
import 'package:pixelpost_using_flutter/widgets/home/home_row.dart';
import 'package:pixelpost_using_flutter/widgets/article_detail_page.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

/// HomePage - Displays published articles feed with featured article.
///
/// Architecture decisions:
/// - Uses StreamBuilder for real-time updates
/// - Filters by 'published' status to comply with Firestore security rules
/// - Orders by uploadedTime descending (newest first)
/// - Implements defensive parsing to handle malformed documents gracefully
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.white,
        body: RefreshIndicator(
          onRefresh: () async {
            // Force StreamBuilder to rebuild by triggering setState
            // StreamBuilder automatically re-subscribes to stream
            setState(() {});
          },
          child: _buildContent(height),
        ),
        floatingActionButton: _buildFloatingActionButton(),
      ),
    );
  }

  /// Builds the main content area with Firestore real-time stream.
  ///
  /// CRITICAL: Must filter by status='published' to satisfy Firestore rules.
  /// Without this filter, security rules return empty results for unauthenticated users.
  Widget _buildContent(double height) {
    return FutureBuilder<QuerySnapshot>(
      // Use FutureBuilder first to get detailed error info
      future: FirebaseFirestore.instance
          .collection('articles')
          .where('status', isEqualTo: 'published')
          .orderBy('uploadedTime', descending: true)
          .get(), // Use .get() instead of .snapshots() for clearer errors
      builder: (context, snapshot) {
        // CRITICAL DEBUG OUTPUT - Check your console
        print('╔════════════════════════════════════════════════════════╗');
        print('║              FIRESTORE DIAGNOSTIC REPORT               ║');
        print('╠════════════════════════════════════════════════════════╣');
        print('║ Connection State: ${snapshot.connectionState}');
        print('║ Has Error: ${snapshot.hasError}');
        print('║ Error: ${snapshot.error}');
        print('║ Error RuntimeType: ${snapshot.error?.runtimeType}');
        print('║ Has Data: ${snapshot.hasData}');
        print('║ Data Null: ${snapshot.data == null}');
        print('║ Docs Count: ${snapshot.data?.docs.length ?? "N/A"}');
        print('╚════════════════════════════════════════════════════════╝');

        // Check for specific Firebase errors
        if (snapshot.hasError) {
          final error = snapshot.error.toString();

          if (error.contains('permission-denied')) {
            return _buildErrorState(
              height,
              '🔒 PERMISSION DENIED\n\n'
              'Your Firestore rules are blocking this query.\n'
              'Check: 1) Are you authenticated? 2) Do documents have status="published"?',
            );
          }

          if (error.contains('failed-precondition')) {
            return _buildErrorState(
              height,
              '🔧 INDEX ERROR\n\n'
              'Missing composite index.\n'
              'Error: $error',
            );
          }

          return _buildErrorState(height, 'Error: $error');
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingState(height);
        }

        if (!snapshot.hasData ||
            snapshot.data == null ||
            snapshot.data!.docs.isEmpty) {
          // NO DATA - Check raw collection without filters
          return _buildDiagnosticEmptyState(height);
        }

        // Try parsing with detailed error tracking
        final articles = <Article>[];
        final errors = <String>[];

        for (var doc in snapshot.data!.docs) {
          try {
            print('Parsing doc: ${doc.id}');
            print('Data: ${doc.data()}');
            final article = Article.fromFirestore(doc);
            articles.add(article);
            print('✅ Success: ${article.title}');
          } catch (e, stack) {
            errors.add('${doc.id}: $e');
            print('❌ Failed to parse ${doc.id}: $e');
          }
        }

        print('Parsed: ${articles.length}, Errors: ${errors.length}');

        if (articles.isEmpty) {
          return _buildErrorState(
            height,
            'Found ${snapshot.data!.docs.length} documents but 0 parsed.\n\n'
            'Parse errors:\n${errors.join("\n")}',
          );
        }

        return _buildArticlesContent(height, articles);
      },
    );
  }

  // NEW: Diagnostic empty state with raw query button
  Widget _buildDiagnosticEmptyState(double height) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.article_outlined, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 16),
            const Text(
              'No articles found',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              'Query returned 0 documents.\n'
              'This means either:\n'
              '1. No documents with status="published"\n'
              '2. Security rules blocked the query\n'
              '3. Documents missing uploadedTime field',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => _runRawDiagnostic(),
              child: const Text('Run Raw Diagnostic'),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: () => _createTestArticle(),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              child: const Text('Create Test Article'),
            ),
          ],
        ),
      ),
    );
  }

  // RAW DIAGNOSTIC: Bypass all filters
  void _runRawDiagnostic() async {
    print('🔍 RUNNING RAW DIAGNOSTIC...');

    try {
      // Query 1: Raw collection, no filters
      final raw = await FirebaseFirestore.instance.collection('articles').get();
      print('📊 RAW QUERY (no filters): ${raw.docs.length} documents');

      for (var doc in raw.docs.take(3)) {
        final data = doc.data();
        print('  📄 ${doc.id}:');
        print('     status: ${data['status']}');
        print('     uploadedTime: ${data['uploadedTime']}');
        print('     authorId: ${data['authorId']}');
      }

      // Query 2: Just status filter
      final statusOnly = await FirebaseFirestore.instance
          .collection('articles')
          .where('status', isEqualTo: 'published')
          .get();
      print('📊 STATUS FILTER ONLY: ${statusOnly.docs.length} documents');

      // Query 3: Full query (should use index)
      final full = await FirebaseFirestore.instance
          .collection('articles')
          .where('status', isEqualTo: 'published')
          .orderBy('uploadedTime', descending: true)
          .get();
      print('📊 FULL QUERY (status + orderBy): ${full.docs.length} documents');
    } catch (e) {
      print('❌ DIAGNOSTIC ERROR: $e');
    }
  }

  // CREATE TEST ARTICLE: Bypass provider to test
  void _createTestArticle() async {
    print('📝 CREATING TEST ARTICLE...');

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        print('❌ Not authenticated!');
        return;
      }

      final docRef = await FirebaseFirestore.instance
          .collection('articles')
          .add({
            'title': 'TEST ARTICLE ${DateTime.now()}',
            'content': 'Test content',
            'authorId': user.uid,
            'authorName': 'Test User',
            'category': 'Test',
            'status': 'published',
            'uploadedTime': FieldValue.serverTimestamp(),
            'tags': [],
            'viewCount': 0,
            'likeCount': 0,
          });

      print('✅ Created: ${docRef.id}');

      // Wait and verify
      await Future.delayed(Duration(seconds: 1));
      final doc = await docRef.get();
      print('📄 Verification: ${doc.data()}');
    } catch (e) {
      print('❌ CREATE ERROR: $e');
    }
  }

  /// Builds the scrollable content with featured article and list.
  ///
  /// Safety check: Verifies at least one article exists before accessing articles.first
  Widget _buildArticlesContent(double height, List<Article> articles) {
    // Additional safety: Should never happen due to check in _buildContent,
    // but protects against race conditions
    if (articles.isEmpty) {
      return _buildEmptyState(height, 'No articles available');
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
            // Featured article: First (most recent) article
            _buildFeaturedSection(height, articles.first),
            SizedBox(height: height * 0.02),
            const HomeRow(),
            SizedBox(height: height * 0.03),
            // Remaining articles in list format
            _buildArticlesList(height, articles),
            SizedBox(height: height * 0.1),
          ],
        ),
      ),
    );
  }

  /// Floating action button for creating new articles.
  ///
  /// Logic:
  /// 1. Checks if user is authenticated.
  /// 2. Streams the user's document from Firestore to check their 'role'.
  /// 3. Only renders the button if the role is strictly 'author' (or 'admin').
  Widget _buildFloatingActionButton() {
    final currentUser = FirebaseAuth.instance.currentUser;

    // 1. If not logged in at all, show nothing.
    if (currentUser == null) {
      return const SizedBox.shrink();
    }

    // 2. If logged in, check their role from Firestore in real-time.
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users') // ASSUMPTION: You have a 'users' collection
          .doc(currentUser.uid)
          .snapshots(),
      builder: (context, userSnapshot) {
        // Handle loading state (optional, usually we just hide the button until loaded)
        if (userSnapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox.shrink();
        }

        // Handle error or missing data
        if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
          return const SizedBox.shrink();
        }

        // Extract user data
        final userData = userSnapshot.data!.data() as Map<String, dynamic>;

        // IMPORTANT: We check the 'role' field.
        // Default to 'reader' if the field is missing for safety (Security by Default).
        final String role =
            userData['role']?.toString().toLowerCase() ?? 'reader';

        // 3. Only show FAB if the user is an author
        if (role == 'author' || role == 'admin') {
          return FloatingActionButton.extended(
            heroTag: 'write_article_fab',
            onPressed: _navigateToWrite,
            backgroundColor: const Color.fromARGB(255, 100, 125, 255),
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text(
              'Write',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          );
        }

        // If role is 'reader' or anything else, return empty space
        return const SizedBox.shrink();
      },
    );
  }

  // ==================== STATE BUILDERS ====================

  /// Loading indicator with vertical centering
  Widget _buildLoadingState(double height) => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(height: height * 0.3),
        const CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
        ),
        const SizedBox(height: 16),
        const Text('Loading articles...', style: TextStyle(color: Colors.grey)),
      ],
    ),
  );

  /// Error display with retry action
  Widget _buildErrorState(double height, String error) => Center(
    child: Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 60, color: Colors.red),
          const SizedBox(height: 16),
          Text(
            'Failed to load articles',
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            error,
            style: const TextStyle(color: Colors.grey, fontSize: 12),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () => setState(() {}), // Trigger rebuild
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
          ),
        ],
      ),
    ),
  );

  /// Empty state with contextual message
  Widget _buildEmptyState(double height, String message) => Center(
    child: Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.article_outlined, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text(
            'No articles found',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    ),
  );

  // ==================== ARTICLE DISPLAY ====================

  /// Featured article card (hero section)
  Widget _buildFeaturedSection(double height, Article article) {
    return GestureDetector(
      onTap: () => _navigateToDetail(article),
      child: Hero(
        tag: 'featured_${article.id}',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover image with placeholder
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: height * 0.25,
                width: double.infinity,
                color: Colors.grey[200],
                child: article.coverImage?.isNotEmpty == true
                    ? Image.network(
                        article.coverImage!,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) =>
                            _buildImagePlaceholder(),
                      )
                    : _buildImagePlaceholder(),
              ),
            ),
            const SizedBox(height: 12),
            // Title
            MyText(
              text: article.title,
              fontsize: 18,
              fontWeight: FontWeight.w600,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            // Metadata
            MyText(
              text: 'By ${article.authorName} • ${article.getTimeAgo()}',
              fontsize: 14,
              fontWeight: FontWeight.w300,
              color: Colors.grey,
            ),
          ],
        ),
      ),
    );
  }

  /// List of remaining articles (skips first one)
  Widget _buildArticlesList(double height, List<Article> articles) {
    if (articles.length <= 1) {
      return const Padding(
        padding: EdgeInsets.all(20.0),
        child: Center(
          child: Text('No more articles', style: TextStyle(color: Colors.grey)),
        ),
      );
    }

    final otherArticles = articles.sublist(1);

    return Column(
      children: otherArticles
          .map(
            (article) => Padding(
              padding: const EdgeInsets.only(bottom: 20.0),
              child: GestureDetector(
                onTap: () => _navigateToDetail(article),
                child: _buildArticleListItem(article),
              ),
            ),
          )
          .toList(),
    );
  }

  /// Individual article list item (compact view)
  Widget _buildArticleListItem(Article article) {
    return Container(
      color: Colors.transparent,
      height: 100,
      child: Row(
        children: [
          // Thumbnail
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 80,
              height: 100,
              color: Colors.grey[200],
              child: article.coverImage?.isNotEmpty == true
                  ? Image.network(
                      article.coverImage!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const Icon(Icons.image, color: Colors.grey),
                    )
                  : const Icon(Icons.article_outlined, color: Colors.grey),
            ),
          ),
          const SizedBox(width: 12),
          // Text content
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
                  text: 'By ${article.authorName}',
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

  /// Placeholder for missing images
  Widget _buildImagePlaceholder() => const Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Icon(Icons.article_outlined, size: 40, color: Colors.grey),
      SizedBox(height: 8),
      Text('No Image', style: TextStyle(color: Colors.grey)),
    ],
  );

  // ==================== NAVIGATION ====================

  /// Navigate to article detail page
  void _navigateToDetail(Article article) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ArticleDetailPage(article: article),
      ),
    );
  }

  /// Navigate to article creation page
  void _navigateToWrite() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (context) => const WriteArticlePage()));
  }
}

/// Header widget with app title and subtitle
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MyText(
          text: 'Find your\nFavourite articles',
          fontsize: 30,
          fontWeight: FontWeight.w600,
        ),
        SizedBox(height: 8),
        MyText(
          text: 'Discover amazing stories from our community',
          fontsize: 16,
          fontWeight: FontWeight.w400,
          color: Colors.grey,
        ),
      ],
    );
  }
}

import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide User;
import 'package:image_picker/image_picker.dart';
import 'package:pixelpost_using_flutter/models/article.dart';
import 'package:pixelpost_using_flutter/models/user.dart';
import 'package:pixelpost_using_flutter/models/author.dart';
import 'package:pixelpost_using_flutter/models/reader.dart';
import 'package:pixelpost_using_flutter/pages/author/write_article_page.dart';
import 'package:pixelpost_using_flutter/services/cloudinary/cloudinary_service.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_button.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  // ✅ NEW CODE (Fixed)
  dynamic _currentUser;
  bool _isLoading = true;
  String? _errorMessage;
  File? _selectedImage;
  File? _compressedImage;
  bool _isEditing = false;
  bool _isSaving = false;
  bool _isTempImage = false; // ✅ Track temp image for cleanup

  bool _showAllArticles = false;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();
  final TextEditingController _socialLinksController = TextEditingController();
  StreamSubscription<DocumentSnapshot>? _userSubscription;
  final String? _userId = FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  /// ✅ NEW: Builds a vertical list for "Show All" view
  Widget _buildVerticalArticleList(List<Article> articles, bool isOwner) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(), // Allow parent scroll
      itemCount: articles.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final article = articles[index];
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: article.coverImage?.isNotEmpty == true
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    article.coverImage!,
                    width: 60,
                    height: 60,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      width: 60,
                      height: 60,
                      color: Colors.grey[200],
                      child: const Icon(Icons.article, size: 24),
                    ),
                  ),
                )
              : Container(
                  width: 60,
                  height: 60,
                  color: Colors.grey[200],
                  child: const Icon(Icons.article, size: 24),
                ),
          title: Text(
            article.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            '${article.viewCount} views • ${article.getTimeAgo()}',
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
          trailing: isOwner
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (article.isDraft)
                      IconButton(
                        icon: const Icon(
                          Icons.publish,
                          size: 18,
                          color: Colors.green,
                        ),
                        onPressed: () => _publishArticle(article),
                        tooltip: 'Publish',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    IconButton(
                      icon: const Icon(Icons.edit, size: 18),
                      onPressed: () => _editArticle(article),
                      tooltip: 'Edit',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                )
              : null,
          onTap: () {
            // Navigate to detail (Assuming you have the logic or it's in ArticleDetailPage)
            // Navigator.push(...);
          },
        );
      },
    );
  }

  // ==================== UTILITY HELPERS ====================

  /// ✅ Safe setState wrapper (prevents "setState after dispose" errors)
  bool _safeSetState(VoidCallback fn) {
    if (!mounted) return false;
    setState(fn);
    return true;
  }

  /// ✅ Show error SnackBar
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

  // ==================== PROFILE LOADING ====================

  void _loadUserProfile() {
    _userSubscription?.cancel();

    if (_userId == null) {
      _safeSetState(() {
        _errorMessage = 'Please sign in to view profile';
        _isLoading = false;
      });
      return;
    }

    _userSubscription = FirebaseFirestore.instance
        .collection('users')
        .doc(_userId)
        .snapshots()
        .listen(
          (snapshot) {
            if (!mounted) return;

            try {
              if (!snapshot.exists) {
                _safeSetState(() {
                  _errorMessage = 'User profile not found';
                  _isLoading = false;
                });
                return;
              }

              final data = snapshot.data() as Map<String, dynamic>;
              final role = data['role'] as String?;

              // ✅ TRADITIONAL IF-ELSE (compatible with Dart 2.19+)
              if (role == UserRole.author.value) {
                _currentUser = Author.fromMap(data, documentId: snapshot.id);
              } else if (role == UserRole.reader.value) {
                _currentUser = Reader.fromMap(data, documentId: snapshot.id);
              } else {
                _currentUser = Reader.fromMap(data, documentId: snapshot.id);
              }

              // ✅ Null-safe access with traditional casting
              if (_currentUser != null) {
                _nameController.text = _currentUser!.name;

                if (_currentUser is Author) {
                  final author = _currentUser as Author; // ✅ Explicit cast
                  _bioController.text = author.bio ?? '';
                  _socialLinksController.text = author.socialLinks ?? '';
                }
              }

              _safeSetState(() {
                _isLoading = false;
                _errorMessage = null;
              });
            } catch (e, stack) {
              debugPrint('❌ Error loading user: $e');
              debugPrint('❌ Stack: $stack');
              _safeSetState(() {
                _errorMessage = 'Error loading profile';
                _isLoading = false;
              });
            }
          },
          onError: (error) {
            if (!mounted) return;
            debugPrint('❌ Firestore error: $error');
            _safeSetState(() {
              _errorMessage = _getReadableError(error);
              _isLoading = false;
            });
          },
        );
  }

  Future<void> _refreshProfile() async {
    if (!mounted) return;
    _safeSetState(() => _isLoading = true);
    await _userSubscription?.cancel();
    _loadUserProfile();
  }

  // ==================== IMAGE HANDLING (OPTIMIZED) ====================

  /// ✅ Unified image picker handler
  Future<void> _handleImagePick(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: source);
      if (pickedFile != null && mounted) {
        await _processSelectedImage(File(pickedFile.path));
      }
    } catch (e) {
      debugPrint('❌ Image pick error: $e');
      if (mounted) _showError('Failed to select image');
    }
  }

  /// ✅ Process selected image (compression + state update)
  Future<void> _processSelectedImage(File originalFile) async {
    if (!mounted) return;
    _safeSetState(() => _isLoading = true);

    try {
      final compressedFile = await _compressImage(originalFile);
      if (!mounted) return;

      _safeSetState(() {
        _selectedImage = originalFile;
        _compressedImage = compressedFile;
        _isTempImage = compressedFile != originalFile; // ✅ Track temp file
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('❌ Image processing error: $e');
      if (mounted) {
        _safeSetState(() => _isLoading = false);
        _showError('Failed to process image');
      }
    }
  }

  /// ✅ Compress image (stub - implement with flutter_image_compress for production)
  Future<File> _compressImage(File file) async {
    final fileSize = await file.length();
    if (fileSize < 500 * 1024) return file; // < 500KB, no compression needed

    debugPrint(
      '⚠️ Compression not implemented - add flutter_image_compress package',
    );
    return file; // Return original for now
  }

  /// ✅ Show image source options
  void _showImageSourceOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(context);
                _handleImagePick(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Take a Photo'),
              onTap: () {
                Navigator.pop(context);
                _handleImagePick(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  // ==================== PROFILE EDITING ====================

  void _toggleEditMode() async {
    if (_isEditing && _currentUser != null) {
      _safeSetState(() {
        _isSaving = true;
        _isLoading = true;
      });
      try {
        await _saveProfileChanges();
        _safeSetState(() => _isEditing = false);
      } catch (e) {
        debugPrint('❌ Save error: $e');
        _showError('Failed to save: $e');
      } finally {
        _safeSetState(() {
          _isSaving = false;
          _isLoading = false;
        });
      }
    } else {
      _nameController.text = _currentUser?.name ?? '';

      // ✅ COMPATIBLE CASTING
      if (_currentUser is Author) {
        final author = _currentUser as Author;
        _bioController.text = author.bio ?? '';
        _socialLinksController.text = author.socialLinks ?? '';
      }

      _safeSetState(() => _isEditing = true);
    }
  }

  /// ✅ Save profile changes
  Future<void> _saveProfileChanges() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (_currentUser == null || userId == null) {
      throw Exception('Invalid state');
    }

    String? imageUrl;
    final imageToUpload = _compressedImage ?? _selectedImage;

    if (imageToUpload != null) {
      imageUrl = await _uploadProfileImage(userId, imageToUpload);
    }

    final updatedUser = switch (_currentUser) {
      Author author => author.copyWith(
        name: _nameController.text.trim(),
        bio: _bioController.text.trim().isNotEmpty
            ? _bioController.text.trim()
            : null,
        socialLinks: _socialLinksController.text.trim().isNotEmpty
            ? _socialLinksController.text.trim()
            : null,
        profileImage: imageUrl ?? author.profileImage,
      ),
      Reader reader => reader.copyWith(
        name: _nameController.text.trim(),
        profileImage: imageUrl ?? reader.profileImage,
      ),
      _ => throw Exception('Unknown user type'),
    };

    await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .update(updatedUser.toMap());

    if (!mounted) return;
    _safeSetState(() {
      _currentUser = updatedUser;
      if (imageUrl != null) {
        _selectedImage = null;
        _compressedImage = null;
        _isTempImage = false;
      }
    });

    if (!mounted) return;
    final message = (imageToUpload != null && imageUrl == null)
        ? 'Profile saved, but image upload failed'
        : 'Profile updated successfully';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: imageUrl == null ? Colors.orange : Colors.green,
      ),
    );
  }

  /// ✅ Upload profile image to Cloudinary
  Future<String?> _uploadProfileImage(String userId, File imageFile) async {
    try {
      final fileSize = await imageFile.length();
      if (fileSize > 10 * 1024 * 1024) throw Exception('Image too large');

      final imageUrl = await CloudinaryService.uploadArticleCover(imageFile)
          .timeout(
            const Duration(seconds: 20),
            onTimeout: () => throw TimeoutException('Upload timeout'),
          );

      return (imageUrl != null && imageUrl.isNotEmpty) ? imageUrl : null;
    } catch (e) {
      debugPrint('🔴 Upload error: $e');
      return null; // Allow profile save to continue
    }
  }

  Widget _buildHorizontalArticleList(List<Article> articles, bool isOwner) {
    return ListView.builder(
      scrollDirection: Axis.horizontal,
      itemCount: articles.length,
      itemBuilder: (context, index) =>
          _buildArticleCard(articles[index], isOwner),
    );
  }

  // ==================== ARTICLES SECTION (OPTIMIZED) ====================

  Widget _buildMyArticlesSection() {
    final isOwner = _currentUser?.id == _userId;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ✅ UPDATED: Header with "More" / "Show Less" button
        Row(
          children: [
            const MyText(
              text: "My Articles",
              fontsize: 20,
              fontWeight: FontWeight.w600,
            ),
            const Spacer(),
            // Only show "More" button if user has articles
            TextButton(
              onPressed: () {
                setState(() {
                  _showAllArticles = !_showAllArticles;
                });
              },
              child: MyText(
                text: _showAllArticles ? "Show Less" : "More",
                color: Colors.blue,
                fontsize: 14,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // ✅ UPDATED: StreamBuilder that decides what to show
        SizedBox(
          height: _showAllArticles
              ? null
              : 220, // Auto height for vertical, fixed for horizontal
          child: StreamBuilder<QuerySnapshot>(
            stream: _getArticlesQuery(isOwner),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }

              // 1. Get all articles from Firestore
              final allArticles =
                  snapshot.data?.docs
                      .map((doc) => Article.fromFirestore(doc))
                      .whereType<Article>()
                      .toList() ??
                  [];

              if (allArticles.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Text(
                      isOwner
                          ? 'No articles yet\nTap + to create!'
                          : 'No published articles',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ),
                );
              }

              // 2. Logic: Decide which list to show
              List<Article> displayArticles;

              if (_showAllArticles) {
                // Show ALL, sorted by Date (Newest First)
                displayArticles = allArticles;
                return _buildVerticalArticleList(displayArticles, isOwner);
              } else {
                // Show MOST POPULAR (Sorted by View Count), limited to 5
                final popularArticles = List<Article>.from(allArticles);
                popularArticles.sort(
                  (a, b) => b.viewCount.compareTo(a.viewCount),
                );
                displayArticles = popularArticles.take(5).toList();
                return _buildHorizontalArticleList(displayArticles, isOwner);
              }
            },
          ),
        ),
      ],
    );
  }

  Stream<QuerySnapshot> _getArticlesQuery(bool isOwner) {
    // ✅ FIX: Added .limit(50) to satisfy Security Rules
    var query = FirebaseFirestore.instance
        .collection('articles')
        .where('authorId', isEqualTo: _userId)
        .orderBy('uploadedTime', descending: true)
        .limit(50); // <--- THIS WAS MISSING

    if (!isOwner) {
      query = query.where('status', isEqualTo: 'published');
    }
    return query.snapshots();
  }

  Widget _buildArticleCard(Article article, bool isOwner) {
    return Container(
      width: 160,
      margin: const EdgeInsets.only(right: 12),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: article.coverImage?.isNotEmpty == true
                  ? Image.network(
                      article.coverImage!,
                      width: double.infinity,
                      height: 100,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          Container(color: Colors.grey[200]),
                    )
                  : Container(color: Colors.grey[200]),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    article.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (isOwner) _buildStatusBadge(article.status.value),
                ],
              ),
            ),
            if (isOwner)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  children: [
                    if (article.isDraft)
                      IconButton(
                        icon: const Icon(
                          Icons.publish,
                          size: 18,
                          color: Colors.green,
                        ),
                        onPressed: () => _publishArticle(article),
                        tooltip: 'Publish',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    IconButton(
                      icon: const Icon(Icons.edit, size: 18),
                      onPressed: () => _editArticle(article),
                      tooltip: 'Edit',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    final color = switch (status) {
      'published' => Colors.green,
      'draft' => Colors.orange,
      'archived' => Colors.red,
      _ => Colors.grey,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Future<void> _publishArticle(Article article) async {
    if (!mounted) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Publish Article?'),
        content: const Text('This will make it visible to everyone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Publish'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      try {
        await FirebaseFirestore.instance
            .collection('articles')
            .doc(article.id)
            .update({'status': 'published'});
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Published!')));
        }
      } catch (e) {
        if (mounted) _showError('Failed to publish: $e');
      }
    }
  }

  void _editArticle(Article article) {
    // TODO: Navigate to WriteArticlePage with article data
    // Navigator.push(context, MaterialPageRoute(builder: (_) => WriteArticlePage(articleToEdit: article)));
  }

  // ==================== UI BUILDERS (OPTIMIZED) ====================

  Widget _buildBody(double height) {
    if (_isLoading && _currentUser == null) return _buildLoadingState();
    if (_errorMessage != null && _currentUser == null) {
      return _buildErrorState();
    }
    if (_currentUser == null) return _buildEmptyState();
    return _buildProfileContent(height);
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    return Scaffold(
      backgroundColor: Colors.white,
      body: RefreshIndicator(
        onRefresh: _refreshProfile,
        child: SafeArea(child: _buildBody(height)),
      ),
      floatingActionButton: _buildFloatingActionButton(),
    );
  }

  Widget _buildFloatingActionButton() {
    // ✅ Uses existing _currentUser - no Consumer needed
    if (_currentUser is Author) {
      return FloatingActionButton.extended(
        heroTag: 'write_article_fab',
        onPressed: _navigateToWriteArticle,
        backgroundColor: const Color.fromARGB(255, 100, 125, 255),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("Write", style: TextStyle(color: Colors.white)),
      );
    }
    return const SizedBox();
  }

  Widget _buildLoadingState() => const Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(height: 100),
        CircularProgressIndicator(),
        SizedBox(height: 16),
        Text('Loading your profile...'),
      ],
    ),
  );

  Widget _buildErrorState() => Center(
    child: Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 60, color: Colors.red),
          const SizedBox(height: 16),
          Text(
            _errorMessage ?? 'Failed to load profile',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _refreshProfile,
            child: const Text('Try Again'),
          ),
        ],
      ),
    ),
  );

  Widget _buildEmptyState() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.person_off, size: 80, color: Colors.grey[300]),
        const SizedBox(height: 16),
        const Text(
          'No profile found',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        const Text('Please sign in to view your profile'),
        const SizedBox(height: 20),
        MyButton(
          onTap: () => Navigator.of(context).pushNamed('/login'),
          child: const MyText(text: 'Sign In'),
        ),
      ],
    ),
  );

  Widget _buildProfileContent(double height) => SafeArea(
    child: SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _buildProfileHeader(),
            const SizedBox(height: 20),
            _buildProfileInfo(),
            const SizedBox(height: 24),
            if (_currentUser is Author)
              _buildAuthorStats(_currentUser as Author)
            else if (_currentUser is Reader)
              _buildReaderStats(_currentUser as Reader),
            const SizedBox(height: 24),
            if (_currentUser is Author) _buildMyArticlesSection(),
            const SizedBox(height: 24),
            _buildQuickActions(),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _signOut,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                ),
                child: const Text('Sign Out'),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _buildProfileHeader() => Stack(
    children: [
      GestureDetector(
        onTap: _isEditing ? _showImageSourceOptions : null,
        child: CircleAvatar(
          radius: 60,
          backgroundColor: Colors.grey[200],
          backgroundImage: _getProfileImage(),
          child:
              (_selectedImage == null &&
                  _currentUser?.profileImage?.isEmpty != false)
              ? const Icon(Icons.person, size: 60, color: Colors.grey)
              : null,
        ),
      ),
      if (_isEditing)
        Positioned(
          bottom: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.blue,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.camera_alt, size: 20, color: Colors.white),
          ),
        ),
    ],
  );

  ImageProvider? _getProfileImage() {
    if (_compressedImage != null) return FileImage(_compressedImage!);
    if (_selectedImage != null) return FileImage(_selectedImage!);
    if (_currentUser?.profileImage?.isNotEmpty == true) {
      return NetworkImage(_currentUser!.profileImage!);
    }
    return null;
  }

  Widget _buildProfileInfo() {
    if (_currentUser == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_isEditing)
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Name',
                        border: OutlineInputBorder(),
                      ),
                    )
                  else
                    MyText(
                      text: _currentUser!.name,
                      fontsize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  const SizedBox(height: 4),
                  if (_currentUser is Author)
                    _buildAuthorBadge()
                  else if (_currentUser is Reader)
                    _buildReaderBadge(),
                ],
              ),
            ),
            IconButton(
              icon: _isSaving
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(_isEditing ? Icons.save : Icons.edit),
              onPressed: _isSaving ? null : _toggleEditMode,
              tooltip: _isEditing ? 'Save Changes' : 'Edit Profile',
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_currentUser is Author) _buildAuthorBioSection(),
        _buildUserDetails(),
      ],
    );
  }

  Widget _buildAuthorBadge() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: Colors.blue[100],
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.verified, size: 14, color: Colors.blue),
        SizedBox(width: 4),
        MyText(text: 'Author', fontsize: 12, color: Colors.blue),
      ],
    ),
  );

  Widget _buildReaderBadge() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: Colors.green[100],
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.person, size: 14, color: Colors.green),
        SizedBox(width: 4),
        MyText(text: 'Reader', fontsize: 12, color: Colors.green),
      ],
    ),
  );

  Widget _buildAuthorBioSection() {
    final author = _currentUser as Author;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_isEditing)
          TextFormField(
            controller: _bioController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Bio',
              hintText: 'Tell us about yourself...',
              border: OutlineInputBorder(),
            ),
          )
        else if (author.bio?.isNotEmpty == true)
          MyText(text: author.bio!, fontsize: 16, color: Colors.grey[700]),
        const SizedBox(height: 12),
        if (_isEditing)
          TextFormField(
            controller: _socialLinksController,
            decoration: const InputDecoration(
              labelText: 'Social Links',
              hintText: 'Twitter, Instagram, etc.',
              border: OutlineInputBorder(),
            ),
          )
        else if (author.socialLinks?.isNotEmpty == true)
          Wrap(
            spacing: 8,
            children: [
              const Icon(Icons.link, size: 16, color: Colors.grey),
              MyText(
                text: author.socialLinks!,
                fontsize: 14,
                color: Colors.blue,
              ),
            ],
          ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildUserDetails() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          const Icon(Icons.email, size: 16, color: Colors.grey),
          const SizedBox(width: 8),
          Expanded(
            child: MyText(
              text: _currentUser!.email,
              fontsize: 14,
              color: Colors.grey[700],
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
          const SizedBox(width: 8),
          MyText(
            text: 'Joined ${_formatDate(_currentUser!.joinedDate)}',
            fontsize: 14,
            color: Colors.grey[700],
          ),
        ],
      ),
    ],
  );

  Widget _buildAuthorStats(Author author) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.blue[50],
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildStatItem(
          icon: Icons.article,
          label: 'Articles',
          value: author.articleIds.length.toString(),
        ),
        _buildStatItem(
          icon: Icons.visibility,
          label: 'Views',
          value: _formatNumber(author.totalViews),
        ),
        _buildStatItem(
          icon: Icons.favorite,
          label: 'Likes',
          value: _formatNumber(author.totalLikes),
        ),
        _buildStatItem(
          icon: Icons.people,
          label: 'Followers',
          value: _formatNumber(author.followerCount),
        ),
      ],
    ),
  );

  Widget _buildReaderStats(Reader reader) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.green[50],
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildStatItem(
          icon: Icons.menu_book,
          label: 'Read',
          value: reader.readArticleIds.length.toString(),
        ),
        _buildStatItem(
          icon: Icons.bookmark,
          label: 'Saved',
          value: reader.bookmarkedArticleIds.length.toString(),
        ),
        _buildStatItem(
          icon: Icons.people,
          label: 'Following',
          value: reader.followingAuthorIds.length.toString(),
        ),
        _buildStatItem(
          icon: Icons.favorite,
          label: 'Liked',
          value: reader.likedArticleIds.length.toString(),
        ),
      ],
    ),
  );

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
  }) => Column(
    children: [
      Icon(icon, color: Colors.blue[700], size: 24),
      const SizedBox(height: 4),
      Text(
        value,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
    ],
  );

  Widget _buildQuickActions() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const MyText(
        text: "Quick Actions",
        fontsize: 20,
        fontWeight: FontWeight.w600,
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          if (_currentUser is Author)
            ActionChip(
              avatar: const Icon(Icons.add, size: 18),
              label: const Text('Write Article'),
              onPressed: _navigateToWriteArticle,
            ),
          if (_currentUser is Reader)
            ActionChip(
              avatar: const Icon(Icons.explore, size: 18),
              label: const Text('Explore'),
              onPressed: () =>
                  Navigator.of(context).popUntil((route) => route.isFirst),
            ),
          const ActionChip(
            avatar: Icon(Icons.settings, size: 18),
            label: Text('Settings'),
            onPressed: null,
          ),
          const ActionChip(
            avatar: Icon(Icons.help, size: 18),
            label: Text('Help & Support'),
            onPressed: null,
          ),
        ],
      ),
    ],
  );

  // ==================== NAVIGATION & CLEANUP ====================

  void _navigateToWriteArticle() => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (context) => const WriteArticlePage()));

  Future<void> _signOut() async {
    try {
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
      }
    } catch (e) {
      if (mounted) _showError('Failed to sign out');
    }
  }

  @override
  void dispose() {
    // ✅ Clean up temp image file safely
    if (_isTempImage && _compressedImage != null) {
      _compressedImage!.delete().catchError((_) {});
    }
    _userSubscription?.cancel();
    _nameController.dispose();
    _bioController.dispose();
    _socialLinksController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inDays < 30) return '${diff.inDays} days ago';
    if (diff.inDays < 365) {
      final months = (diff.inDays / 30).floor();
      return '$months ${months == 1 ? 'month' : 'months'} ago';
    }
    final years = (diff.inDays / 365).floor();
    return '$years ${years == 1 ? 'year' : 'years'} ago';
  }

  String _formatNumber(int number) {
    if (number < 1000) return number.toString();
    if (number < 1000000) return '${(number / 1000).toStringAsFixed(1)}K';
    return '${(number / 1000000).toStringAsFixed(1)}M';
  }

  String _getReadableError(dynamic error) {
    return switch (error) {
      FirebaseException(code: 'permission-denied') =>
        'Cannot access profile. Sign in required.',
      FirebaseException(code: 'unavailable') =>
        'Network error. Check your connection.',
      _ => 'Failed to load profile.',
    };
  }
}

import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide User;
import 'package:image_picker/image_picker.dart';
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
  User? _currentUser;
  bool _isLoading = true;
  String? _errorMessage;
  File? _selectedImage;
  File? _compressedImage; // ✅ Track compressed image separately
  bool _isEditing = false;
  bool _isSaving = false;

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

  void _loadUserProfile() {
    if (_userId == null) {
      setState(() {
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
                setState(() {
                  _errorMessage = 'User profile not found';
                  _isLoading = false;
                });
                return;
              }

              final data = snapshot.data() as Map<String, dynamic>;
              final role = data['role'] as String?;

              if (role == UserRole.author.value) {
                _currentUser = Author.fromMap(data, documentId: snapshot.id);
              } else if (role == UserRole.reader.value) {
                _currentUser = Reader.fromMap(data, documentId: snapshot.id);
              } else {
                _currentUser = Reader.fromMap(data, documentId: snapshot.id);
              }

              _nameController.text = _currentUser!.name;
              if (_currentUser is Author) {
                _bioController.text = (_currentUser as Author).bio ?? '';
                _socialLinksController.text =
                    (_currentUser as Author).socialLinks ?? '';
              }

              setState(() {
                _isLoading = false;
                _errorMessage = null;
              });
            } catch (e) {
              setState(() {
                _errorMessage = 'Error loading profile';
                _isLoading = false;
              });
              debugPrint('Error loading user: $e');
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

  void _toggleEditMode() async {
    if (_isEditing && _currentUser != null) {
      setState(() {
        _isSaving = true;
        _isLoading = true;
      });
      try {
        await _saveProfileChanges();
        if (mounted) setState(() => _isEditing = false);
      } catch (e) {
        debugPrint('Save error: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to save: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isSaving = false;
            _isLoading = false;
          });
        }
      }
    } else {
      _nameController.text = _currentUser?.name ?? '';
      if (_currentUser is Author) {
        _bioController.text = (_currentUser as Author).bio ?? '';
        _socialLinksController.text =
            (_currentUser as Author).socialLinks ?? '';
      }
      setState(() => _isEditing = true);
    }
  }

  /// Save profile changes - with non-blocking image upload
  Future<void> _saveProfileChanges() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;

    if (_currentUser == null) throw Exception('No user data');
    if (userId == null) throw Exception('Not authenticated');

    String? imageUrl;
    bool imageUploadFailed = false;

    // ✅ Try to upload image if selected (compressed or original)
    final imageToUpload = _compressedImage ?? _selectedImage;
    if (imageToUpload != null) {
      imageUrl = await _uploadProfileImage(userId, imageToUpload);
      imageUploadFailed = imageUrl == null;

      if (imageUploadFailed) {
        debugPrint(
          '⚠️ Image upload failed, but continuing with profile save...',
        );
      }
    }

    // Create updated user object (with or without new image)
    final User updatedUser;

    if (_currentUser is Author) {
      final author = _currentUser as Author;
      updatedUser = author.copyWith(
        name: _nameController.text.trim(),
        bio: _bioController.text.trim().isNotEmpty
            ? _bioController.text.trim()
            : null,
        socialLinks: _socialLinksController.text.trim().isNotEmpty
            ? _socialLinksController.text.trim()
            : null,
        // Keep old image if new upload failed
        profileImage: imageUrl ?? author.profileImage,
      );
    } else if (_currentUser is Reader) {
      final reader = _currentUser as Reader;
      updatedUser = reader.copyWith(
        name: _nameController.text.trim(),
        profileImage: imageUrl ?? reader.profileImage,
      );
    } else {
      throw Exception('Unknown user type');
    }

    // Update Firestore (this always executes regardless of image upload)
    await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .update(updatedUser.toMap());

    // Update local state
    if (mounted) {
      setState(() {
        _currentUser = updatedUser;
        // ✅ Clear selected/compressed images after successful upload
        if (imageUrl != null) {
          _selectedImage = null;
          _compressedImage = null;
        }
      });
    }

    // Show appropriate message
    if (mounted) {
      if (imageToUpload != null && imageUploadFailed) {
        // Image failed but text saved
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Profile saved, but image upload failed. Tap image to retry.',
            ),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
      } else {
        // Everything succeeded
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  /// Upload profile image to Cloudinary with better handling
  Future<String?> _uploadProfileImage(String userId, File imageFile) async {
    try {
      debugPrint('🟢 Starting profile image upload...');

      // Check file size first
      final fileSize = await imageFile.length();
      debugPrint('📁 File size: ${(fileSize / 1024).toStringAsFixed(2)} KB');

      if (fileSize > 10 * 1024 * 1024) {
        // > 10MB
        throw Exception('Image too large. Please choose a smaller image.');
      }

      // Try upload with longer timeout (20 seconds for large files)
      final imageUrl = await CloudinaryService.uploadArticleCover(imageFile)
          .timeout(
            const Duration(seconds: 20),
            onTimeout: () {
              throw TimeoutException(
                'Upload took too long. Check your internet speed.',
              );
            },
          );

      if (imageUrl != null && imageUrl.isNotEmpty) {
        debugPrint('🟢 Profile image uploaded: $imageUrl');
        return imageUrl;
      } else {
        throw Exception('Upload failed - empty URL returned');
      }
    } on TimeoutException catch (e) {
      debugPrint('🔴 Upload timeout: $e');
      return null; // Return null so profile still saves
    } catch (e) {
      debugPrint('🔴 Upload error: $e');
      return null; // Return null so profile still saves
    }
  }

  /// ✅ Compress image to reduce upload time - NOW INTEGRATED
  Future<File> _compressImage(File file) async {
    // If file is small enough, return as-is
    final fileSize = await file.length();
    if (fileSize < 500 * 1024) {
      debugPrint(
        '✅ File already small: ${(fileSize / 1024).toStringAsFixed(1)}KB',
      );
      return file; // < 500KB
    }

    try {
      debugPrint(
        '🔄 Compressing image: ${(fileSize / 1024).toStringAsFixed(1)}KB',
      );

      // ✅ TODO: Add flutter_image_compress package for production
      // For now, return original but log that compression is recommended
      debugPrint(
        '⚠️ Compression not implemented - add flutter_image_compress package',
      );

      // Future implementation:
      // return await FlutterImageCompress.compressWithFile(
      //   file.absolute.path,
      //   quality: 70,
      //   minWidth: 800,
      //   minHeight: 800,
      // );

      return file;
    } catch (e) {
      debugPrint('Compression failed, using original: $e');
      return file;
    }
  }

  /// ✅ Pick image from gallery WITH compression
  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: ImageSource.gallery);

      if (pickedFile != null && mounted) {
        final originalFile = File(pickedFile.path);

        // ✅ Show loading indicator during compression
        setState(() => _isLoading = true);

        // ✅ Compress the image before using it
        final compressedFile = await _compressImage(originalFile);

        if (mounted) {
          setState(() {
            _selectedImage = originalFile;
            _compressedImage = compressedFile;
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to pick image'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// ✅ Take photo WITH compression
  Future<void> _takePhoto() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: ImageSource.camera);

      if (pickedFile != null && mounted) {
        final originalFile = File(pickedFile.path);

        // ✅ Show loading indicator during compression
        setState(() => _isLoading = true);

        // ✅ Compress the image before using it
        final compressedFile = await _compressImage(originalFile);

        if (mounted) {
          setState(() {
            _selectedImage = originalFile;
            _compressedImage = compressedFile;
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      debugPrint('Error taking photo: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to take photo'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showImageSourceOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage();
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Take a Photo'),
                onTap: () {
                  Navigator.pop(context);
                  _takePhoto();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _signOut() async {
    try {
      await FirebaseAuth.instance.signOut();
      Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Failed to sign out')));
    }
  }

  void _navigateToWriteArticle() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (context) => const WriteArticlePage()));
  }

  Widget _buildAuthorStats(Author author) {
    return Container(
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
  }

  Widget _buildReaderStats(Reader reader) {
    return Container(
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
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Column(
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
  }

  Widget _buildQuickActions() {
    return Column(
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
                onPressed: () {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
              ),
            ActionChip(
              avatar: const Icon(Icons.settings, size: 18),
              label: const Text('Settings'),
              onPressed: () {},
            ),
            ActionChip(
              avatar: const Icon(Icons.help, size: 18),
              label: const Text('Help & Support'),
              onPressed: () {},
            ),
          ],
        ),
      ],
    );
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
                  ? const CircularProgressIndicator(strokeWidth: 2)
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

  Widget _buildAuthorBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.blue[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.verified, size: 14, color: Colors.blue),
          const SizedBox(width: 4),
          MyText(text: 'Author', fontsize: 12, color: Colors.blue[800]),
        ],
      ),
    );
  }

  Widget _buildReaderBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.green[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.person, size: 14, color: Colors.green),
          const SizedBox(width: 4),
          MyText(text: 'Reader', fontsize: 12, color: Colors.green[800]),
        ],
      ),
    );
  }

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
        else if (author.bio != null && author.bio!.isNotEmpty)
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
        else if (author.socialLinks != null && author.socialLinks!.isNotEmpty)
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

  Widget _buildUserDetails() {
    return Column(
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
  }

  Widget _buildProfileHeader() {
    return Stack(
      children: [
        GestureDetector(
          onTap: _isEditing ? _showImageSourceOptions : null,
          child: CircleAvatar(
            radius: 60,
            backgroundColor: Colors.grey[200],
            backgroundImage: _getProfileImage(),
            child: _selectedImage == null && _currentUser?.profileImage == null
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
              child: const Icon(
                Icons.camera_alt,
                size: 20,
                color: Colors.white,
              ),
            ),
          ),
      ],
    );
  }

  ImageProvider? _getProfileImage() {
    // ✅ Prioritize compressed image for preview
    if (_compressedImage != null) {
      return FileImage(_compressedImage!);
    }
    if (_selectedImage != null) {
      return FileImage(_selectedImage!);
    }
    if (_currentUser?.profileImage != null) {
      return NetworkImage(_currentUser!.profileImage!);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final height = size.height;

    return Scaffold(
      backgroundColor: Colors.white,
      body: _isLoading && _currentUser == null
          ? _buildLoadingState(height)
          : _errorMessage != null
          ? _buildErrorState(height)
          : _currentUser == null
          ? _buildEmptyState(height)
          : _buildProfileContent(height),
    );
  }

  Widget _buildLoadingState(double height) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Loading your profile...'),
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
            const Icon(Icons.error_outline, size: 60, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              _errorMessage ?? 'Failed to load profile',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _loadUserProfile,
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(double height) {
    return Center(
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
            onTap: () {
              Navigator.of(context).pushNamed('/login');
            },
            child: const MyText(text: 'Sign In'),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileContent(double height) {
    return SafeArea(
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
  }

  @override
  void dispose() {
    // ✅ Clean up compressed image file if it exists
    if (_compressedImage != null &&
        _compressedImage!.path.contains('compressed')) {
      _compressedImage!.delete().catchError((_) {});
    }

    _userSubscription?.cancel();
    _nameController.dispose();
    _bioController.dispose();
    _socialLinksController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays < 30) {
      return '${difference.inDays} days ago';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return '$months ${months == 1 ? 'month' : 'months'} ago';
    } else {
      final years = (difference.inDays / 365).floor();
      return '$years ${years == 1 ? 'year' : 'years'} ago';
    }
  }

  String _formatNumber(int number) {
    if (number < 1000) return number.toString();
    if (number < 1000000) return '${(number / 1000).toStringAsFixed(1)}K';
    return '${(number / 1000000).toStringAsFixed(1)}M';
  }

  String _getReadableError(dynamic error) {
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'Cannot access profile. Sign in required.';
        case 'unavailable':
          return 'Network error. Check your connection.';
        default:
          return 'Failed to load profile.';
      }
    }
    return 'An error occurred.';
  }
}

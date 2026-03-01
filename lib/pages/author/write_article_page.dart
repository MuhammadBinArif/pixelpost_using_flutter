import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pixelpost_using_flutter/models/article.dart';
import 'package:pixelpost_using_flutter/pages/home_page.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_form_field.dart';
import 'package:pixelpost_using_flutter/pages/author/image_picker_screen.dart';

class WriteArticlePage extends StatefulWidget {
  const WriteArticlePage({super.key});

  @override
  State<WriteArticlePage> createState() => _WriteArticlePageState();
}

class _WriteArticlePageState extends State<WriteArticlePage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();
  final TextEditingController _tagController = TextEditingController();

  // Track form dirtiness for unsaved changes warning
  bool _isDirty = false;

  String _selectedCategory = 'Technology';
  String? _coverImageURL;
  bool _isLoading = false;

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
    // Listeners to track unsaved changes
    _titleController.addListener(_markDirty);
    _contentController.addListener(_markDirty);
    _tagController.addListener(_markDirty);
  }

  void _markDirty() {
    if (!_isDirty && mounted) setState(() => _isDirty = true);
  }

  @override
  void dispose() {
    _titleController.removeListener(_markDirty);
    _titleController.dispose();
    _contentController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  /// Parses comma-separated tags with validation
  List<String> _parseTags(String tagString) {
    if (tagString.trim().isEmpty) return [];
    return tagString
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty && e.length <= 20)
        .toList();
  }

  Future<void> _submitArticle({required bool isPublished}) async {
    // Validate image
    if (_coverImageURL == null || _coverImageURL!.isEmpty) {
      _showError('Please select a cover image first');
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("User not authenticated");

      // Use Article.create() factory for automatic readTime calculation
      final newArticle = Article.create(
        title: _titleController.text.trim(),
        content: _contentController.text.trim(),
        authorId: user.uid,
        authorName: user.displayName ?? 'Anonymous Author',
        authorProfileImage: user.photoURL ?? 'https://via.placeholder.com/150',
        coverImage: _coverImageURL,
        category: _selectedCategory,
        tags: _parseTags(_tagController.text),
        status: isPublished ? ArticleStatus.published : ArticleStatus.draft,
      );

      // 🔧 CRITICAL FIX: Use toCreateMap() instead of toMap()
      // toCreateMap() includes 'uploadedTime': FieldValue.serverTimestamp()
      // toMap() calls toUpdateMap() which EXCLUDES uploadedTime (causing invisible articles)
      await FirebaseFirestore.instance
          .collection('articles')
          .add(newArticle.toCreateMap());

      if (!mounted) return;

      // Clear dirty flag before navigating
      setState(() => _isDirty = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isPublished ? "🎉 Article published!" : "💾 Draft saved!",
          ),
          backgroundColor: Colors.green,
        ),
      );

      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HomePage()),
      );
    } on FirebaseException catch (e) {
      debugPrint('Firestore Error: ${e.code}');
      _showError(_getFirebaseErrorMessage(e));
    } catch (e) {
      debugPrint('Error: $e');
      _showError('Failed to save article');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _getFirebaseErrorMessage(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'You don\'t have permission to publish';
      case 'network-request-failed':
        return 'Network error. Check connection';
      default:
        return 'Save failed: ${e.message}';
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<bool> _onWillPop() async {
    if (!_isDirty) return true;
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Unsaved Changes'),
            content: const Text('You have unsaved changes. Discard them?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Stay'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('Discard'),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final primaryColor = const Color.fromARGB(255, 100, 125, 255);

    return PopScope(
      canPop: !_isDirty,
      onPopInvoked: (didPop) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: const MyText(text: "Create Article", fontsize: 20),
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _isLoading
                ? null
                : () => _onWillPop().then((canPop) {
                    if (canPop && mounted) Navigator.of(context).pop();
                  }),
          ),
          actions: [
            if (!_isLoading)
              TextButton(
                onPressed: () => _submitArticle(isPublished: false),
                child: MyText(
                  text: "Save Draft",
                  color: primaryColor,
                  fontsize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        body: AnimatedPadding(
          duration: const Duration(milliseconds: 300),
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).size.height * 0.001,
          ),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Cover Image
                  Row(
                    children: [
                      const MyText(
                        text: "Cover Image",
                        fontsize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      const Text(
                        " *",
                        style: TextStyle(
                          color: Colors.red,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  Center(
                    child: ImagePickerScreen(
                      autoUpload: true,
                      onImageUploaded: (url) {
                        if (mounted) {
                          setState(() {
                            _coverImageURL = url;
                            _isDirty = true;
                          });
                        }
                      },
                      onImageSelected: (file) {},
                    ),
                  ),

                  const SizedBox(height: 8),
                  _buildImageStatus(),
                  const SizedBox(height: 24),

                  // Title
                  _buildRequiredLabel("Title"),
                  const SizedBox(height: 8),
                  MyFormField(
                    controller: _titleController,
                    hintText: "Enter catchy title...",
                    labelText: 'Title',
                    // REMOVED: textInputAction (not supported by MyFormField)
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return "Title required";
                      }
                      if (v.length < 5) return "Min 5 characters";
                      if (v.length > 100) return "Max 100 characters";
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),

                  // Content
                  _buildRequiredLabel("Content"),
                  const SizedBox(height: 8),
                  MyFormField(
                    controller: _contentController,
                    hintText: "Write your story...",
                    labelText: 'Content',
                    maxLines: 10,
                    // REMOVED: textInputAction (not supported by MyFormField)
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return "Content required";
                      }
                      if (v.length < 50) return "Min 50 characters";
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),

                  // Category
                  _buildRequiredLabel("Category"),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.grey.shade50,
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedCategory,
                        isExpanded: true,
                        icon: const Icon(Icons.arrow_drop_down),
                        items: _categories.map((category) {
                          return DropdownMenuItem(
                            value: category,
                            child: Text(category),
                          );
                        }).toList(),
                        onChanged: _isLoading
                            ? null
                            : (val) {
                                if (val != null) {
                                  setState(() {
                                    _selectedCategory = val;
                                    _isDirty = true;
                                  });
                                }
                              },
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Tags
                  const MyText(
                    text: "Tags",
                    fontsize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  const SizedBox(height: 8),
                  MyFormField(
                    controller: _tagController,
                    hintText: "flutter, coding, tutorial",
                    labelText: 'Tags (comma separated)',
                    // REMOVED: textInputAction and onFieldSubmitted (not supported)
                  ),
                  const SizedBox(height: 40),

                  // Submit Button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: _isLoading
                          ? null
                          : () => _submitArticle(isPublished: true),
                      icon: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.publish, color: Colors.white),
                      label: Text(
                        _isLoading ? "Publishing..." : "Publish Article",
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        disabledBackgroundColor: Colors.grey,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: height * 0.1),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRequiredLabel(String text) {
    return Row(
      children: [
        MyText(text: text, fontsize: 16, fontWeight: FontWeight.bold),
        const Text(
          " *",
          style: TextStyle(
            color: Colors.red,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildImageStatus() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: _coverImageURL == null
          ? Row(
              key: const ValueKey('error'),
              children: [
                Icon(Icons.info_outline, color: Colors.red.shade300, size: 14),
                const SizedBox(width: 4),
                Text(
                  "Cover image is required",
                  style: TextStyle(color: Colors.red.shade300, fontSize: 12),
                ),
              ],
            )
          : Row(
              key: const ValueKey('success'),
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 14),
                const SizedBox(width: 4),
                Text(
                  "Image ready",
                  style: TextStyle(color: Colors.green.shade700, fontSize: 12),
                ),
              ],
            ),
    );
  }
}

import 'dart:io'; // For File handling
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
// REMOVE Firebase Storage import
// import 'package:firebase_storage/firebase_storage.dart';

import 'package:pixelpost_using_flutter/models/article.dart';
import 'package:pixelpost_using_flutter/models/user.dart';
import 'package:pixelpost_using_flutter/services/cloudinary/cloudinary_service.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_form_field.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_button.dart';

class WriteArticlePage extends StatefulWidget {
  const WriteArticlePage({super.key});

  @override
  State<WriteArticlePage> createState() => _WriteArticlePageState();
}

class _WriteArticlePageState extends State<WriteArticlePage> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final TextEditingController titleController = TextEditingController();
  final TextEditingController contentController = TextEditingController();
  final TextEditingController tagController = TextEditingController();

  // State
  String _selectedCategory = 'Technology';
  String? _coverImageURL;
  bool _isUploadingImage = false;
  bool _isLoading = false;

  final List<String> _categories = [
    'Technology',
    'Lifestyle',
    'Education',
    'Entertainment',
    'Health',
  ];

  @override
  void dispose() {
    titleController.dispose();
    contentController.dispose();
    tagController.dispose();
    super.dispose();
  }

  // --- Helper: Pick & Compress Image ---
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      setState(() => _isUploadingImage = true);

      try {
        // 1. Convert to File
        final imageFile = File(image!.path);

        // 2. Call Cloudinary Service (Compresses + Uploads)
        final url = await CloudinaryService.uploadArticleCover(imageFile);

        // 3. Update UI
        if (url != null && mounted) {
          setState(() {
            _coverImageURL = url;
            _isUploadingImage = false;
          });
        } else {
          if (mounted) setState(() => _isUploadingImage = false);
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isUploadingImage = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to upload image: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  // --- Helper: Create Article ---
  Future<void> _submitArticle({required bool isPublished}) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("Not logged in");

      // Create Article Object
      // Note: authorName and authorProfileImage should ideally come from Provider/UserModel
      // Using hardcoded strings for demo
      final newArticle = Article(
        id: '',
        title: titleController.text,
        content: contentController.text,
        authorId: user.uid,
        authorName: 'Current User Name',
        authorProfileImage: 'https://...',
        coverImage: _coverImageURL, // This is now the Cloudinary URL
        category: _selectedCategory,
        tags: tagController.text.split(',').map((e) => e.trim()).toList(),
        uploadedTime: DateTime.now(),
        status: isPublished ? ArticleStatus.published : ArticleStatus.draft,
        viewCount: 0,
        likeCount: 0,
      );

      // Save ONLY Textual Data to Firestore
      // Firestore handles the ID generation
      final docRef = await FirebaseFirestore.instance
          .collection('articles')
          .add(newArticle.toMap());

      print('✅ Article saved to Firestore with ID: ${docRef.id}');

      if (mounted) {
        Navigator.pop(context); // Go back
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isPublished ? "Article Published!" : "Draft Saved"),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    var width = size.width;
    var height = size.height;
    final primaryColor = const Color.fromARGB(255, 100, 125, 255);

    return Scaffold(
      appBar: AppBar(
        title: const MyText(text: "Create Article", fontsize: 20),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Cover Image
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  width: double.infinity,
                  height: 200,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(16),
                    image: _coverImageURL != null
                        ? DecorationImage(
                            image: NetworkImage(_coverImageURL!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: _isUploadingImage
                      ? Center(
                          child: CircularProgressIndicator(color: primaryColor),
                        )
                      : _coverImageURL == null
                      ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_a_photo_outlined,
                                size: 50,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 10),
                              MyText(
                                text: "Add Cover Image",
                                color: Colors.grey,
                              ),
                            ],
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
              const SizedBox(height: 30),

              // 2. Title
              MyText(text: "Title", fontsize: 16, fontWeight: FontWeight.bold),
              const SizedBox(height: 10),
              MyFormField(
                controller: titleController,
                hintText: "Enter article title",
                validator: (v) => v!.isEmpty ? "Title is required" : null,
                labelText: 'Title',
              ),
              const SizedBox(height: 20),

              // 3. Content
              MyText(
                text: "Content",
                fontsize: 16,
                fontWeight: FontWeight.bold,
              ),
              const SizedBox(height: 10),
              MyFormField(
                controller: contentController,
                hintText: "Write your story...",
                maxLines: 10,
                validator: (v) => v!.isEmpty ? "Content is required" : null,
                labelText: 'Content',
              ),
              const SizedBox(height: 20),

              // 4. Category
              MyText(
                text: "Category",
                fontsize: 16,
                fontWeight: FontWeight.bold,
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedCategory,
                    isExpanded: true,
                    items: _categories.map((String category) {
                      return DropdownMenuItem<String>(
                        value: category,
                        child: MyText(text: category),
                      );
                    }).toList(),
                    onChanged: (String? newValue) {
                      setState(() {
                        _selectedCategory = newValue!;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // 5. Tags
              MyText(
                text: "Tags (Comma separated)",
                fontsize: 16,
                fontWeight: FontWeight.bold,
              ),
              const SizedBox(height: 10),
              MyFormField(
                controller: tagController,
                hintText: "e.g., Flutter, Coding, News",
                labelText: 'Tags',
              ),
              const SizedBox(height: 40),

              // 6. Publish Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: MyButton(
                  color: primaryColor,
                  onTap: _isLoading
                      ? null
                      : () => _submitArticle(isPublished: true),
                  width: width * 0.8,
                  height: height * 0.1,
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Center(
                          child: const MyText(
                            text: "Publish Article",
                            fontsize: 18,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

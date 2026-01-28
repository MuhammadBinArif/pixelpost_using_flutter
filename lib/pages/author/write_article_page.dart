import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pixelpost_using_flutter/models/article.dart';
import 'package:pixelpost_using_flutter/models/user.dart';
import 'package:pixelpost_using_flutter/services/cloudinary/cloudinary_service.dart';
import 'package:pixelpost_using_flutter/widgets/my_text.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_form_field.dart';
import 'package:pixelpost_using_flutter/widgets/login_or_signup_widgets/my_button.dart';
// Import the ImagePickerScreen
import 'package:pixelpost_using_flutter/pages/author/image_picker_screen.dart';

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
  bool _isLoading = false;

  final List<String> _categories = [
    'Technology',
    'Coding',
    'Travel',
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

  // --- Submit Article ---
  Future<void> _submitArticle({required bool isPublished}) async {
    // Check if image is uploaded
    if (_coverImageURL == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please select a cover image'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("Not logged in");

      final newArticle = Article(
        id: '',
        title: titleController.text,
        content: contentController.text,
        authorId: user.uid,
        authorName: 'Current User Name', // TODO: Get from user profile
        authorProfileImage: 'https://...', // TODO: Get from user profile
        coverImage: _coverImageURL, // Cloudinary URL from ImagePickerScreen
        category: _selectedCategory,
        tags: tagController.text
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(),
        uploadedTime: DateTime.now(),
        status: isPublished ? ArticleStatus.published : ArticleStatus.draft,
        viewCount: 0,
        likeCount: 0,
      );

      final docRef = await FirebaseFirestore.instance
          .collection('articles')
          .add(newArticle.toMap());

      print('✅ Article saved with ID: ${docRef.id}');

      if (mounted) {
        Navigator.pop(context);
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
              // 1. Cover Image with ImagePickerScreen
              MyText(
                text: "Cover Image",
                fontsize: 16,
                fontWeight: FontWeight.bold,
              ),
              const SizedBox(height: 10),

              // REPLACE THE OLD CONTAINER WITH THIS:
              Center(
                child: ImagePickerScreen(
                  autoUpload: true, // Automatically uploads to Cloudinary
                  onImageUploaded: (String? url) {
                    setState(() {
                      _coverImageURL = url;
                    });
                    if (url != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Image uploaded successfully!'),
                          backgroundColor: Colors.green,
                          duration: Duration(seconds: 2),
                        ),
                      );
                    }
                  },
                  onImageSelected: (File? file) {
                    print("Image selected: ${file?.path}");
                  },
                ),
              ),

              // Show error if no image selected (optional visual indicator)
              if (_coverImageURL == null)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    "Please select a cover image",
                    style: TextStyle(color: Colors.red.shade300, fontSize: 12),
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
              SizedBox(height: height * 0.1), // Extra space for keyboard
            ],
          ),
        ),
      ),
    );
  }
}

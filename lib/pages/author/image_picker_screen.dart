import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pixelpost_using_flutter/services/cloudinary/cloudinary_service.dart';
import 'dart:io';
import 'image_helper.dart';

class ImagePickerScreen extends StatefulWidget {
  final void Function(String? imageUrl)?
  onImageUploaded; // Returns URL instead of File
  final void Function(File? imageFile)?
  onImageSelected; // Optional: returns File only
  final bool autoUpload; // If true, uploads immediately and returns URL

  const ImagePickerScreen({
    super.key,
    this.onImageUploaded,
    this.onImageSelected,
    this.autoUpload = true, // Default to auto-upload
  });

  @override
  _ImagePickerScreenState createState() => _ImagePickerScreenState();
}

class _ImagePickerScreenState extends State<ImagePickerScreen> {
  File? selectedImage;
  String? uploadedImageUrl;
  bool isUploading = false;
  String? errorMessage;

  Future<void> _processImage(File imageFile) async {
    setState(() {
      selectedImage = imageFile;
      isUploading = true;
      errorMessage = null;
    });

    // Always notify parent with File first
    widget.onImageSelected?.call(imageFile);

    if (widget.autoUpload) {
      // Upload to Cloudinary
      final url = await CloudinaryService.uploadArticleCover(imageFile);

      if (mounted) {
        setState(() {
          isUploading = false;
          if (url != null) {
            uploadedImageUrl = url;
          } else {
            errorMessage = "Upload failed. Tap to retry.";
          }
        });

        // Notify parent with URL
        widget.onImageUploaded?.call(url);
      }
    } else {
      setState(() => isUploading = false);
    }

    Navigator.of(context).pop(); // Close dialog if open
  }

  Future<void> _pickImageFromCamera() async {
    final picker = ImagePicker();
    try {
      final XFile? image = await picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );

      if (image != null) {
        await _processImage(File(image.path));
        Navigator.of(context).pop();
      }
    } catch (e) {
      _showError("Camera failed: $e");
    }
  }

  Future<void> _pickImageFromGallery() async {
    final picker = ImagePicker();
    try {
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );

      if (image != null) {
        await _processImage(File(image.path));
        Navigator.of(context).pop();
      }
    } catch (e) {
      _showError("Gallery failed: $e");
    }
  }

  void _showError(String msg) {
    setState(() => errorMessage = msg);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(backgroundColor: Colors.red, content: Text(msg)));
  }

  void _showImagePickerDialog() {
    showDialog(
      context: context,
      animationStyle: AnimationStyle(
        curve: Curves.easeOutBack,
        duration: Duration(milliseconds: 400),
        reverseCurve: Curves.easeInBack,
        reverseDuration: Duration(milliseconds: 300),
      ),
      builder: (context) => AlertDialog(
        title: Text(
          'Pick an image',
          style: TextStyle(color: const Color.fromARGB(255, 32, 73, 70)),
        ),
        content: Text(
          'Pick image to show in your blog post.',
          style: TextStyle(color: const Color.fromARGB(255, 32, 73, 70)),
        ),
        backgroundColor: const Color(0xFFd9d9d9),
        actions: [
          ElevatedButton(
            onPressed: _pickImageFromCamera,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color.fromARGB(255, 32, 73, 70),
            ),
            child: Text(
              "Camera",
              style: TextStyle(color: const Color(0xFFffffff)),
            ),
          ),
          ElevatedButton(
            onPressed: _pickImageFromGallery,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color.fromARGB(255, 32, 73, 70),
            ),
            child: Text(
              "Gallery",
              style: TextStyle(color: const Color(0xFFffffff)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size;
    var width = size.width;
    var height = size.height;

    return Container(
      width: width * 0.8,
      height: height * 0.4,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: selectedImage != null
            ? Colors.transparent
            : const Color(0xFFd9d9d9),
        border: selectedImage != null
            ? null
            : Border.all(color: Color(0xFF606c38)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    if (isUploading) {
      return Container(
        color: Colors.black54,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Color(0xFF606c38)),
              SizedBox(height: 10),
              Text("Uploading...", style: TextStyle(color: Colors.white)),
            ],
          ),
        ),
      );
    }

    if (errorMessage != null && selectedImage == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error, color: Colors.red, size: 40),
            SizedBox(height: 8),
            Text(errorMessage!, style: TextStyle(color: Colors.red)),
            TextButton(
              onPressed: _showImagePickerDialog,
              child: Text("Try Again"),
            ),
          ],
        ),
      );
    }

    if (selectedImage != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.file(
            selectedImage!,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error, color: Colors.red, size: 40),
                  Text("Failed to load", style: TextStyle(color: Colors.red)),
                ],
              );
            },
          ),
          // Remove/Change button overlay
          Positioned(
            top: 5,
            right: 5,
            child: Row(
              children: [
                if (uploadedImageUrl != null)
                  Container(
                    padding: EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.check, color: Colors.white, size: 16),
                  ),
                SizedBox(width: 5),
                GestureDetector(
                  onTap: _showImagePickerDialog,
                  child: Container(
                    padding: EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.edit, color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    // Empty state
    return Center(
      child: TextButton(
        onPressed: _showImagePickerDialog,
        child: Text(
          "Click here to add an image",
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: const Color.fromARGB(255, 32, 73, 70),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/services/cloudinary/cloudinary_service.dart';
import 'dart:io';
import 'image_helper.dart';

class ImagePickerScreen extends StatefulWidget {
  final void Function(String? imageUrl)? onImageUploaded;
  final void Function(File? imageFile)? onImageSelected;
  final bool autoUpload;

  const ImagePickerScreen({
    super.key,
    this.onImageUploaded,
    this.onImageSelected,
    this.autoUpload = true,
  });

  @override
  _ImagePickerScreenState createState() => _ImagePickerScreenState();
}

class _ImagePickerScreenState extends State<ImagePickerScreen> {
  File? selectedImage;
  String? uploadedImageUrl;
  bool isUploading = false;
  String? errorMessage;

  // Process image AFTER dialog is closed
  Future<void> _processImage(File imageFile) async {
    if (!mounted) return;

    setState(() {
      selectedImage = imageFile;
      isUploading = true;
      errorMessage = null;
    });

    // Notify parent with File first
    widget.onImageSelected?.call(imageFile);

    if (widget.autoUpload) {
      try {
        final url = await CloudinaryService.uploadArticleCover(imageFile);

        if (!mounted) return; // Check mounted after async operation

        setState(() {
          isUploading = false;
          if (url != null) {
            uploadedImageUrl = url;
          } else {
            errorMessage = "Upload failed. Tap to retry.";
          }
        });

        widget.onImageUploaded?.call(url);
      } catch (e) {
        if (!mounted) return;
        setState(() {
          isUploading = false;
          errorMessage = "Upload error: $e";
        });
      }
    } else {
      if (!mounted) return;
      setState(() => isUploading = false);
    }
  }

  Future<void> _pickImageFromCamera() async {
    try {
      // Close dialog FIRST before async operation
      Navigator.of(context).pop();

      final image = await ImageHelper.pickImageFromCamera();

      if (image != null && mounted) {
        await _processImage(image);
      }
    } catch (e) {
      if (mounted) _showError("Camera error: $e");
    }
  }

  Future<void> _pickImageFromGallery() async {
    try {
      // Close dialog FIRST before async operation
      Navigator.of(context).pop();

      final image = await ImageHelper.pickImageFromGallery();

      if (image != null && mounted) {
        await _processImage(image);
      }
    } catch (e) {
      if (mounted) _showError("Gallery error: $e");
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
      barrierDismissible: false, // Prevent closing while picking
      builder: (dialogContext) => AlertDialog(
        title: Text(
          'Pick an image',
          style: TextStyle(
            color: Colors.black,
            //  const Color.fromARGB(255, 100, 125, 255),
            // const Color.fromARGB(255, 32, 73, 70),
          ),
        ),
        content: Text(
          'Pick image to show in your blog post.',
          style: TextStyle(
            color: Colors.black,
            //  const Color.fromARGB(255, 100, 125, 255),
            // const Color.fromARGB(255, 32, 73, 70),
          ),
        ),
        backgroundColor: const Color(0xFFd9d9d9),
        actions: [
          ElevatedButton(
            onPressed: _pickImageFromCamera,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color.fromARGB(255, 100, 125, 255),
              //  const Color.fromARGB(255, 32, 73, 70),
            ),
            child: Text(
              "Camera",
              style: TextStyle(color: const Color(0xFFffffff)),
            ),
          ),
          ElevatedButton(
            onPressed: _pickImageFromGallery,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color.fromARGB(255, 100, 125, 255),
              // const Color.fromARGB(255, 32, 73, 70),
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
        color: selectedImage != null ? Colors.transparent : Colors.white,
        // const Color(0xFFd9d9d9),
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
    // Show uploading state
    if (isUploading) {
      return Container(
        color: Colors.black54,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                color: const Color.fromARGB(255, 100, 125, 255),
                //  Color(0xFF606c38),
              ),
              SizedBox(height: 10),
              Text("Uploading...", style: TextStyle(color: Colors.white)),
            ],
          ),
        ),
      );
    }

    // Show error state (no image selected yet)
    if (errorMessage != null && selectedImage == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error, color: Colors.red, size: 40),
            SizedBox(height: 8),
            Text(
              errorMessage!,
              style: TextStyle(color: Colors.red, fontSize: 12),
            ),
            TextButton(
              onPressed: _showImagePickerDialog,
              child: Text("Try Again"),
            ),
          ],
        ),
      );
    }

    // Show selected image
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
                  Text(
                    "Failed to load image",
                    style: TextStyle(color: Colors.red),
                  ),
                  TextButton(
                    onPressed: _showImagePickerDialog,
                    child: Text("Select Different Image"),
                  ),
                ],
              );
            },
          ),
          // Success checkmark and change button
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
          // Retry button if upload failed
          if (errorMessage != null)
            Center(
              child: GestureDetector(
                onTap: () => selectedImage != null
                    ? _processImage(selectedImage!)
                    : null,
                child: Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    "Retry Upload",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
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
            color: const Color.fromARGB(255, 100, 125, 255),
            // const Color.fromARGB(255, 32, 73, 70),
          ),
        ),
      ),
    );
  }
}

// lib/widgets/image_picker_screen.dart
import 'package:flutter/material.dart';
import 'package:pixelpost_using_flutter/pages/author/image_helper.dart';
import 'package:pixelpost_using_flutter/services/cloudinary/cloudinary_service.dart';
import 'dart:io';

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

  @override
  void initState() {
    super.initState();
    // ✅ Request permissions on init
    _requestPermissions();
  }

  Future<void> _requestPermissions() async {
    final granted = await ImageHelper.requestPermissions();
    if (!granted && mounted) {
      _showPermissionDeniedDialog();
    }
  }

  void _showPermissionDeniedDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Permission Required'),
        content: const Text(
          'Camera and gallery access is needed to upload images. '
          'Please enable permissions in app settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await ImageHelper.openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  Future<void> _processImage(File imageFile) async {
    if (!mounted) return;

    setState(() {
      selectedImage = imageFile;
      isUploading = true;
      errorMessage = null;
    });

    widget.onImageSelected?.call(imageFile);

    if (widget.autoUpload) {
      try {
        final url = await CloudinaryService.uploadArticleCover(imageFile);

        if (!mounted) return;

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
      Navigator.of(context).pop();

      // ✅ Check if permanently denied
      if (await ImageHelper.isPermissionPermanentlyDenied()) {
        _showPermissionDeniedDialog();
        return;
      }

      final image = await ImageHelper.pickImageFromCamera();

      if (image != null && mounted) {
        await _processImage(image);
      } else if (mounted) {
        _showError("Failed to capture image. Please check permissions.");
      }
    } catch (e) {
      if (mounted) _showError("Camera error: $e");
    }
  }

  Future<void> _pickImageFromGallery() async {
    try {
      Navigator.of(context).pop();

      // ✅ Check if permanently denied
      if (await ImageHelper.isPermissionPermanentlyDenied()) {
        _showPermissionDeniedDialog();
        return;
      }

      final image = await ImageHelper.pickImageFromGallery();

      if (image != null && mounted) {
        await _processImage(image);
      } else if (mounted) {
        _showError("Failed to select image. Please check permissions.");
      }
    } catch (e) {
      if (mounted) _showError("Gallery error: $e");
    }
  }

  void _showError(String msg) {
    setState(() => errorMessage = msg);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.red,
        content: Text(msg),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _showImagePickerDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Pick an image'),
        content: const Text('Select image source for your blog post.'),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            onPressed: _pickImageFromCamera,
            icon: const Icon(Icons.camera_alt),
            label: const Text('Camera'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
            ),
          ),
          ElevatedButton.icon(
            onPressed: _pickImageFromGallery,
            icon: const Icon(Icons.photo_library),
            label: const Text('Gallery'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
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
        border: selectedImage != null
            ? null
            : Border.all(color: const Color(0xFF606c38)),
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
              const CircularProgressIndicator(color: Colors.white),
              const SizedBox(height: 10),
              const Text("Uploading...", style: TextStyle(color: Colors.white)),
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
            const Icon(Icons.error, color: Colors.red, size: 40),
            const SizedBox(height: 8),
            Text(
              errorMessage!,
              style: const TextStyle(color: Colors.red, fontSize: 12),
              textAlign: TextAlign.center,
            ),
            TextButton(
              onPressed: _showImagePickerDialog,
              child: const Text("Try Again"),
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
              return const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error, color: Colors.red, size: 40),
                  Text(
                    "Failed to load image",
                    style: TextStyle(color: Colors.red),
                  ),
                ],
              );
            },
          ),
          Positioned(
            top: 5,
            right: 5,
            child: Row(
              children: [
                if (uploadedImageUrl != null)
                  const CircleAvatar(
                    backgroundColor: Colors.green,
                    radius: 12,
                    child: Icon(Icons.check, color: Colors.white, size: 16),
                  ),
                const SizedBox(width: 5),
                GestureDetector(
                  onTap: _showImagePickerDialog,
                  child: const CircleAvatar(
                    backgroundColor: Colors.black54,
                    radius: 16,
                    child: Icon(Icons.edit, color: Colors.white, size: 18),
                  ),
                ),
              ],
            ),
          ),
          if (errorMessage != null)
            Center(
              child: GestureDetector(
                onTap: () => selectedImage != null
                    ? _processImage(selectedImage!)
                    : null,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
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

    return Center(
      child: TextButton(
        onPressed: _showImagePickerDialog,
        child: const Text(
          "Click here to add an image",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.blue,
          ),
        ),
      ),
    );
  }
}

import 'dart:io';
import 'package:flutter/material.dart'; // For debugPrint
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:cloudinary_public/cloudinary_public.dart';
// import 'package:cloudinary_public/src/cloudinary_storage.dart'; // Keep this if you use it

class CloudinaryService {
  // REPLACE THESE WITH YOUR CLOUDINARY CREDENTIALS
  static const String cloudName = 'dqvgt4mpm';
  static const String uploadPreset = 'pixelpost_preset';
  static const String baseFolder = 'pixelpost_articles';

  /// Compresses and Uploads image to Cloudinary
  /// Returns: Image URL (String) or Null if failed
  static Future<String?> uploadArticleCover(File imageFile) async {
    try {
      debugPrint('🟢 [Cloudinary] Starting compression...');

      // 1. Compress Image
      final compressedFile = await _compressImage(imageFile);
      if (compressedFile == null) {
        debugPrint('🔴 [Cloudinary] Compression failed.');
        return null;
      }

      // 2. Configure Cloudinary
      final cloudinary = CloudinaryPublic(
        cloudName,
        uploadPreset,
        cache: false,
      );

      // 3. Prepare Public ID
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = '$timestamp.jpg';
      final publicId = '$baseFolder/$fileName';

      debugPrint('🟢 [Cloudinary] Uploading to: $publicId');

      // 4. Upload
      final response = await cloudinary.uploadFile(
        CloudinaryFile.fromFile(
          compressedFile!.path, // Pass the String path
          resourceType: CloudinaryResourceType.Image,
          publicId: publicId,
          folder: baseFolder,
        ),
      );

      // 5. Universal Success Check
      // Instead of checking 'statusCode', we just check if we got a URL.
      // This works regardless of library version.
      if (response.secureUrl != null && response.secureUrl!.isNotEmpty) {
        debugPrint('🟢 [Cloudinary] Success! URL: ${response.secureUrl}');
        return response.secureUrl;
      } else {
        debugPrint('🔴 [Cloudinary] Upload Failed. URL is null.');
        return null;
      }
    } on CloudinaryException catch (e) {
      debugPrint('🔴 [Cloudinary] API Error: ${e.message}');
      return null;
    } catch (e) {
      debugPrint('🔴 [Cloudinary] Unexpected Exception: $e');
      return null;
    }
  }

  /// Helper to compress image
  static Future<File?> _compressImage(File file) async {
    try {
      final cacheDir = await getTemporaryDirectory();
      final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      final outputPath = '${cacheDir.path}/$fileName';

      // compressAndGetFile returns String? path
      final compressedPath = await FlutterImageCompress.compressAndGetFile(
        file.absolute.path,
        outputPath,
        quality: 85,
        minHeight: 1080,
        minWidth: 1080,
        format: CompressFormat.jpeg,
      );

      if (compressedPath == null) {
        debugPrint('🔴 [Compression] Returned null - file may be too small');
        return file;
      }

      return File(compressedPath! as String);
    } catch (e) {
      debugPrint('🔴 [Compression Exception]: $e');
      return null;
    }
  }

  // Helper to get temp directory
  static Future<Directory> getTemporaryDirectory() async {
    return Directory.systemTemp.createTemp('cloudinary_upload_');
  }
}

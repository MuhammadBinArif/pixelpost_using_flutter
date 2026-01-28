import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

class CloudinaryService {
  static const String cloudName = 'dqvgt4mpm'; // Change to your cloud name
  static const String uploadPreset =
      'pixelpost_preset'; // Change to your preset
  static const String baseFolder = 'pixelpost_articles';

  /// THIS IS THE METHOD - Make sure this name matches exactly
  static Future<String?> uploadArticleCover(File imageFile) async {
    try {
      debugPrint('🟢 [Cloudinary] Starting upload...');

      // 1. Compress Image first
      final compressedFile = await _compressImage(imageFile);
      final fileToUpload = compressedFile ?? imageFile;

      debugPrint('🟢 [Cloudinary] Uploading to cloud...');

      // 2. Upload to Cloudinary
      final cloudinary = CloudinaryPublic(
        cloudName,
        uploadPreset,
        cache: false,
      );

      final response = await cloudinary.uploadFile(
        CloudinaryFile.fromFile(
          fileToUpload.path,
          resourceType: CloudinaryResourceType.Image,
          folder: baseFolder,
        ),
      );

      debugPrint('🟢 [Cloudinary] Success! URL: ${response.secureUrl}');
      return response.secureUrl;
    } on CloudinaryException catch (e) {
      debugPrint('🔴 [Cloudinary] Error: ${e.message}');
      return null;
    } catch (e) {
      debugPrint('🔴 [Cloudinary] Unexpected Error: $e');
      return null;
    }
  }

  /// Helper method to compress image
  static Future<File?> _compressImage(File file) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final targetPath = path.join(
        tempDir.path,
        'compressed_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );

      final result = await FlutterImageCompress.compressAndGetFile(
        file.path,
        targetPath,
        quality: 85,
        minWidth: 1200,
        minHeight: 1200,
        format: CompressFormat.jpeg,
      );

      return result != null ? File(result.path) : null;
    } catch (e) {
      debugPrint('🔴 [Compression Error]: $e');
      return null;
    }
  }
}

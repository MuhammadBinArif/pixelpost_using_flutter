import 'dart:io';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:cloudinary_public/src/cloudinary_storage.dart';

class CloudinaryService {
  // REPLACE THESE WITH YOUR CLOUDINARY CREDENTIALS
  // You can find these in Cloudinary Dashboard -> Settings
  static const String cloudName = 'dqvgt4mpm'; // e.g., 'dp5k3d2j'
  static const String uploadPreset =
      'pixelpost_preset'; // e.g., 'pixelpost_preset'

  /// Compresses Image and Uploads to Cloudinary
  /// Returns: Image URL (String) or Null if failed
  static Future<String?> uploadArticleCover(File imageFile) async {
    try {
      print('🟢 [Cloudinary] Starting Compression...');

      // 1. Compress the Image
      final compressedFile = await _compressImage(imageFile);

      // 2. Upload to Cloudinary
      print('🟢 [Cloudinary] Uploading...');

      final response = await CloudinaryPublic.upload(
        file: compressedFile.path,
        resourceType: CloudinaryResourceType.image,
        cloudName:
            'pixelpost_articles/${DateTime.now().millisecondsSinceEpoch}',
        uploadPreset: uploadPreset, // Uses the preset we created
      );

      if (response.isSuccessful) {
        print('🟢 [Cloudinary] Success! URL: ${response.secureUrl}');
        return response.secureUrl;
      } else {
        print('🔴 [Cloudinary] Upload Failed: ${response.error}');
        return null;
      }
    } catch (e) {
      print('🔴 [Cloudinary] Exception: $e');
      return null;
    }
  }

  /// Helper to compress image
  static Future<File> _compressImage(File file) async {
    final inputImage = XFile.fromData(
      await file.readAsBytes(),
      name: file.path.split('/').last,
    );

    final compressor = FlutterImageCompress();

    // Compress to JPEG, Quality 80%, Max Width 1080p (Good balance for web)
    final compressedImage = await compressor.compressWithFile(
      inputImage.path,
      quality: 80,
      minHeight: 1080,
      minWidth: 1080,
      format: CompressFormat.jpeg,
    );

    return File(compressedImage!.path);
  }
}

// lib/utils/image_helper.dart
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:pixelpost_using_flutter/utils/logger.dart';

class ImageHelper {
  static final ImagePicker _picker = ImagePicker();

  /// Request all required permissions upfront
  static Future<bool> requestPermissions() async {
    try {
      AppLogger.d('🔐 Requesting camera and photos permissions...');

      // Request camera permission
      final cameraStatus = await Permission.camera.request();

      // Request photos permission (iOS) / storage (Android)
      final photosStatus = await Permission.photos.request();

      // For Android 13+, use photos permission
      // For Android 12 and below, use storage permission
      if (Platform.isAndroid) {
        final storageStatus = await Permission.storage.request();

        // Android 13+ (API 33+)
        if (await Permission.photos.isGranted) {
          AppLogger.i('✅ Photos permission granted (Android 13+)');
          return true;
        }

        // Android 12 and below
        if (storageStatus.isGranted) {
          AppLogger.i('✅ Storage permission granted (Android 12-)');
          return true;
        }
      }

      // iOS only needs photos permission
      if (Platform.isIOS && photosStatus.isGranted) {
        AppLogger.i('✅ Photos permission granted (iOS)');
        return true;
      }

      if (cameraStatus.isGranted) {
        AppLogger.i('✅ Camera permission granted');
        return true;
      }

      AppLogger.w('⚠️ Permission denied');
      return false;
    } catch (e, stackTrace) {
      AppLogger.e('❌ Permission request error', e, stackTrace);
      return false;
    }
  }

  /// Check if permissions are permanently denied
  static Future<bool> isPermissionPermanentlyDenied() async {
    try {
      final cameraDenied = await Permission.camera.isPermanentlyDenied;
      final photosDenied = await Permission.photos.isPermanentlyDenied;
      final storageDenied = await Permission.storage.isPermanentlyDenied;

      final isDenied = cameraDenied || photosDenied || storageDenied;

      if (isDenied) {
        AppLogger.w('⚠️ Permission permanently denied');
      }

      return isDenied;
    } catch (e, stackTrace) {
      AppLogger.e('❌ Error checking permanent denial', e, stackTrace);
      return false;
    }
  }

  /// Open app settings for manual permission enable
  static Future<void> openAppSettings() async {
    try {
      AppLogger.d('🔧 Opening app settings...');
      await openAppSettings();
      AppLogger.i('✅ App settings opened');
    } catch (e, stackTrace) {
      AppLogger.e('❌ Failed to open app settings', e, stackTrace);
    }
  }

  static Future<File?> pickImageFromCamera() async {
    try {
      AppLogger.d('📷 Attempting to pick image from camera...');

      // ✅ Check permission first
      final status = await Permission.camera.request();

      if (status.isDenied) {
        AppLogger.w('⚠️ Camera permission denied');
        return null;
      }

      if (status.isPermanentlyDenied) {
        AppLogger.e('❌ Camera permission permanently denied');
        return null;
      }

      final image = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );

      if (image == null) {
        AppLogger.w('⚠️ No image captured (user cancelled)');
        return null;
      }

      final file = File(image.path);
      if (!await file.exists()) {
        AppLogger.e('❌ File does not exist: ${image.path}');
        return null;
      }

      AppLogger.i('✅ Camera image picked: ${image.path}');
      return file;
    } catch (e, stackTrace) {
      AppLogger.e('❌ Camera error', e, stackTrace);
      return null;
    }
  }

  static Future<File?> pickImageFromGallery() async {
    try {
      AppLogger.d('🖼️ Attempting to pick image from gallery...');

      // ✅ Request permission first
      PermissionStatus status;

      if (Platform.isAndroid) {
        // Android 13+ (API 33+)
        if (await Permission.photos.isGranted) {
          status = PermissionStatus.granted;
          AppLogger.d('✅ Using photos permission (Android 13+)');
        } else {
          // Android 12 and below - use storage
          status = await Permission.storage.request();
          AppLogger.d('✅ Using storage permission (Android 12-)');
        }
      } else {
        // iOS
        status = await Permission.photos.request();
        AppLogger.d('✅ Using photos permission (iOS)');
      }

      if (status.isDenied) {
        AppLogger.w('⚠️ Gallery permission denied');
        return null;
      }

      if (status.isPermanentlyDenied) {
        AppLogger.e('❌ Gallery permission permanently denied');
        return null;
      }

      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );

      if (pickedFile == null) {
        AppLogger.w('⚠️ No image selected (user cancelled)');
        return null;
      }

      // ✅ Verify file exists
      final file = File(pickedFile.path);
      if (!await file.exists()) {
        AppLogger.e('❌ File does not exist: ${pickedFile.path}');
        return null;
      }

      AppLogger.i('✅ Gallery image picked: ${pickedFile.path}');
      return file;
    } catch (e, stackTrace) {
      AppLogger.e('❌ Gallery error', e, stackTrace);
      return null;
    }
  }
}

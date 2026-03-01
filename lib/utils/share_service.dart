// lib/utils/share_service.dart
import 'package:share_plus/share_plus.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ShareService {
  /// Share article with rich content - ✅ CORRECT FOR v12.0.1
  static Future<ShareResult> shareArticle({
    required BuildContext context, // ✅ Required for share position
    required String title,
    required String author,
    required String articleId,
    String? coverImage,
  }) async {
    try {
      // ✅ Fixed URL (removed extra spaces)
      final shareText =
          '''
📖 $title

✍️ By: $author

🔗 Read more: https://pixelpost.app/article/$articleId
      ''';

      debugPrint('🔍 [SHARE] Starting share...');
      debugPrint('🔍 [SHARE] Article: $title');

      // ✅ Get share position for iOS iPad (optional but recommended)
      final Rect? sharePosition = _getSharePosition(context);

      // ✅ v12.0.1 API: Use ShareParams object
      final params = ShareParams(
        text: shareText,
        subject: title,
        sharePositionOrigin: sharePosition,
      );

      // ✅ v12.0.1 API: Use SharePlus.instance.share()
      final result = await SharePlus.instance.share(params);

      debugPrint('📤 [SHARE] Result: ${result.status}');

      // ✅ Track share count if successful
      if (result.status == ShareResultStatus.success) {
        await _trackShare(articleId);
      }

      return result;
    } catch (e, stackTrace) {
      debugPrint('❌ [SHARE] ERROR: $e');
      debugPrint('❌ [SHARE] Stack: $stackTrace');
      rethrow;
    }
  }

  /// Share just a link - ✅ CORRECT FOR v12.0.1
  static Future<ShareResult> shareLink({
    required BuildContext context,
    required String url,
    String? subject,
  }) async {
    try {
      final params = ShareParams(
        text: url,
        subject: subject,
        sharePositionOrigin: _getSharePosition(context),
      );

      return await SharePlus.instance.share(params);
    } catch (e, stackTrace) {
      debugPrint('❌ [SHARE LINK] ERROR: $e');
      debugPrint('❌ [SHARE LINK] Stack: $stackTrace');
      rethrow;
    }
  }

  /// Share with files (images, etc.) - ✅ CORRECT FOR v12.0.1
  static Future<ShareResult> shareWithFiles({
    required BuildContext context,
    required String text,
    required List<String> filePaths,
    String? subject,
  }) async {
    try {
      // ✅ Convert file paths to XFile objects
      final xFiles = filePaths.map((path) => XFile(path)).toList();

      // ✅ v12.0.1 API: Use ShareParams with files property
      final params = ShareParams(
        text: text,
        subject: subject,
        files: xFiles,
        sharePositionOrigin: _getSharePosition(context),
      );

      // ✅ v12.0.1 API: Use SharePlus.instance.share()
      return await SharePlus.instance.share(params);
    } catch (e, stackTrace) {
      debugPrint('❌ [SHARE FILES] ERROR: $e');
      debugPrint('❌ [SHARE FILES] Stack: $stackTrace');
      rethrow;
    }
  }

  /// Get share position for iOS iPad - ✅ HELPER
  static Rect? _getSharePosition(BuildContext context) {
    try {
      final renderBox = context.findRenderObject() as RenderBox?;
      if (renderBox != null) {
        return renderBox.localToGlobal(Offset.zero) & renderBox.size;
      }
    } catch (e) {
      debugPrint('⚠️ [SHARE] Could not get share position: $e');
    }
    return null;
  }

  /// Track share count in Firestore - ✅ HELPER
  static Future<void> _trackShare(String articleId) async {
    try {
      await FirebaseFirestore.instance
          .collection('articles')
          .doc(articleId)
          .update({'shareCount': FieldValue.increment(1)});
      debugPrint('✅ [SHARE] Share count incremented');
    } catch (e) {
      debugPrint('❌ [SHARE] Failed to track share: $e');
    }
  }
}

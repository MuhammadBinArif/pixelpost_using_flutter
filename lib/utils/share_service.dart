// lib/utils/share_service.dart
import 'package:share_plus/share_plus.dart';
import 'package:flutter/foundation.dart';

class ShareService {
  /// Share article with rich content
  static Future<ShareResult> shareArticle({
    required String title,
    required String author,
    required String articleId,
    required String coverImage,
  }) async {
    final shareText =
        '''
📖 $title

✍️ By: $author

🔗 Read more: https://pixelpost.app/article/$articleId
    ''';

    final result = await Share.share(shareText, subject: title);

    debugPrint('📤 Share result: ${result.status}');
    return result;
  }

  /// Share just a link
  static Future<ShareResult> shareLink(String url, {String? subject}) async {
    return await Share.share(url, subject: subject);
  }

  /// Share with files (images, etc.)
  static Future<ShareResult> shareWithFiles({
    required String text,
    required List<String> filePaths,
    String? subject,
  }) async {
    return await Share.shareXFiles(
      filePaths.map((path) => XFile(path)).toList(),
      text: text,
      subject: subject,
    );
  }
}

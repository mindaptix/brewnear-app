import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../models/models.dart';

class ShareHelper {
  static Future<void> sharePost({
    required PostItem post,
    required String authorName,
  }) async {
    final link = 'https://brewnear.app/posts/${post.id}';
    final caption = post.text.trim();
    final message = caption.isNotEmpty
        ? '$authorName on BrewNear:\n"$caption"\n\n$link'
        : 'Check out $authorName\'s post on BrewNear:\n$link';

    try {
      await SharePlus.instance.share(
        ShareParams(
          text: message,
          subject: '$authorName on BrewNear',
        ),
      );
    } catch (e, st) {
      debugPrint('ShareHelper.sharePost error: $e\n$st');
      await Clipboard.setData(ClipboardData(text: message));
    }
  }

  static Future<void> shareProfile({
    required Person person,
  }) async {
    final link = 'https://brewnear.app/u/${person.id}';
    final message =
        'Connect with ${person.name} (${person.role} at ${person.co}) on BrewNear:\n$link';

    try {
      await SharePlus.instance.share(
        ShareParams(
          text: message,
          subject: '${person.name} on BrewNear',
        ),
      );
    } catch (e, st) {
      debugPrint('ShareHelper.shareProfile error: $e\n$st');
      await Clipboard.setData(ClipboardData(text: message));
    }
  }
}

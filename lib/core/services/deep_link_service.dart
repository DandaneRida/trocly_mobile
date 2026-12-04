import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../router/app_router.dart';

/// Gestionnaire de Deep Links (`trocly://listing/<id>`, `https://trocly.ma/listing/<id>`).
class DeepLinkService {
  DeepLinkService._();
  static StreamSubscription<Uri>? _sub;

  static Future<void> init() async {
    if (kIsWeb) return;
    try {
      final appLinks = AppLinks();
      final initial = await appLinks.getInitialLink();
      if (initial != null) {
        _handleUri(initial);
      }
      _sub?.cancel();
      _sub = appLinks.uriLinkStream.listen(
        _handleUri,
        onError: (_) {},
      );
    } catch (e) {
      debugPrint('DeepLinkService init skipped: $e');
    }
  }

  static void _handleUri(Uri uri) {
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    // trocly://listing/<id> -> host == 'listing', segments == ['<id>']
    if (uri.host == 'listing' && segments.isNotEmpty) {
      Get.toNamed('/listing/${segments.first}');
      return;
    }
    // https://trocly.ma/listing/<id> -> segments == ['listing', '<id>']
    if (segments.length >= 2 && segments[0] == 'listing') {
      Get.toNamed('/listing/${segments[1]}');
      return;
    }
    if (uri.host == 'cycles' || (segments.isNotEmpty && segments[0] == 'cycles')) {
      Get.toNamed(AppRouter.cycles);
      return;
    }
    if (uri.host == 'chat' && segments.isNotEmpty) {
      Get.toNamed('/chat/${segments.first}');
    }
  }
}

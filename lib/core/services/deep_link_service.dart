import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../controllers/auth_controller.dart';
import '../i18n/app_translations.dart';
import '../router/app_router.dart';
import 'referral_service.dart';

/// Deep-link router for custom scheme (`trocly://...`) and universal links (`https://trocly.ma/...`).
///
/// Validates resource identifiers strictly against RFC 4122 UUID format before
/// navigating and enforces authentication on private routes (`/chat`, `/cycles`).
class DeepLinkService {
  DeepLinkService._();
  static StreamSubscription<Uri>? _sub;
  static final RegExp _uuidRe = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  static bool _isValidUuid(String raw) => _uuidRe.hasMatch(raw.trim());

  static void _navigateAuthProtected(String route) {
    if (Get.isRegistered<AuthController>()) {
      final auth = Get.find<AuthController>();
      if (auth.authToken.value.isEmpty) {
        auth.setPendingRedirect(route);
        Get.toNamed(AppRouter.login);
        return;
      }
    }
    Get.toNamed(route);
  }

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
    final refParam = uri.queryParameters['ref']?.trim();
    if (refParam != null && refParam.isNotEmpty) {
      ReferralService.savePendingReferral(refParam);
      Get.snackbar(
        ArabicContentHelper.isArabic ? 'دعوة تروكلي' : 'Invitation Trocly',
        ArabicContentHelper.isArabic
            ? 'تم حفظ رمز الدعوة $refParam'
            : 'Code d’invitation $refParam enregistré !',
      );
      return;
    }

    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    // trocly://invite/<code> -> host == 'invite', segments == ['<code>']
    if (uri.host == 'invite' && segments.isNotEmpty) {
      final code = segments.first;
      ReferralService.savePendingReferral(code);
      Get.snackbar(
        ArabicContentHelper.isArabic ? 'دعوة تروكلي' : 'Invitation Trocly',
        ArabicContentHelper.isArabic
            ? 'تم حفظ رمز الدعوة $code'
            : 'Code d’invitation $code enregistré !',
      );
      return;
    }
    // trocly://listing/<id> -> host == 'listing', segments == ['<id>']
    if (uri.host == 'listing' && segments.isNotEmpty) {
      final id = segments.first.trim();
      if (_isValidUuid(id)) Get.toNamed('/listing/$id');
      return;
    }
    // https://trocly.ma/listing/<id> -> segments == ['listing', '<id>']
    if (segments.length >= 2 && segments[0] == 'listing') {
      final id = segments[1].trim();
      if (_isValidUuid(id)) Get.toNamed('/listing/$id');
      return;
    }
    if (uri.host == 'cycles' || (segments.isNotEmpty && segments[0] == 'cycles')) {
      _navigateAuthProtected(AppRouter.cycles);
      return;
    }
    if (uri.host == 'chat' && segments.isNotEmpty) {
      final id = segments.first.trim();
      if (_isValidUuid(id)) _navigateAuthProtected('/chat/$id');
    }
  }
}

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../controllers/notifications_controller.dart';

/// Non-blocking Firebase Cloud Messaging (FCM v1) integration for Android and iOS.
///
/// Registers the device push token with `trocly_api` and ensures notification stream
/// listeners are bound at most once across login/logout lifecycles.
class FcmService {
  static bool _initialized = false;
  static bool _listenersRegistered = false;

  static Future<void> initAndSyncToken() async {
    if (kIsWeb) return;
    try {
      if (!_initialized) {
        await Firebase.initializeApp();
        _initialized = true;
      }

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      final isIos = defaultTargetPlatform == TargetPlatform.iOS;
      final platform = isIos ? 'ios' : 'android';

      final token = await messaging.getToken();
      if (token != null &&
          token.isNotEmpty &&
          Get.isRegistered<NotificationsController>()) {
        await Get.find<NotificationsController>()
            .registerDeviceToken(token, platform: platform);
      }

      if (!_listenersRegistered) {
        _listenersRegistered = true;
        messaging.onTokenRefresh.listen((newToken) {
          if (Get.isRegistered<NotificationsController>()) {
            Get.find<NotificationsController>()
                .registerDeviceToken(newToken, platform: platform);
          }
        });

        FirebaseMessaging.onMessage.listen((RemoteMessage msg) {
          final notif = msg.notification;
          if (notif != null && (notif.title != null || notif.body != null)) {
            Get.snackbar(
              notif.title ?? 'Trocly',
              notif.body ?? '',
            );
            if (Get.isRegistered<NotificationsController>()) {
              Get.find<NotificationsController>().fetchUnreadCount();
            }
          }
        });

        FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage msg) {
          _navigateFromNotification(msg.data);
        });

        final initialMsg = await messaging.getInitialMessage();
        if (initialMsg != null) {
          _navigateFromNotification(initialMsg.data);
        }
      }
    } catch (e) {
      debugPrint('FCM init skipped or unavailable: $e');
    }
  }

  static void _navigateFromNotification(Map<String, dynamic> data) {
    final offerId = data['offerId']?.toString();
    final listingId = data['listingId']?.toString();
    final type = data['type']?.toString();
    if (offerId != null && offerId.isNotEmpty) {
      Get.toNamed('/chat/$offerId');
    } else if (listingId != null && listingId.isNotEmpty) {
      Get.toNamed('/listing/$listingId');
    } else if (type == 'cycle') {
      Get.toNamed('/cycles');
    } else {
      Get.toNamed('/notifications');
    }
  }
}

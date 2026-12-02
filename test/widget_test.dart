import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:trocly_mobile/controllers/auth_controller.dart';
import 'package:trocly_mobile/controllers/chat_controller.dart';
import 'package:trocly_mobile/controllers/favorites_controller.dart';
import 'package:trocly_mobile/controllers/listings_controller.dart';
import 'package:trocly_mobile/controllers/meeting_controller.dart';
import 'package:trocly_mobile/controllers/notifications_controller.dart';
import 'package:trocly_mobile/controllers/offers_controller.dart';
import 'package:trocly_mobile/controllers/reviews_controller.dart';
import 'package:trocly_mobile/core/i18n/app_translations.dart';
import 'package:trocly_mobile/main.dart';

void main() {
  testWidgets('TroclyApp smoke test', (WidgetTester tester) async {
    Get.testMode = true;
    Get.reset();
    Get.put<LocaleController>(LocaleController(), permanent: true);
    Get.put<AuthController>(AuthController(), permanent: true);
    Get.put<ListingsController>(ListingsController(), permanent: true);
    Get.put<OffersController>(OffersController(), permanent: true);
    Get.put<ChatController>(ChatController(), permanent: true);
    Get.put<MeetingController>(MeetingController(), permanent: true);
    Get.put<ReviewsController>(ReviewsController(), permanent: true);
    Get.put<NotificationsController>(NotificationsController(), permanent: true);
    Get.put<FavoritesController>(FavoritesController(), permanent: true);

    await tester.pumpWidget(const TroclyApp());
    await tester.pump();
    expect(find.byType(GetMaterialApp), findsOneWidget);
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}

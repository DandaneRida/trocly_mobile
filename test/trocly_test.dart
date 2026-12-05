import 'package:flutter/material.dart';

import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trocly_mobile/controllers/auth_controller.dart';
import 'package:trocly_mobile/controllers/chat_controller.dart';
import 'package:trocly_mobile/controllers/cycles_controller.dart';
import 'package:trocly_mobile/controllers/favorites_controller.dart';
import 'package:trocly_mobile/controllers/listings_controller.dart';
import 'package:trocly_mobile/controllers/reviews_controller.dart';
import 'package:trocly_mobile/controllers/meeting_controller.dart';
import 'package:trocly_mobile/controllers/offers_controller.dart';
import 'package:trocly_mobile/core/i18n/app_translations.dart';
import 'package:trocly_mobile/core/services/google_auth_gateway.dart';
import 'package:trocly_mobile/core/theme/app_colors.dart';
import 'package:trocly_mobile/core/theme/app_theme.dart';
import 'package:trocly_mobile/core/widgets/google_sign_in_sheet.dart';
import 'package:trocly_mobile/core/widgets/offline_banner.dart';
import 'package:trocly_mobile/core/widgets/primary_button.dart';
import 'package:trocly_mobile/core/widgets/skeleton_loader.dart';
import 'package:trocly_mobile/core/widgets/state_page.dart';
import 'package:trocly_mobile/features/feed/presentation/screens/listing_detail_screen.dart';
import 'package:trocly_mobile/features/feed/presentation/screens/search_screen.dart';
import 'package:trocly_mobile/features/feed/presentation/screens/splash_screen.dart';
import 'package:trocly_mobile/features/listings/presentation/screens/create_listing_screen.dart';
import 'package:trocly_mobile/features/profile/presentation/screens/profile_screen.dart';
import 'package:trocly_mobile/features/meeting/presentation/screens/qr_screen.dart';
import 'package:trocly_mobile/features/offers/presentation/screens/chat_screen.dart';
import 'package:trocly_mobile/features/offers/presentation/screens/messages_inbox_screen.dart';
import 'package:trocly_mobile/features/offers/presentation/screens/propose_offer_screen.dart';

double _contrastRatio(Color foreground, Color background) {
  final luminance = [
    foreground.computeLuminance(),
    background.computeLuminance(),
  ]..sort((a, b) => b.compareTo(a));
  return (luminance[0] + 0.05) / (luminance[1] + 0.05);
}

void main() {
  setUp(() {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    Get.reset();
  });

  group('Unit Tests — Models & AuthController', () {
    testWidgets('core theme text colors meet WCAG AA contrast', (tester) async {
      final lightRatios = <double>[];
      final darkRatios = <double>[];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (lightContext) {
              lightRatios.addAll([
                _contrastRatio(
                  AppColors.inkOf(lightContext),
                  AppColors.surfaceOf(lightContext),
                ),
                _contrastRatio(
                  AppColors.subTextOf(lightContext),
                  AppColors.bgOf(lightContext),
                ),
                _contrastRatio(
                  AppColors.accentTextOf(lightContext),
                  AppColors.surfaceOf(lightContext),
                ),
                _contrastRatio(
                  AppColors.accentTextOf(lightContext),
                  AppColors.accentLight,
                ),
                _contrastRatio(AppColors.onAccent, AppColors.accent),
                _contrastRatio(AppColors.ink, AppColors.bannerEnd),
              ]);
              return Theme(
                data: AppTheme.dark,
                child: Builder(
                  builder: (darkContext) {
                    darkRatios.addAll([
                      _contrastRatio(
                        AppColors.inkOf(darkContext),
                        AppColors.surfaceOf(darkContext),
                      ),
                      _contrastRatio(
                        AppColors.subTextOf(darkContext),
                        AppColors.bgOf(darkContext),
                      ),
                      _contrastRatio(
                        AppColors.accentTextOf(darkContext),
                        AppColors.surfaceOf(darkContext),
                      ),
                      _contrastRatio(AppColors.onAccent, AppColors.accent),
                    ]);
                    return const SizedBox.shrink();
                  },
                ),
              );
            },
          ),
        ),
      );

      expect(lightRatios, everyElement(greaterThanOrEqualTo(4.5)));
      expect(darkRatios, everyElement(greaterThanOrEqualTo(4.5)));
    });

    test(
      'theme preference defaults to system and saves explicit choices',
      () async {
        final themeCtrl = ThemeController();
        await themeCtrl.loadSavedTheme();
        expect(themeCtrl.mode.value, ThemeMode.system);

        await themeCtrl.setMode(ThemeMode.light);
        expect(themeCtrl.mode.value, ThemeMode.light);

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('trocly_theme_mode'), 'light');
      },
    );

    test('theme preference migrates the existing dark-mode setting', () async {
      SharedPreferences.setMockInitialValues({'trocly_dark_mode': true});
      final themeCtrl = ThemeController();

      await themeCtrl.loadSavedTheme();

      expect(themeCtrl.mode.value, ThemeMode.dark);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('trocly_theme_mode'), 'dark');
    });

    test('formatPhone normalizes Moroccan phone numbers to +212 format', () {
      final auth = AuthController();
      expect(auth.formatPhone('0612345678'), '+212612345678');
      expect(auth.formatPhone('612345678'), '+212612345678');
      expect(auth.formatPhone('+212 6 12 34 56 78'), '+212612345678');
    });

    test('ListingModel parses attributes, wishes, userId and photo URLs', () {
      final model = ListingModel.fromJson({
        'id': 'l-1',
        'title': 'VTT Rockrider',
        'description': 'Très bon état',
        'category': 'Sport',
        'condition': 'tres_bon',
        'estimatedValue': 0,
        'city': {'id': 1, 'name': 'Meknès'},
        'photos': ['/uploads/bike.jpg'],
        'status': 'active',
        'user': {'id': 'user-42', 'displayName': 'Yassine'},
        'attributes': {
          'wishes': ['Console', 'Appareil photo'],
          'marque': 'Btwin',
        },
      });

      expect(model.userId, 'user-42');
      expect(model.userName, 'Yassine');
      expect(model.wishSummary, 'Console, Appareil photo');
      expect(model.photos.first.endsWith('/uploads/bike.jpg'), isTrue);
    });

    test('MeetingModel tracks cross double-scan state accurately', () {
      final meeting = MeetingModel.fromJson({
        'id': 'm-1',
        'offerId': 'o-1',
        'initiator': {'id': 'u1', 'displayName': 'Yassine'},
        'responder': {'id': 'u2', 'displayName': 'Salma'},
        'proposedLocation': 'Place El Hedim',
        'scheduledAt': '2026-11-25T15:00:00Z',
        'expiresAt': '2026-11-25T17:00:00Z',
        'status': 'accepted',
        'qrPayloadInitiator': 'qr-u1',
        'qrPayloadResponder': 'qr-u2',
        'initiatorScannedAt': '2026-11-25T15:05:00Z',
        'responderScannedAt': null,
      });

      expect(meeting.isInitiator('u1'), isTrue);
      expect(meeting.partnerName('u1'), 'Salma');
      expect(meeting.myQrPayload('u1'), 'qr-u1');
      expect(meeting.iScannedPartner('u1'), isTrue);
      expect(meeting.partnerScannedMe('u1'), isFalse);
      expect(meeting.partnerScannedMe('u2'), isTrue);
    });
  });

  group('Widget Tests — Business Rules & Wireframe Compliance', () {
    testWidgets('ListingDetailScreen hides Proposer un troc on own listing', (
      WidgetTester tester,
    ) async {
      final auth = Get.put(AuthController());
      auth.userId.value = 'user-owner';

      final ownListing = ListingModel(
        id: 'l-own',
        title: 'Mon Vélo',
        description: 'Description',
        category: 'Sport',
        condition: 'bon',
        estimatedValue: 0,
        city: 'Meknès',
        photos: const [],
        status: 'active',
        userId: 'user-owner',
        userName: 'Moi',
      );

      await tester.pumpWidget(
        GetMaterialApp(
          translations: AppTranslations(),
          locale: const Locale('fr', 'MA'),
          home: const SizedBox.shrink(),
          getPages: [
            GetPage(name: '/detail', page: () => const ListingDetailScreen()),
          ],
        ),
      );

      Get.toNamed('/detail', arguments: ownListing);
      await tester.pumpAndSettle();

      expect(find.text('Modifier l\'annonce'), findsOneWidget);
      expect(find.text('Mes annonces'), findsOneWidget);
      expect(find.text('Proposer un troc'), findsNothing);
      expect(find.text('Signaler cette annonce'), findsNothing);
    });

    testWidgets(
      'ListingDetailScreen keeps text and surfaces readable in dark mode',
      (WidgetTester tester) async {
        final auth = Get.put(AuthController());
        auth.userId.value = 'viewer';

        final listing = ListingModel(
          id: 'l-dark',
          title: 'Vélo vintage',
          description: 'Description bien lisible.',
          category: 'Sport',
          condition: 'bon',
          estimatedValue: 0,
          city: 'Meknès',
          photos: const [],
          status: 'active',
          userId: 'seller',
          userName: 'Salma',
          attributes: const {
            'wishes': ['Livres'],
          },
        );

        await tester.pumpWidget(
          GetMaterialApp(
            theme: AppTheme.dark,
            translations: AppTranslations(),
            locale: const Locale('fr', 'MA'),
            home: const SizedBox.shrink(),
            getPages: [
              GetPage(name: '/detail', page: () => const ListingDetailScreen()),
            ],
          ),
        );

        Get.toNamed('/detail', arguments: listing);
        await tester.pumpAndSettle();

        final titleContext = tester.element(find.text('Vélo vintage'));
        expect(
          DefaultTextStyle.of(titleContext).style.color,
          AppColors.inkOf(titleContext),
        );
        expect(
          tester
              .widget<Text>(find.text('Description bien lisible.'))
              .style
              ?.color,
          AppColors.subTextOf(titleContext),
        );
        expect(
          tester.widget<AppBar>(find.byType(AppBar)).backgroundColor,
          AppColors.bgOf(titleContext),
        );

        final outlinedButton = find.byType(PrimaryButton).first;
        final outlinedContainer = tester.widget<Container>(
          find
              .descendant(of: outlinedButton, matching: find.byType(Container))
              .first,
        );
        expect(
          (outlinedContainer.decoration as BoxDecoration).color,
          AppColors.surfaceOf(titleContext),
        );
      },
    );

    testWidgets(
      'ProposeOfferScreen shows Soulte possible switch and blocks self-listing',
      (WidgetTester tester) async {
        final auth = Get.put(AuthController());
        auth.userId.value = 'user-me';
        Get.put(ListingsController());
        Get.put(OffersController());

        final ownListing = ListingModel(
          id: 'l-own',
          title: 'Mon Objet',
          description: '',
          category: 'Maison',
          condition: 'bon',
          estimatedValue: 0,
          city: 'Meknès',
          photos: const [],
          status: 'active',
          userId: 'user-me',
        );

        await tester.pumpWidget(
          GetMaterialApp(
            translations: AppTranslations(),
            locale: const Locale('fr', 'MA'),
            home: const SizedBox.shrink(),
            getPages: [
              GetPage(name: '/propose', page: () => const ProposeOfferScreen()),
            ],
          ),
        );
        Get.toNamed('/propose', arguments: ownListing);
        await tester.pumpAndSettle();

        expect(
          find.textContaining('vous ne pouvez pas vous proposer un échange'),
          findsOneWidget,
        );
      },
    );

    testWidgets('StatePage renders empty city title and action button', (
      WidgetTester tester,
    ) async {
      bool tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatePage(
              type: StatePageType.emptyCity,
              actionLabel: 'Changer de ville',
              onAction: () => tapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Changer de ville'), findsOneWidget);
      await tester.tap(find.text('Changer de ville'));
      expect(tapped, isTrue);
    });

    testWidgets(
      'Navigating from MessagesInboxScreen to ChatScreen does not throw markNeedsBuild during build',
      (WidgetTester tester) async {
        final auth = Get.put(AuthController());
        auth.authToken.value = 'fake-jwt';
        auth.userId.value = 'user-1';
        final chat = Get.put(ChatController());
        Get.put(OffersController());

        chat.conversations.value = [
          ConversationModel.fromJson({
            'offerId': 'offer-123',
            'otherUser': {'id': 'user-2', 'displayName': 'Salma'},
            'lastMessage': 'Nouvelle proposition d\'échange',
            'status': 'pending',
            'soulte': 1,
            'itemSummary': 'test2 ⇄ gtest',
          }),
        ];

        await tester.pumpWidget(
          GetMaterialApp(
            translations: AppTranslations(),
            locale: const Locale('fr', 'MA'),
            home: const MessagesInboxScreen(),
            getPages: [
              GetPage(name: '/chat/:offerId', page: () => const ChatScreen()),
            ],
          ),
        );
        await tester.pump();

        expect(find.text('Salma'), findsOneWidget);
        expect(find.text('test2 contre gtest'), findsOneWidget);

        await tester.tap(find.text('Salma'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('PROPOSITION ENVOYÉE'), findsOneWidget);
        expect(find.text('Soulte possible'), findsOneWidget);
        expect(find.text('+ 1 DH'), findsNothing);
        expect(find.text('Accepter'), findsNothing);
        expect(find.text('Refuser'), findsNothing);
      },
    );

    testWidgets(
      'QrScreen hides Accepter et générer les QR for the meeting proposer and shows it only for responder',
      (WidgetTester tester) async {
        final auth = Get.put(AuthController());
        final meetings = Get.put(MeetingController());

        final proposedMeeting = MeetingModel.fromJson({
          'id': 'm-prop',
          'offerId': 'o-1',
          'initiator': {'id': 'user-proposer', 'displayName': 'Yassine'},
          'responder': {'id': 'user-responder', 'displayName': 'Salma'},
          'proposedLocation': 'Place El Hedim, Meknès',
          'scheduledAt': '2026-11-25T15:00:00Z',
          'expiresAt': '2026-11-25T17:00:00Z',
          'status': 'proposed',
        });
        meetings.currentMeeting.value = proposedMeeting;

        // Case 1: Logged in as proposer -> button MUST NOT appear
        auth.userId.value = 'user-proposer';
        await tester.pumpWidget(const GetMaterialApp(home: QrScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Accepter et générer les QR'), findsNothing);
        expect(find.text('En attente de Salma'), findsOneWidget);

        // Case 2: Logged in as responder -> button MUST appear
        auth.userId.value = 'user-responder';
        await tester.pumpWidget(const GetMaterialApp(home: QrScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Accepter et générer les QR'), findsOneWidget);
        expect(find.text('Annuler ce rendez-vous'), findsOneWidget);

        // Case 3: Cancelled meeting (e.g. deleted listing) -> shows reason & hides QR/accept
        meetings.currentMeeting.value = MeetingModel.fromJson({
          'id': 'm-canc',
          'offerId': 'o-1',
          'initiator': {'id': 'user-proposer', 'displayName': 'Yassine'},
          'responder': {'id': 'user-responder', 'displayName': 'Salma'},
          'proposedLocation': 'Place El Hedim, Meknès',
          'scheduledAt': '2026-11-25T15:00:00Z',
          'expiresAt': '2026-11-25T17:00:00Z',
          'status': 'cancelled',
          'cancelReason': 'Annonce « Veste » supprimée par son propriétaire',
        });
        await tester.pumpWidget(const GetMaterialApp(home: QrScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Rendez-vous annulé'), findsOneWidget);
        expect(
          find.text('Annonce « Veste » supprimée par son propriétaire'),
          findsOneWidget,
        );
        expect(find.text('Scanner son code'), findsNothing);
      },
    );

    testWidgets(
      'SplashScreen renders without bottom overflow on iPhone SE (375x667)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(375, 667);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        Get.put(AuthController());
        await tester.pumpWidget(const GetMaterialApp(home: SplashScreen()));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Explorer les annonces'), findsOneWidget);
      },
    );

    testWidgets(
      'CreateListingScreen photo step stays readable in dark RTL mode',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(410, 689);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        Get.put(AuthController());
        Get.put(ListingsController());

        const notice =
            'لا نعرض سعراً على Trocly. يتم الاتفاق على المقايضة وأي مبلغ إضافي ضمن العرض.';
        const subtitle =
            'الصور الواضحة في ضوء طبيعي تساعد على تلقي عروض أفضل. يمكنك إضافة حتى 5 صور.';

        await tester.pumpWidget(
          GetMaterialApp(
            theme: AppTheme.dark,
            translations: AppTranslations(),
            locale: const Locale('ar', 'MA'),
            home: const SizedBox.shrink(),
            getPages: [
              GetPage(
                name: '/publish',
                page: () => const Directionality(
                  textDirection: TextDirection.rtl,
                  child: CreateListingScreen(),
                ),
              ),
            ],
          ),
        );

        Get.toNamed('/publish');
        await tester.pumpAndSettle();

        expect(find.text('الخطوة 1 من 4'), findsOneWidget);
        expect(find.text('متابعة'), findsOneWidget);
        final subtitleFinder = find.text(subtitle);
        final subtitleText = tester.widget<Text>(subtitleFinder);
        final context = tester.element(subtitleFinder);
        expect(
          _contrastRatio(subtitleText.style!.color!, AppColors.bgOf(context)),
          greaterThanOrEqualTo(4.5),
        );
        expect(find.text('إضافة'), findsOneWidget);
        expect(find.text('0 / 5'), findsOneWidget);
        final addLabel = tester.widget<Text>(find.text('إضافة'));
        final photoCount = tester.widget<Text>(find.text('0 / 5'));
        expect(
          _contrastRatio(addLabel.style!.color!, AppColors.surfaceOf(context)),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(photoCount.style!.color!, AppColors.surfaceOf(context)),
          greaterThanOrEqualTo(4.5),
        );
        final photoTileFinder = find
            .ancestor(
              of: find.byIcon(Icons.add_a_photo_outlined),
              matching: find.byType(Container),
            )
            .first;
        final photoTile =
            tester.widget<Container>(photoTileFinder).decoration! as BoxDecoration;
        final photoBorder = photoTile.border! as Border;
        expect(
          _contrastRatio(
            photoBorder.top.color,
            AppColors.surfaceOf(context),
          ),
          greaterThanOrEqualTo(3),
        );

        final noticeFinder = find.text(notice);
        final noticeText = tester.widget<Text>(noticeFinder);
        final noticeContainerFinder = find
            .ancestor(of: noticeFinder, matching: find.byType(Container))
            .first;
        final noticeContainer = tester.widget<Container>(
          noticeContainerFinder,
        );
        final noticeBackground =
            (noticeContainer.decoration! as BoxDecoration).color!;

        expect(noticeBackground, AppColors.surfaceOf(context));
        expect(
          _contrastRatio(noticeText.style!.color!, noticeBackground),
          greaterThanOrEqualTo(4.5),
        );

        await tester.tap(find.text('متابعة'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'دراجة جبلية');
        await tester.tap(find.text('متابعة'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('متابعة'));
        await tester.pumpAndSettle();

        expect(find.text('الخطوة 4 من 4'), findsOneWidget);
        expect(find.text('راجع إعلانك'), findsOneWidget);
        expect(
          find.text('سيُرسل إعلانك للمراجعة قبل نشره في Meknès.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'CreateListingScreen pre-fills title, description, wishes in edit mode',
      (WidgetTester tester) async {
        Get.put(AuthController());
        Get.put(ListingsController());

        final existing = ListingModel(
          id: 'l-edit',
          title: 'Veste en cuir',
          description: 'Taille M très propre',
          category: 'Vêtements',
          condition: 'tres_bon',
          estimatedValue: 0,
          city: 'Meknès',
          photos: const [],
          status: 'active',
          userId: 'u-1',
          attributes: const {
            'wishes': ['Casque audio'],
          },
        );

        await tester.pumpWidget(
          GetMaterialApp(
            translations: AppTranslations(),
            locale: const Locale('fr', 'MA'),
            home: const SizedBox.shrink(),
            getPages: [
              GetPage(
                name: '/publish',
                page: () => const CreateListingScreen(),
              ),
            ],
          ),
        );

        Get.toNamed('/publish', arguments: existing);
        await tester.pumpAndSettle();

        // Step 1 -> Step 2 (title)
        await tester.tap(find.text('Continuer'));
        await tester.pumpAndSettle();
        expect(find.text('Veste en cuir'), findsOneWidget);

        // Step 2 -> Step 3 (description + wish)
        await tester.tap(find.text('Continuer'));
        await tester.pumpAndSettle();
        expect(find.text('Taille M très propre'), findsOneWidget);
        expect(find.text('Casque audio'), findsOneWidget);

        // Step 3 -> Step 4 (save button label)
        await tester.tap(find.text('Continuer'));
        await tester.pumpAndSettle();
        expect(find.text('Enregistrer les modifications'), findsOneWidget);
      },
    );

    testWidgets('CreateListingScreen saves and restores a new listing draft', (
      WidgetTester tester,
    ) async {
      final auth = Get.put(AuthController());
      auth.userId.value = 'draft-user';
      Get.put(ListingsController());

      await tester.pumpWidget(
        GetMaterialApp(
          translations: AppTranslations(),
          locale: const Locale('fr', 'MA'),
          home: const SizedBox.shrink(),
          getPages: [
            GetPage(name: '/publish', page: () => const CreateListingScreen()),
          ],
        ),
      );

      Get.toNamed('/publish');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Lampe vintage');
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).first,
        'Très bon état, fonctionne.',
      );
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      final prefs = await SharedPreferences.getInstance();
      final savedDraft = prefs.getString('trocly_listing_draft_draft-user');
      expect(savedDraft, contains('Lampe vintage'));
      expect(savedDraft, contains('"step":3'));

      Get.back();
      await tester.pumpAndSettle();
      Get.toNamed('/publish');
      await tester.pumpAndSettle();

      final descriptionField = tester.widget<TextField>(
        find.byType(TextField).first,
      );
      expect(descriptionField.controller!.text, 'Très bon état, fonctionne.');
      expect(find.text('Étape 3/4'), findsOneWidget);
    });

    testWidgets(
      'Phase 1 & 2 — Favorites toggle, Shimmer Skeleton, and Bilingual FR/AR RTL switch work cleanly',
      (WidgetTester tester) async {
        Get.put(AuthController());
        final favs = Get.put(FavoritesController());
        final localeCtrl = Get.put(LocaleController());

        final sample = ListingModel(
          id: 'fav-1',
          title: 'Appareil Canon',
          description: '',
          category: 'Électronique',
          condition: 'bon',
          estimatedValue: 0,
          city: 'Meknès',
          photos: const [],
          status: 'active',
          userId: 'u-2',
        );

        expect(favs.isFavorite('fav-1'), isFalse);
        await favs.toggleFavorite(sample);
        expect(favs.isFavorite('fav-1'), isTrue);

        // 1. Verify Shimmer skeleton renders cleanly without overflow
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SizedBox(height: 220, child: ListingGridSkeleton(count: 2)),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byType(ShimmerBox), findsWidgets);
        await tester.pumpWidget(const SizedBox.shrink());

        // 2. Verify Bilingual FR/AR translation & automatic RTL switch
        await tester.pumpWidget(
          GetMaterialApp(
            translations: AppTranslations(),
            locale: const Locale('fr', 'MA'),
            fallbackLocale: const Locale('fr', 'MA'),
            home: Builder(
              builder: (_) =>
                  Scaffold(body: Center(child: Text('nav_home'.tr))),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Accueil'), findsOneWidget);

        await localeCtrl.toggleLanguage();
        await tester.pumpAndSettle();
        expect(localeCtrl.isArabic.value, isTrue);
        expect(find.text('الرئيسية'), findsOneWidget);
        expect(
          Directionality.of(tester.element(find.text('الرئيسية'))),
          TextDirection.rtl,
        );
      },
    );

    testWidgets(
      'ProfileScreen renders authenticated profile without GetX Obx error',
      (WidgetTester tester) async {
        final auth = Get.put(AuthController());
        auth.authToken.value = 'test-jwt';
        auth.userName.value = 'Lhassan Oubihi';
        Get.put(ListingsController());
        Get.put(ReviewsController());
        Get.put(MeetingController());
        Get.put(FavoritesController());
        final localeCtrl = Get.put(LocaleController());
        final themeCtrl = Get.put(ThemeController(), permanent: true);

        await tester.pumpWidget(
          GetMaterialApp(
            translations: AppTranslations(),
            locale: const Locale('fr', 'MA'),
            home: const ProfileScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Scroll down to expose all bottom menu tiles (Favorites, Langue, Admin)
        await tester.drag(find.byType(ListView), const Offset(0, -500));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Langue : العربية (RTL)'), findsOneWidget);

        await tester.drag(find.byType(ListView), const Offset(0, -300));
        await tester.pumpAndSettle();
        expect(find.text('Apparence : Système'), findsOneWidget);

        await tester.tap(find.text('Apparence : Système'));
        await tester.pumpAndSettle();
        expect(find.text('Système'), findsOneWidget);
        expect(find.text('Clair'), findsOneWidget);
        expect(find.text('Sombre'), findsOneWidget);

        await tester.tap(find.text('Sombre'));
        await tester.pumpAndSettle();
        expect(themeCtrl.mode.value, ThemeMode.dark);
        expect(find.text('Apparence : Sombre'), findsOneWidget);

        await localeCtrl.toggleLanguage();
        await tester.pumpAndSettle();
        expect(find.text('المظهر: داكن'), findsOneWidget);

        await tester.tap(find.text('المظهر: داكن'));
        await tester.pumpAndSettle();
        expect(find.text('حسب إعدادات الجهاز'), findsOneWidget);
        expect(find.text('فاتح'), findsOneWidget);
        expect(find.text('داكن'), findsOneWidget);

        await localeCtrl.toggleLanguage();
        await tester.pumpAndSettle();
      },
    );

    test('ChatController.formatPreviewText and FR/AR report translations work cleanly', () {
      expect(
        ChatController.formatPreviewText('[PHOTO:https://cdn.trocly.ma/a.jpg]'),
        '📷 Photo',
      );
      expect(
        ChatController.formatPreviewText('[LIEU:Gare Casa-Voyageurs]'),
        '📍 Gare Casa-Voyageurs',
      );
      expect(
        ChatController.formatPreviewText('Salam, disponible ?'),
        'Salam, disponible ?',
      );

      final keys = AppTranslations().keys;
      expect(keys['fr_MA']?['report_confidential'], isNotEmpty);
      expect(keys['ar_MA']?['report_confidential'], isNotEmpty);
      expect(keys['ar_MA']?['report_reason_fraud'], isNotEmpty);
      expect(keys['fr_MA']?['theme_system'], 'Système');
      expect(keys['ar_MA']?['theme_system'], 'حسب إعدادات الجهاز');
    });

    testWidgets(
      'QrScreen shows verified swap certificate when status is validated',
      (WidgetTester tester) async {
        final auth = Get.put(AuthController());
        auth.userId.value = 'user-1';
        auth.userName.value = 'Lhassan';
        final meetings = Get.put(MeetingController());
        meetings.currentMeeting.value = MeetingModel.fromJson({
          'id': 'm-valid-cert-1234',
          'offerId': 'o-1',
          'initiator': {'id': 'user-1', 'displayName': 'Lhassan'},
          'responder': {'id': 'user-2', 'displayName': 'Salma'},
          'proposedLocation': 'Place El Hedim, Meknès',
          'scheduledAt': '2026-12-03T15:00:00Z',
          'expiresAt': '2026-12-03T17:00:00Z',
          'status': 'validated',
          'qrPayloadInitiator': 'qr-a',
          'qrPayloadResponder': 'qr-b',
          'initiatorScannedAt': '2026-12-03T15:05:00Z',
          'responderScannedAt': '2026-12-03T15:06:00Z',
        });

        await tester.pumpWidget(const GetMaterialApp(home: QrScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Certificat d\'échange vérifié ✓'), findsOneWidget);
        expect(find.text('Partager le certificat'), findsOneWidget);
        expect(find.text('Image PNG'), findsOneWidget);
      },
    );

    testWidgets(
      'ProposeOfferScreen updates Fairness Meter without displaying prices',
      (WidgetTester tester) async {
        final auth = Get.put(AuthController());
        auth.userId.value = 'user-me';
        final listings = Get.put(ListingsController());
        Get.put(OffersController());

        final target = ListingModel(
          id: 'other-cam',
          title: 'Appareil Photo',
          description: '',
          category: 'Électronique',
          condition: 'tres_bon',
          estimatedValue: 500,
          city: 'Fès',
          photos: const [],
          status: 'active',
          userId: 'user-other',
        );

        await tester.pumpWidget(
          GetMaterialApp(
            home: const SizedBox.shrink(),
            getPages: [
              GetPage(name: '/propose', page: () => const ProposeOfferScreen()),
            ],
          ),
        );
        Get.toNamed('/propose', arguments: target);
        await tester.pumpAndSettle();

        // Injecter mes annonces après le fetchMyListings asynchrone de initState
        listings.myListings.value = [
          ListingModel(
            id: 'my-bike',
            title: 'Vélo Décathlon',
            description: '',
            category: 'Sport',
            condition: 'tres_bon',
            estimatedValue: 500,
            city: 'Meknès',
            photos: const [],
            status: 'active',
            userId: 'user-me',
          ),
        ];
        await tester.pumpAndSettle();

        expect(
          find.textContaining('indice d\'équité (sans prix affiché)'),
          findsOneWidget,
        );

        await tester.ensureVisible(find.text('Vélo Décathlon'));
        await tester.tap(find.text('Vélo Décathlon'));
        await tester.pumpAndSettle();

        expect(find.text('Échange très équilibré ✓'), findsOneWidget);
        expect(find.textContaining('500'), findsNothing);
        expect(find.textContaining('DH'), findsNothing);
      },
    );

    testWidgets(
      'SearchScreen toggles between List and Interactive FlutterMap mode',
      (WidgetTester tester) async {
        Get.put(AuthController());
        Get.put(ChatController());
        Get.put(OffersController());
        Get.put(FavoritesController());
        final listings = Get.put(ListingsController());
        listings.listings.value = [
          ListingModel(
            id: 'l-map-1',
            title: 'Guitare Acoustique',
            description: '',
            category: 'Livres',
            condition: 'bon',
            estimatedValue: 0,
            city: 'Meknès',
            photos: const [],
            status: 'active',
            userId: 'u-9',
          ),
        ];

        await tester.pumpWidget(
          GetMaterialApp(
            translations: AppTranslations(),
            locale: const Locale('fr', 'MA'),
            home: const SearchScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(FlutterMap), findsNothing);
        expect(find.byIcon(Icons.map_outlined), findsOneWidget);

        await tester.tap(find.byIcon(Icons.map_outlined));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.byType(FlutterMap), findsOneWidget);
        expect(find.byIcon(Icons.grid_view_rounded), findsOneWidget);
        expect(find.textContaining('annonce(s) sur la carte'), findsOneWidget);
      },
    );

    testWidgets(
      'Google Sign-In authenticates via GoogleAuthGateway without Navigator _history.isNotEmpty error',
      (WidgetTester tester) async {
        final auth = Get.put<AuthController>(_FakeGoogleAuthController());
        final fakeGateway = _FakeGoogleAuthGateway(
          const GoogleAuthResult(
            email: 'lhsnlhsn11@gmail.com',
            name: 'lhsn lhsn',
            idToken: 'real-google-id-token',
            photoUrl: 'https://lh3.googleusercontent.com/a/photo',
          ),
        );

        await tester.pumpWidget(
          GetMaterialApp(
            translations: AppTranslations(),
            locale: const Locale('fr', 'MA'),
            initialRoute: '/login',
            getPages: [
              GetPage(
                name: '/login',
                page: () => Scaffold(
                  body: Center(child: GoogleSignInButton(gateway: fakeGateway)),
                ),
              ),
              GetPage(
                name: '/feed',
                page: () => Builder(
                  builder: (ctx) => Scaffold(
                    body: Center(
                      child: ElevatedButton(
                        onPressed: () => showModalBottomSheet(
                          context: ctx,
                          builder: (_) => Padding(
                            padding: const EdgeInsets.all(16),
                            child: GoogleSignInButton(
                              gateway: fakeGateway,
                              onBeforeSignIn: () {
                                if (ctx.mounted && Navigator.of(ctx).canPop()) {
                                  Navigator.of(ctx).pop();
                                }
                              },
                            ),
                          ),
                        ),
                        child: const Text('Ouvrir AuthGuard'),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        // 1. From /login -> tap Continuer avec Google -> authenticates via gateway & routes to /feed cleanly
        await tester.tap(find.text('Continuer avec Google'));
        await tester.pumpAndSettle(const Duration(milliseconds: 500));

        expect(tester.takeException(), isNull);
        expect(auth.authToken.value, 'mock-google-jwt');
        expect(
          (auth as _FakeGoogleAuthController).lastIdToken,
          'real-google-id-token',
        );
        expect(find.text('Ouvrir AuthGuard'), findsOneWidget);

        // 2. From /feed modal -> tap Continuer avec Google -> closes sheet & stays on /feed cleanly
        auth.authToken.value = '';
        await tester.tap(find.text('Ouvrir AuthGuard'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Continuer avec Google'));
        await tester.pumpAndSettle(const Duration(milliseconds: 500));

        expect(tester.takeException(), isNull);
        expect(find.text('Ouvrir AuthGuard'), findsOneWidget);
      },
    );

    testWidgets(
      'Google Sign-In Web stream authenticates and navigates cleanly',
      (WidgetTester tester) async {
        final auth = Get.put<AuthController>(_FakeGoogleAuthController());
        final ctrl = StreamController<GoogleAuthResult>.broadcast();
        addTearDown(ctrl.close);
        final webGateway = _FakeWebGoogleAuthGateway(ctrl.stream);

        await tester.pumpWidget(
          GetMaterialApp(
            translations: AppTranslations(),
            locale: const Locale('fr', 'MA'),
            initialRoute: '/login',
            getPages: [
              GetPage(
                name: '/login',
                page: () => Scaffold(
                  body: Center(child: GoogleSignInButton(gateway: webGateway)),
                ),
              ),
              GetPage(
                name: '/feed',
                page: () =>
                    const Scaffold(body: Center(child: Text('Feed OK'))),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        ctrl.add(
          const GoogleAuthResult(
            email: 'lhsnlhsn11@gmail.com',
            name: 'lhsn lhsn',
            idToken: 'web-gis-jwt-token',
          ),
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 500));

        expect(tester.takeException(), isNull);
        expect(
          (auth as _FakeGoogleAuthController).lastIdToken,
          'web-gis-jwt-token',
        );
        expect(find.text('Feed OK'), findsOneWidget);
      },
    );

    testWidgets(
      'ThemeController, OfflineBannerShell, neighborhood/GPS ListingModel and CycleModel QR work cleanly',
      (WidgetTester tester) async {
        final themeCtrl = Get.put(ThemeController());
        expect(themeCtrl.mode.value, ThemeMode.system);
        await themeCtrl.toggleTheme();
        expect(themeCtrl.mode.value, ThemeMode.dark);

        final item = ListingModel.fromJson({
          'id': 'l-geo',
          'title': 'Vélo',
          'description': '',
          'category': 'Sport',
          'condition': 'bon',
          'estimatedValue': 0,
          'city': {'id': 1, 'name': 'Meknès'},
          'photos': [],
          'status': 'active',
          'user': {'id': 'u1', 'displayName': 'Amine'},
          'attributes': {
            'neighborhood': 'Hamria',
            'lat': 33.895,
            'lng': -5.548,
          },
        });
        expect(item.neighborhood, 'Hamria');
        expect(item.lat, 33.895);
        expect(item.lng, -5.548);

        final cycle = CycleModel.fromJson({
          'id': 'c1',
          'cycleKey': 'k1',
          'status': 'accepted',
          'matchScore': 91,
          'qrScansCount': 2,
          'qrScans': {
            'A': {'scannedBy': 'u3'},
            'B': {'scannedBy': 'u1'},
          },
          'suggestedMeetingPoint': {'name': 'Gare ONCF', 'city': 'Meknès'},
          'stepA': {
            'listingId': 'la',
            'title': 'A',
            'userId': 'u1',
            'userName': 'A',
          },
          'stepB': {
            'listingId': 'lb',
            'title': 'B',
            'userId': 'u2',
            'userName': 'B',
          },
          'stepC': {
            'listingId': 'lc',
            'title': 'C',
            'userId': 'u3',
            'userName': 'C',
          },
        });
        expect(cycle.qrScansCount, 2);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            home: Builder(
              builder: (ctx) => Scaffold(
                backgroundColor: AppColors.bgOf(ctx),
                body: OfflineBannerShell(
                  child: Text(
                    AppColors.isDark(ctx) ? 'Contenu Dark OK' : 'Contenu Light',
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Contenu Dark OK'), findsOneWidget);
      },
    );
  });
}

class _FakeWebGoogleAuthGateway implements GoogleAuthGateway {
  final Stream<GoogleAuthResult> _stream;
  _FakeWebGoogleAuthGateway(this._stream);

  @override
  bool get usesRenderedButton => true;

  @override
  Future<void> init() async {}

  @override
  Stream<GoogleAuthResult> get results => _stream;

  @override
  Future<GoogleAuthResult?> authenticate() async => null;
}

class _FakeGoogleAuthGateway implements GoogleAuthGateway {
  final GoogleAuthResult result;
  _FakeGoogleAuthGateway(this.result);

  @override
  bool get usesRenderedButton => false;

  @override
  Future<void> init() async {}

  @override
  Stream<GoogleAuthResult> get results => const Stream.empty();

  @override
  Future<GoogleAuthResult?> authenticate() async => result;
}

class _FakeGoogleAuthController extends AuthController {
  String? lastIdToken;

  @override
  Future<bool> signInWithGoogle({
    required String emailInput,
    String? displayName,
    String? idToken,
    String? accessToken,
    String? photoUrl,
    bool navigate = true,
  }) async {
    lastIdToken = idToken;
    authToken.value = 'mock-google-jwt';
    email.value = emailInput;
    userName.value = displayName ?? 'Google User';
    if (navigate) {
      await completePostAuthNavigation();
    }
    return true;
  }
}

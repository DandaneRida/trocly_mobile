import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trocly_mobile/controllers/ai_assistant_controller.dart';
import 'package:trocly_mobile/controllers/listings_controller.dart';
import 'package:trocly_mobile/controllers/reviews_controller.dart';
import 'package:trocly_mobile/core/i18n/app_translations.dart';
import 'package:trocly_mobile/core/services/crash_reporter.dart';
import 'package:trocly_mobile/core/services/referral_service.dart';
import 'package:trocly_mobile/core/services/tts_service.dart';
import 'package:trocly_mobile/core/services/voice_recorder_service.dart';
import 'package:trocly_mobile/core/widgets/feed_stories_bar.dart';
import 'package:trocly_mobile/core/widgets/listing_card.dart';
import 'package:trocly_mobile/features/feed/presentation/screens/ai_assistant_screen.dart';
import 'package:trocly_mobile/features/feed/presentation/screens/swipe_match_screen.dart';
import 'package:trocly_mobile/core/theme/app_colors.dart';
import 'package:trocly_mobile/core/theme/app_theme.dart';
import 'package:trocly_mobile/core/widgets/swap_celebration.dart';
import 'package:trocly_mobile/core/widgets/trocly_brand_header.dart';
import 'package:trocly_mobile/core/widgets/trocly_image.dart';
import 'package:trocly_mobile/core/widgets/profile_verification_status.dart';
import 'package:trocly_mobile/core/widgets/trust_score_explanation_button.dart';
import 'package:trocly_mobile/features/feed/presentation/screens/onboarding_screen.dart';
import 'package:trocly_mobile/features/offers/presentation/widgets/chat_quick_replies_bar.dart';
import 'package:trocly_mobile/features/profile/presentation/screens/legal_screen.dart';

Widget _localizedApp(Widget child, {Locale locale = const Locale('fr', 'MA')}) {
  return GetMaterialApp(
    translations: AppTranslations(),
    locale: locale,
    home: child,
  );
}

void main() {
  setUp(Get.reset);

  group('CloudinaryUrl', () {
    test('optimizes Cloudinary URLs without modifying unrelated URLs', () {
      expect(
        CloudinaryUrl.optimized(
          'https://res.cloudinary.com/demo/image/upload/sample.jpg',
          width: 320,
        ),
        'https://res.cloudinary.com/demo/image/upload/w_320,c_limit,q_auto,f_auto/sample.jpg',
      );
      expect(
        CloudinaryUrl.optimized(
          'https://res.cloudinary.com/demo/image/upload/w_800/sample.jpg',
          width: 320,
        ),
        'https://res.cloudinary.com/demo/image/upload/w_800/sample.jpg',
      );
      expect(
        CloudinaryUrl.optimized('https://example.com/image.jpg', width: 320),
        'https://example.com/image.jpg',
      );
    });
  });

  testWidgets('onboarding renders French copy', (tester) async {
    await tester.pumpWidget(_localizedApp(const OnboardingScreen()));
    expect(find.text('Échangez sans prix fixe'), findsOneWidget);
  });

  testWidgets('onboarding renders Arabic copy', (tester) async {
    await tester.pumpWidget(
      _localizedApp(const OnboardingScreen(), locale: const Locale('ar', 'MA')),
    );
    expect(find.text('قايض بدون سعر ثابت'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('quick reply returns the localized phrase', (tester) async {
    String? selected;
    await tester.pumpWidget(
      _localizedApp(
        Scaffold(
          body: ChatQuickRepliesBar(onSelect: (value) => selected = value),
        ),
      ),
    );

    await tester.tap(find.byType(ActionChip).first);
    expect(selected, 'Toujours disponible ?');
  });

  testWidgets('profile trust only shows verified WhatsApp status', (
    tester,
  ) async {
    await tester.pumpWidget(
      _localizedApp(
        Theme(
          data: AppTheme.dark,
          child: const Scaffold(
            body: ProfileVerificationStatus(whatsappVerified: true),
          ),
        ),
        locale: const Locale('ar', 'MA'),
      ),
    );

    expect(find.text('واتساب موثق'), findsOneWidget);
    expect(find.text('جوجل موثق'), findsNothing);
    expect(find.text('عضو جديد'), findsNothing);
    expect(find.textContaining('كغ محفوظة'), findsNothing);
  });

  testWidgets('profile trust stays quiet without verified WhatsApp', (
    tester,
  ) async {
    await tester.pumpWidget(
      _localizedApp(const Scaffold(body: ProfileVerificationStatus())),
    );

    expect(find.text('WhatsApp vérifié'), findsNothing);
    expect(find.byType(ProfileVerificationStatus), findsOneWidget);
  });

  testWidgets('trust score explanation shows its factors in Arabic', (
    tester,
  ) async {
    await tester.pumpWidget(
      _localizedApp(
        Theme(
          data: AppTheme.dark,
          child: const Scaffold(body: TrustScoreExplanationButton()),
        ),
        locale: const Locale('ar', 'MA'),
      ),
    );

    await tester.tap(find.text('تفاصيل طريقة الحساب'));
    await tester.pumpAndSettle();

    expect(find.text('كيف تُحسب درجة الثقة؟'), findsOneWidget);
    expect(find.text('النقطة الأساسية: 40'), findsOneWidget);
    expect(find.text('رقم واتساب موثّق: +15 نقطة'), findsOneWidget);
    expect(find.textContaining('بحد أقصى 6 (+30)'), findsOneWidget);
    expect(find.textContaining('حتى 15 نقطة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test(
    'missing trust score remains unknown instead of defaulting to a score',
    () {
      final stats = UserStatsModel.fromJson({
        'userId': 'user-1',
        'averageRating': 0,
        'totalReviews': 0,
        'completedExchanges': 0,
        'reviews': const [],
      });

      expect(stats.trustScore, isNull);
    },
  );

  testWidgets('swap celebration displays localized content and eco badge', (
    tester,
  ) async {
    await tester.pumpWidget(
      _localizedApp(
        const Scaffold(
          body: SwapCelebrationDialog(
            title: 'Échange confirmé',
            subtitle: 'Votre échange est validé.',
            ecoBadge: '3.5 kg évités',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Échange confirmé'), findsOneWidget);
    expect(find.text('Votre échange est validé.'), findsOneWidget);
    expect(find.text('3.5 kg évités'), findsOneWidget);
    expect(find.text('Continuer'), findsOneWidget);
  });

  testWidgets('brand header and icon button remain legible in dark mode', (
    tester,
  ) async {
    await tester.pumpWidget(
      _localizedApp(
        Theme(
          data: AppTheme.dark,
          child: Scaffold(
            body: Column(
              children: [
                const TroclyAppBarTitle(pageTitle: 'Profil'),
                TroclyCircleIconBtn(
                  icon: Icons.location_on_outlined,
                  onTap: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final wordmark = tester.widget<RichText>(find.byType(RichText).first);
    expect(wordmark.text.style?.color, Colors.white);

    final button = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(TroclyCircleIconBtn),
            matching: find.byType(Container),
          )
          .first,
    );
    expect(
      button.decoration,
      isA<BoxDecoration>().having(
        (decoration) => decoration.color,
        'color',
        const Color(0xFF1F1B18),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  test('WCAG AA 4.5:1 contrast ratio holds for light and dark text palettes', () {
    expect(AppColors.contrastRatio(AppColors.ink, AppColors.paper), greaterThanOrEqualTo(4.5));
    expect(AppColors.contrastRatio(AppColors.textSecondary, AppColors.paper), greaterThanOrEqualTo(4.5));
    expect(AppColors.contrastRatio(AppColors.accentTextLight, AppColors.paper), greaterThanOrEqualTo(4.5));
    expect(AppColors.contrastRatio(const Color(0xFFFAF5F0), const Color(0xFF141210)), greaterThanOrEqualTo(4.5));
    expect(AppColors.contrastRatio(const Color(0xFFBDB3AC), const Color(0xFF1F1B18)), greaterThanOrEqualTo(4.5));
    expect(AppColors.contrastRatio(AppColors.accent, const Color(0xFF1F1B18)), greaterThanOrEqualTo(4.5));
  });

  testWidgets('LegalScreen renders bilingual privacy and terms in French and Arabic', (
    tester,
  ) async {
    await tester.pumpWidget(
      _localizedApp(
        Theme(
          data: AppTheme.dark,
          child: const LegalScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('1. Principe du troc sans prix fixe'), findsOneWidget);

    Get.updateLocale(const Locale('ar', 'MA'));
    await tester.pumpAndSettle();
    expect(find.text('1. مبدأ المقايضة بدون أسعار ثابتة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('CrashReporterService stores recent crash reports locally without network timers', () async {
    SharedPreferences.setMockInitialValues({});
    await CrashReporterService.report(
      StateError('boom'),
      StackTrace.current,
      context: '/feed',
      sendRemote: false,
    );
    final stored = await CrashReporterService.getStoredCrashes();
    expect(stored, isNotEmpty);
    expect(stored.first['message'], contains('Bad state: boom'));
    expect(stored.first['route'], '/feed');
  });

  test('ReferralService generates deterministic code and persists pending invite', () async {
    SharedPreferences.setMockInitialValues({});
    final code = ReferralService.codeForUser('user-abc-123');
    expect(code, 'TRC-USERAB');
    expect(ReferralService.inviteUrl(code), contains('ref=TRC-USERAB'));
    expect(ReferralService.shareMessage(code: code, isArabic: false), contains(code));
    expect(ReferralService.shareMessage(code: code, isArabic: true), contains(code));

    await ReferralService.savePendingReferral('trc-friend1');
    expect(await ReferralService.getPendingReferral(), 'TRC-FRIEND1');
  });

  test('WavEncoder wraps PCM16 mono bytes in a valid 44-byte RIFF/WAVE header', () {
    final pcm = Uint8List.fromList([0, 1, 2, 3, 4, 5, 6, 7]);
    final wav = WavEncoder.wrapPcm16Mono(pcm, sampleRate: 16000);
    expect(wav.length, 44 + 8);
    expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
  });

  testWidgets('AiAssistantScreen handles Darija/FR text & voice search and displays nearby listings', (tester) async {
    final fakeRecorder = _FakeVoiceRecorder();
    final mockHttp = MockClient((req) async {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      final isAudio = body['audioBase64'] != null;
      return http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'reply': isAudio
                ? 'لقيت ليك 1 إعلان ديال « كاسكيطة » قراب ليك فـ مكناس!'
                : 'Voici 1 annonce pour « casquette » près de vous à Meknès !',
            'transcript': isAudio
                ? 'بغيت نبدل مع شي كاسكيطة قريبة ليا'
                : (body['message'] ?? ''),
            'language': isAudio ? 'darija' : 'fr',
            'detectedQuery': 'casquette',
            'effectiveCity': 'Meknès',
            'suggestions': ['بغيت بيكالا فـ مكناس'],
            'listings': [
              {
                'id': 'cap-1',
                'title': 'Casquette Adidas vintage',
                'titleAr': 'قبعة أديداس',
                'description': 'Très bon état',
                'category': 'Vêtements',
                'condition': 'comme_neuf',
                'estimatedValue': 0,
                'city': 'Meknès',
                'photos': <String>[],
                'status': 'active',
                'userId': 'u-1',
                'sameCity': true,
                'distanceKm': 1.4,
                'attributes': {
                  'wishes': ['Écouteurs'],
                },
              },
            ],
          }),
        ),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

    Get.put(
      AiAssistantController(
        client: mockHttp,
        recorder: fakeRecorder,
        tts: _FakeTts(),
      ),
    );

    await tester.pumpWidget(_localizedApp(const AiAssistantScreen()));
    await tester.pump();

    // 1) Text search in French
    await tester.enterText(
      find.byType(TextField),
      'Je veux troquer avec une casquette proche de moi',
    );
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();

    expect(
      find.text('Voici 1 annonce pour « casquette » près de vous à Meknès !'),
      findsOneWidget,
    );
    expect(find.text('Casquette Adidas vintage'), findsOneWidget);

    // 2) Voice search in Darija
    await tester.tap(find.byIcon(Icons.mic_rounded));
    await tester.pump();
    expect(fakeRecorder.started, isTrue);

    await tester.tap(find.text('Envoyer'));
    await tester.pumpAndSettle();

    expect(find.text('بغيت نبدل مع شي كاسكيطة قريبة ليا'), findsOneWidget);
    expect(
      find.text('لقيت ليك 1 إعلان ديال « كاسكيطة » قراب ليك فـ مكناس!'),
      findsOneWidget,
    );
  });

  testWidgets('AiAssistantScreen supports TTS read-aloud and visual photo search', (tester) async {
    final fakeTts = _FakeTts();
    final mockHttp = MockClient((req) async {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      expect(body['imageBase64'], isNotNull);
      return http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'reply': 'Voici 1 veste femme taille M proche de vous !',
            'transcript': '📷 Recherche visuelle : veste femme',
            'language': 'fr',
            'detectedQuery': 'veste',
            'effectiveCity': 'Meknès',
            'listings': <Map<String, dynamic>>[],
          }),
        ),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

    final ctrl = Get.put(
      AiAssistantController(
        client: mockHttp,
        recorder: _FakeVoiceRecorder(),
        tts: fakeTts,
      ),
    );

    await tester.pumpWidget(_localizedApp(const AiAssistantScreen()));
    await tester.pump();

    // Tap TTS listen button on welcome message
    await tester.tap(find.text('Écouter 🔊').first);
    await tester.pump();
    expect(fakeTts.lastSpoken, isNotEmpty);

    // Send visual photo search (valid 1x1 transparent PNG)
    final png1x1 = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
    );
    await ctrl.sendPhotoBytes(png1x1, mimeType: 'image/png');
    await tester.pumpAndSettle();

    expect(find.text('📷 Recherche visuelle : veste femme'), findsOneWidget);
    expect(find.text('Voici 1 veste femme taille M proche de vous !'), findsOneWidget);
  });

  testWidgets('FeedStoriesBar and ListingCard render fashion Femme/Taille badge & multi-photo PageView', (tester) async {
    String selectedStory = 'all';
    final fashionItem = ListingModel(
      id: 'f-1',
      title: 'Robe Zara été',
      description: 'Très propre',
      category: 'Vêtements',
      condition: 'comme_neuf',
      estimatedValue: 0,
      city: 'Meknès',
      photos: const [],
      status: 'active',
      userId: 'u-1',
      attributes: const {
        'gender': 'femme',
        'size': 'M',
        'campus': 'ENSAM Meknès',
      },
    );

    expect(fashionItem.fashionBadge, 'Femme · M');
    expect(fashionItem.campus, 'ENSAM Meknès');

    await tester.pumpWidget(
      _localizedApp(
        Scaffold(
          body: Column(
            children: [
              FeedStoriesBar(
                activeStoryKey: selectedStory,
                onSelectStory: (k) => selectedStory = k,
              ),
              SizedBox(
                width: 190,
                height: 260,
                child: ListingCard(
                  id: fashionItem.id,
                  title: fashionItem.title,
                  condition: fashionItem.condition,
                  cityName: fashionItem.city,
                  listingModel: fashionItem,
                  onTap: () {},
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Femme · M'), findsOneWidget);
    await tester.tap(find.text('Femme'));
    expect(selectedStory, 'femme');
  });

  testWidgets('SwipeMatchScreen displays cards and advances on pass button tap', (tester) async {
    final listingsCtrl = Get.put(ListingsController());
    listingsCtrl.listings.assignAll([
      ListingModel(
        id: 'sw-1',
        title: 'Montre Casio Vintage',
        description: 'Très bon état',
        category: 'Vêtements',
        condition: 'tres_bon',
        estimatedValue: 0,
        city: 'Meknès',
        photos: const [],
        status: 'active',
        userId: 'other-user',
      ),
    ]);

    await tester.pumpWidget(_localizedApp(const SwipeMatchScreen()));
    await tester.pump();

    expect(find.text('Montre Casio Vintage'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Vous avez tout parcouru !'), findsOneWidget);
  });
}

class _FakeTts implements TtsGateway {
  String lastSpoken = '';

  @override
  Future<void> speak(
    String text, {
    required String language,
    VoidCallback? onComplete,
  }) async {
    lastSpoken = text;
    onComplete?.call();
  }

  @override
  Future<void> stop() async {}
}

class _FakeVoiceRecorder implements VoiceRecorderGateway {
  bool started = false;

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<void> start() async {
    started = true;
  }

  @override
  Future<void> pause() async {}

  @override
  Future<void> resume() async {}

  @override
  Future<RecordedVoiceClip?> stop() async {
    started = false;
    return RecordedVoiceClip(
      bytes: WavEncoder.wrapPcm16Mono(Uint8List.fromList([1, 2, 3, 4])),
      mimeType: 'audio/wav',
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Future<void> cancel() async {
    started = false;
  }

  @override
  Future<void> dispose() async {}
}

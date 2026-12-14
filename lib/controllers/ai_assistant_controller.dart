import 'dart:async';
import 'dart:convert';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../core/constants/api_constants.dart';
import '../core/i18n/app_translations.dart';
import '../core/services/voice_recorder_service.dart';
import 'auth_controller.dart';
import 'listings_controller.dart';

class AiAssistantListingHit {
  final ListingModel listing;
  final bool sameCity;
  final double? distanceKm;
  final String matchType;

  const AiAssistantListingHit({
    required this.listing,
    this.sameCity = false,
    this.distanceKm,
    this.matchType = 'offers_item',
  });

  factory AiAssistantListingHit.fromJson(Map<String, dynamic> json) {
    final distRaw = json['distanceKm'];
    return AiAssistantListingHit(
      listing: ListingModel.fromJson(json),
      sameCity: json['sameCity'] == true,
      distanceKm: distRaw is num
          ? distRaw.toDouble()
          : double.tryParse(distRaw?.toString() ?? ''),
      matchType: (json['matchType'] ?? 'offers_item').toString(),
    );
  }
}

class AiChatMessage {
  final String id;
  final bool isUser;
  final String text;
  final bool isVoice;
  final String language;
  final String detectedQuery;
  final List<AiAssistantListingHit> hits;
  final DateTime createdAt;

  AiChatMessage({
    required this.id,
    required this.isUser,
    required this.text,
    this.isVoice = false,
    this.language = 'fr',
    this.detectedQuery = '',
    this.hits = const [],
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();
}

class AiAssistantController extends GetxController {
  final http.Client client;
  final VoiceRecorderGateway recorder;

  AiAssistantController({
    http.Client? client,
    VoiceRecorderGateway? recorder,
  })  : client = client ?? http.Client(),
        recorder = recorder ?? RealVoiceRecorderGateway();

  final messages = <AiChatMessage>[].obs;
  final suggestions = <String>[].obs;
  final isSending = false.obs;
  final isRecording = false.obs;
  final recordingSeconds = 0.obs;
  final errorMessage = ''.obs;

  Timer? _recordTimer;

  @override
  void onInit() {
    super.onInit();
    _seedWelcomeMessage();
  }

  void _seedWelcomeMessage() {
    final isAr = ArabicContentHelper.isArabic;
    final city = _currentCityName();
    messages.assignAll([
      AiChatMessage(
        id: 'welcome',
        isUser: false,
        language: isAr ? 'ar' : 'fr',
        text: isAr
            ? 'مرحباً! أنا مساعد تروكلي الذكي (Gemini) 🇲🇦\nتحدث معي بالدارجة أو العربية أو الفرنسية (كتابةً أو بالصوت 🎤)، مثلاً: « بغيت نبدل مع شي كاسكيطة قريبة ليا » وسأعرض لك كل الإعلانات القريبة منك.'
            : 'Bonjour ! Je suis l’assistant IA Trocly (Gemini) 🇲🇦\nÉcrivez-moi ou parlez-moi en vocal 🎤 en Darija, Arabe ou Français (ex. « Je veux troquer avec une casquette proche de moi ») et je vous liste les annonces près de vous.',
      ),
    ]);
    suggestions.assignAll(
      isAr
          ? [
              'بغيت نبدل مع شي كاسكيطة قريبة ليا',
              'أريد مقايضة دراجة في $city',
              'شنو كاين للإلكترونيات قريب مني؟',
            ]
          : [
              'Je veux troquer avec une casquette proche de moi',
              'بغيت نبدل مع شي كاسكيطة قريبة ليا',
              'Montre-moi les vélos disponibles à $city',
            ],
    );
  }

  void resetConversation() {
    _seedWelcomeMessage();
  }

  String _currentCityName() {
    if (Get.isRegistered<ListingsController>()) {
      final c = Get.find<ListingsController>().selectedCity.value;
      if (c.trim().isNotEmpty) return c.trim();
    }
    if (Get.isRegistered<AuthController>()) {
      final c = Get.find<AuthController>().selectedCity.value;
      if (c.trim().isNotEmpty) return c.trim();
    }
    return 'Meknès';
  }

  int? _currentCityId() {
    if (Get.isRegistered<ListingsController>()) {
      return Get.find<ListingsController>().selectedCityId.value;
    }
    return null;
  }

  List<Map<String, String>> _recentHistory() {
    return messages
        .where((m) => m.id != 'welcome' && m.text.trim().isNotEmpty)
        .toList()
        .reversed
        .take(6)
        .toList()
        .reversed
        .map((m) => {
              'role': m.isUser ? 'user' : 'assistant',
              'text': m.text,
            })
        .toList();
  }

  Future<void> sendText(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || isSending.value) return;

    errorMessage.value = '';
    final history = _recentHistory();
    final msgId = 'u-${DateTime.now().microsecondsSinceEpoch}';
    messages.add(AiChatMessage(id: msgId, isUser: true, text: text));

    await _dispatchToBackend(
      userMsgId: msgId,
      message: text,
      history: history,
    );
  }

  Future<void> startVoiceRecording() async {
    if (isRecording.value || isSending.value) return;
    errorMessage.value = '';
    try {
      await recorder.start();
      isRecording.value = true;
      recordingSeconds.value = 0;
      _recordTimer?.cancel();
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        recordingSeconds.value++;
        if (recordingSeconds.value >= 25) {
          stopAndSendVoice();
        }
      });
    } catch (e) {
      isRecording.value = false;
      final isAr = ArabicContentHelper.isArabic;
      errorMessage.value = isAr
          ? 'تعذر الوصول إلى الميكروفون. يرجى السماح بصلاحية الصوت.'
          : 'Impossible d’accéder au microphone. Autorisez le micro dans votre navigateur ou téléphone.';
    }
  }

  Future<void> cancelVoiceRecording() async {
    _recordTimer?.cancel();
    _recordTimer = null;
    isRecording.value = false;
    recordingSeconds.value = 0;
    try {
      await recorder.cancel();
    } catch (_) {}
  }

  Future<void> stopAndSendVoice() async {
    if (!isRecording.value) return;
    _recordTimer?.cancel();
    _recordTimer = null;
    isRecording.value = false;
    final secs = recordingSeconds.value;
    recordingSeconds.value = 0;

    RecordedVoiceClip? clip;
    try {
      clip = await recorder.stop();
    } catch (e) {
      errorMessage.value = ArabicContentHelper.isArabic
          ? 'فشل تسجيل الصوت.'
          : 'Échec de l’enregistrement vocal.';
      return;
    }

    if (clip == null || clip.bytes.isEmpty) {
      return;
    }

    final isAr = ArabicContentHelper.isArabic;
    final placeholder = isAr
        ? 'رسالة صوتية (${secs > 0 ? secs : 1} ث)...'
        : 'Message vocal (${secs > 0 ? secs : 1}s)...';
    final history = _recentHistory();
    final msgId = 'v-${DateTime.now().microsecondsSinceEpoch}';

    messages.add(
      AiChatMessage(
        id: msgId,
        isUser: true,
        isVoice: true,
        text: placeholder,
      ),
    );

    await _dispatchToBackend(
      userMsgId: msgId,
      audioBase64: base64Encode(clip.bytes),
      audioMimeType: clip.mimeType,
      history: history,
    );
  }

  Future<void> _dispatchToBackend({
    required String userMsgId,
    String? message,
    String? audioBase64,
    String? audioMimeType,
    required List<Map<String, String>> history,
  }) async {
    isSending.value = true;
    try {
      final payload = <String, dynamic>{
        if (message != null) 'message': message,
        if (audioBase64 != null) 'audioBase64': audioBase64,
        if (audioMimeType != null) 'audioMimeType': audioMimeType,
        'userCity': _currentCityName(),
        if (_currentCityId() != null) 'userCityId': _currentCityId(),
        'history': history,
      };

      final resp = await client.post(
        Uri.parse('${ApiConstants.baseUrl}/listings/ai-chat'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (resp.statusCode == 200 || resp.statusCode == 201) {
        final data = Map<String, dynamic>.from(jsonDecode(resp.body));
        final transcript = (data['transcript'] ?? '').toString().trim();
        if (audioBase64 != null && transcript.isNotEmpty) {
          final idx = messages.indexWhere((m) => m.id == userMsgId);
          if (idx != -1) {
            final prev = messages[idx];
            messages[idx] = AiChatMessage(
              id: prev.id,
              isUser: true,
              isVoice: true,
              text: transcript,
              createdAt: prev.createdAt,
            );
          }
        }

        final rawListings = (data['listings'] as List?) ?? const [];
        final hits = rawListings
            .whereType<Map>()
            .map((e) => AiAssistantListingHit.fromJson(Map<String, dynamic>.from(e)))
            .toList();

        final rawSuggestions = (data['suggestions'] as List?) ?? const [];
        if (rawSuggestions.isNotEmpty) {
          suggestions.assignAll(
            rawSuggestions.map((s) => s.toString()).where((s) => s.trim().isNotEmpty),
          );
        }

        messages.add(
          AiChatMessage(
            id: 'a-${DateTime.now().microsecondsSinceEpoch}',
            isUser: false,
            text: (data['reply'] ?? '').toString(),
            language: (data['language'] ?? 'fr').toString(),
            detectedQuery: (data['detectedQuery'] ?? '').toString(),
            hits: hits,
          ),
        );
      } else {
        String errText = ArabicContentHelper.isArabic
            ? 'تعذر الاتصال بالمساعد الذكي حالياً.'
            : 'L’assistant IA est momentanément indisponible.';
        try {
          final errJson = jsonDecode(resp.body);
          if (errJson is Map && errJson['message'] != null) {
            errText = errJson['message'].toString();
          }
        } catch (_) {}
        messages.add(
          AiChatMessage(
            id: 'err-${DateTime.now().microsecondsSinceEpoch}',
            isUser: false,
            text: errText,
          ),
        );
      }
    } catch (e) {
      messages.add(
        AiChatMessage(
          id: 'err-${DateTime.now().microsecondsSinceEpoch}',
          isUser: false,
          text: ArabicContentHelper.isArabic
              ? 'خطأ في الشبكة. تحقق من اتصالك بالإنترنت.'
              : 'Erreur réseau. Vérifiez votre connexion Internet.',
        ),
      );
    } finally {
      isSending.value = false;
    }
  }

  Future<bool> createWishlistAlert(String query) async {
    final clean = query.trim();
    if (clean.isEmpty) return false;
    if (!Get.isRegistered<AuthController>()) return false;
    final token = Get.find<AuthController>().authToken.value;
    if (token.isEmpty) {
      Get.toNamed('/login');
      return false;
    }
    try {
      final resp = await client.post(
        Uri.parse('${ApiConstants.baseUrl}/wishlists'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'title': clean,
          if (_currentCityId() != null) 'cityId': _currentCityId(),
        }),
      );
      return resp.statusCode == 200 || resp.statusCode == 201;
    } catch (_) {
      return false;
    }
  }

  @override
  void onClose() {
    _recordTimer?.cancel();
    recorder.dispose();
    super.onClose();
  }
}

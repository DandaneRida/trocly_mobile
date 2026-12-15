import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../controllers/ai_assistant_controller.dart';
import '../../../../core/i18n/app_translations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/haptics.dart';
import '../../../../core/widgets/trocly_brand_header.dart';
import '../../../../core/widgets/trocly_image.dart';

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  late final AiAssistantController _ctrl;
  final TextEditingController _textCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  Worker? _msgWorker;

  @override
  void initState() {
    super.initState();
    _ctrl = Get.isRegistered<AiAssistantController>()
        ? Get.find<AiAssistantController>()
        : Get.put(AiAssistantController());
    _msgWorker = ever(_ctrl.messages, (_) => _scrollToBottom());
  }

  @override
  void dispose() {
    _msgWorker?.dispose();
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      }
    });
  }

  bool _hasArabicScript(String s) => RegExp(r'[\u0600-\u06FF]').hasMatch(s);

  String _formatTimer(int secs) {
    final m = (secs ~/ 60).toString().padLeft(2, '0');
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _submitText([String? preset]) async {
    final val = (preset ?? _textCtrl.text).trim();
    if (val.isEmpty) return;
    if (preset == null) _textCtrl.clear();
    TroclyHaptics.light();
    _scrollToBottom();
    await _ctrl.sendText(val);
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ArabicContentHelper.isArabic;
    final bg = AppColors.bgOf(context);
    final surface = AppColors.surfaceOf(context);
    final ink = AppColors.inkOf(context);
    final sub = AppColors.subTextOf(context);
    final line = AppColors.lineOf(context);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Center(
            child: TroclyCircleIconBtn(
              icon: Icons.arrow_back_rounded,
              tooltip: isAr ? 'رجوع' : 'Retour',
              onTap: () => Get.back(),
            ),
          ),
        ),
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: AppColors.accent,
                size: 19,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isAr ? 'مساعد تروكلي الذكي' : 'Assistant IA Trocly',
                    style: AppTypography.sans(
                      size: 15,
                      weight: FontWeight.w800,
                      color: ink,
                    ),
                  ),
                  Text(
                    'Darija • العربية • Français • 🎤 • 📷 • 🔊',
                    style: AppTypography.sans(
                      size: 11,
                      weight: FontWeight.w600,
                      color: AppColors.accentTextOf(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: TroclyCircleIconBtn(
                icon: Icons.refresh_rounded,
                tooltip: isAr ? 'محادثة جديدة' : 'Nouvelle conversation',
                onTap: () {
                  TroclyHaptics.selection();
                  _ctrl.resetConversation();
                },
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Obx(() {
            final err = _ctrl.errorMessage.value;
            if (err.isEmpty) return const SizedBox.shrink();
            return Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 4, 16, 6),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.mic_off_rounded, color: AppColors.error, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      err,
                      style: AppTypography.sans(
                        size: 12,
                        weight: FontWeight.w600,
                        color: ink,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
          Expanded(
            child: Obx(() {
              final msgs = _ctrl.messages;
              final sending = _ctrl.isSending.value;
              return ListView.builder(
                controller: _scrollCtrl,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                itemCount: msgs.length + (sending ? 1 : 0),
                itemBuilder: (ctx, index) {
                  if (index == msgs.length) {
                    return _buildThinkingBubble(ctx, surface, ink, sub, isAr);
                  }
                  return _buildMessageItem(ctx, msgs[index], surface, ink, sub, line, isAr);
                },
              );
            }),
          ),
          // Quick bilingual / Darija suggestion pills
          Obx(() {
            final chips = _ctrl.suggestions;
            if (chips.isEmpty || _ctrl.isRecording.value) {
              return const SizedBox.shrink();
            }
            return SizedBox(
              height: 40,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: chips.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (ctx, i) {
                  final label = chips[i];
                  return ActionChip(
                    backgroundColor: surface,
                    side: BorderSide(color: line),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    label: Text(
                      label,
                      style: AppTypography.sans(
                        size: 12,
                        weight: FontWeight.w600,
                        color: ink,
                      ),
                    ),
                    onPressed: () => _submitText(label),
                  );
                },
              ),
            );
          }),
          const SizedBox(height: 8),
          _buildComposer(context, surface, ink, sub, line, isAr),
        ],
      ),
    );
  }

  Widget _buildThinkingBubble(
    BuildContext context,
    Color surface,
    Color ink,
    Color sub,
    bool isAr,
  ) {
    return Align(
      alignment: isAr ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(18),
          boxShadow: AppColors.cardShadow,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 15,
              height: 15,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              isAr
                  ? 'Gemini يبحث في الإعلانات القريبة منك...'
                  : 'Gemini cherche les annonces proches de vous…',
              style: AppTypography.sans(size: 12.5, color: sub, weight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageItem(
    BuildContext context,
    AiChatMessage msg,
    Color surface,
    Color ink,
    Color sub,
    Color line,
    bool isAr,
  ) {
    final rtlText = _hasArabicScript(msg.text);
    if (msg.isUser) {
      return Align(
        alignment: isAr ? Alignment.centerLeft : Alignment.centerRight,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 320),
          margin: const EdgeInsets.symmetric(vertical: 5),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
          decoration: BoxDecoration(
            color: AppColors.accent,
            borderRadius: BorderRadius.circular(18),
            boxShadow: AppColors.coralShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (msg.imageBytes != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(
                    msg.imageBytes!,
                    width: 150,
                    height: 110,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.image_outlined,
                      color: Colors.white,
                      size: 36,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
              ],
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (msg.isVoice) ...[
                    const Icon(Icons.mic_rounded, size: 16, color: Colors.white),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Directionality(
                      textDirection:
                          rtlText ? TextDirection.rtl : TextDirection.ltr,
                      child: Text(
                        msg.text,
                        style: AppTypography.sans(
                          size: 13.5,
                          weight: FontWeight.w600,
                          color: Colors.white,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment:
            isAr ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            constraints: const BoxConstraints(maxWidth: 360),
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: line),
              boxShadow: AppColors.cardShadow,
            ),
            child: Column(
              crossAxisAlignment:
                  rtlText ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Directionality(
                  textDirection: rtlText ? TextDirection.rtl : TextDirection.ltr,
                  child: Text(
                    msg.text,
                    style: AppTypography.sans(
                      size: 13.5,
                      color: ink,
                      height: 1.45,
                      weight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Obx(() {
                  final speaking = _ctrl.speakingMessageId.value == msg.id;
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      TroclyHaptics.selection();
                      _ctrl.toggleSpeak(msg);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4.5,
                      ),
                      decoration: BoxDecoration(
                        color: speaking
                            ? AppColors.accent.withValues(alpha: 0.16)
                            : AppColors.bgOf(context),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: speaking ? AppColors.accent : line,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            speaking
                                ? Icons.stop_circle_outlined
                                : Icons.volume_up_rounded,
                            size: 15,
                            color: speaking
                                ? AppColors.accentTextOf(context)
                                : sub,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            speaking
                                ? (isAr ? 'إيقاف الصوت' : 'Arrêter')
                                : (isAr ? 'استماع 🔊' : 'Écouter 🔊'),
                            style: AppTypography.sans(
                              size: 11,
                              weight: FontWeight.w700,
                              color: speaking
                                  ? AppColors.accentTextOf(context)
                                  : sub,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                if (msg.hits.isEmpty && msg.detectedQuery.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.accentTextOf(context),
                      side: const BorderSide(color: AppColors.accent),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () async {
                      final ok = await _ctrl.createWishlistAlert(msg.detectedQuery);
                      if (ok) {
                        Get.snackbar(
                          isAr ? 'تم إنشاء التنبيه' : 'Alerte Wishlist créée',
                          isAr
                              ? 'سنشعرك فور نشر « ${msg.detectedQuery} » بالقرب منك.'
                              : 'Vous serez notifié dès qu’une annonce « ${msg.detectedQuery} » est publiée !',
                        );
                      }
                    },
                    icon: const Icon(Icons.notifications_active_outlined, size: 16),
                    label: Text(
                      isAr
                          ? 'إنشاء تنبيه لـ « ${msg.detectedQuery} »'
                          : 'Créer une alerte « ${msg.detectedQuery} »',
                      style: AppTypography.sans(size: 12, weight: FontWeight.w700),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (msg.hits.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 132,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: msg.hits.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (ctx, i) =>
                    _buildListingHitCard(ctx, msg.hits[i], surface, ink, sub, line, isAr),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildListingHitCard(
    BuildContext context,
    AiAssistantListingHit hit,
    Color surface,
    Color ink,
    Color sub,
    Color line,
    bool isAr,
  ) {
    final item = hit.listing;
    final photo = item.photos.isNotEmpty ? item.photos.first : null;
    final distBadge = hit.distanceKm != null
        ? '${hit.distanceKm!.toStringAsFixed(1)} km'
        : hit.sameCity
            ? (isAr ? 'قريب منك' : 'Proche')
            : item.localizedCity;

    return GestureDetector(
      onTap: () {
        TroclyHaptics.selection();
        Get.toNamed('/listing/${item.id}', arguments: item);
      },
      child: Container(
        width: 268,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: hit.sameCity
                ? AppColors.accent.withValues(alpha: 0.45)
                : line,
          ),
          boxShadow: AppColors.cardShadow,
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: SizedBox(
                width: 86,
                height: double.infinity,
                child: photo != null
                    ? TroclyImage(
                        url: photo,
                        targetWidth: 260,
                        fit: BoxFit.cover,
                      )
                    : Container(
                        color: AppColors.imagePlaceholder,
                        child: const Icon(Icons.inventory_2_outlined),
                      ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: hit.sameCity
                                ? AppColors.success.withValues(alpha: 0.14)
                                : AppColors.accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${item.localizedCity} · $distBadge',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.sans(
                              size: 10,
                              weight: FontWeight.w700,
                              color: hit.sameCity
                                  ? AppColors.success
                                  : AppColors.accentTextOf(context),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    item.localizedTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.sans(
                      size: 13,
                      weight: FontWeight.w800,
                      color: ink,
                      height: 1.25,
                    ),
                  ),
                  Text(
                    '⇄ ${item.localizedWishSummary}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.sans(
                      size: 11,
                      weight: FontWeight.w600,
                      color: sub,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComposer(
    BuildContext context,
    Color surface,
    Color ink,
    Color sub,
    Color line,
    bool isAr,
  ) {
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        decoration: BoxDecoration(
          color: surface,
          border: Border(top: BorderSide(color: line)),
        ),
        child: Obx(() {
          if (_ctrl.isRecording.value) {
            final paused = _ctrl.isRecordingPaused.value;
            return Row(
              mainAxisSize: MainAxisSize.max,
              children: [
                IconButton(
                  onPressed: () {
                    TroclyHaptics.light();
                    _ctrl.cancelVoiceRecording();
                  },
                  icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                  tooltip: isAr ? 'إلغاء' : 'Annuler',
                  constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
                  padding: EdgeInsets.zero,
                ),
                const SizedBox(width: 4),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: paused ? Colors.amber.shade700 : AppColors.error,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isAr
                        ? (paused
                            ? 'متوقف مؤقتاً (${_formatTimer(_ctrl.recordingSeconds.value)})'
                            : 'جاري التسجيل (${_formatTimer(_ctrl.recordingSeconds.value)})')
                        : (paused
                            ? 'En pause (${_formatTimer(_ctrl.recordingSeconds.value)})'
                            : 'Enregistrement (${_formatTimer(_ctrl.recordingSeconds.value)})'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.sans(
                      size: 13,
                      weight: FontWeight.w700,
                      color: ink,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Material(
                  color: AppColors.bgOf(context),
                  shape: CircleBorder(side: BorderSide(color: line)),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () {
                      TroclyHaptics.selection();
                      _ctrl.togglePauseVoiceRecording();
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(9),
                      child: Icon(
                        paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                        color: ink,
                        size: 20,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(22),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () async {
                      TroclyHaptics.medium();
                      await _ctrl.stopAndSendVoice();
                      _scrollToBottom();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.send_rounded, size: 17, color: Colors.white),
                          const SizedBox(width: 6),
                          Text(
                            isAr ? 'إرسال' : 'Envoyer',
                            style: AppTypography.sans(
                              size: 12.5,
                              weight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          return Row(
            children: [
              // Visual Photo Search button
              Semantics(
                button: true,
                label: isAr ? 'البحث بصورة الغرض' : 'Recherche visuelle par photo',
                child: InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: _ctrl.isSending.value
                      ? null
                      : () {
                          TroclyHaptics.selection();
                          _ctrl.pickAndSendPhoto();
                        },
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.bgOf(context),
                      shape: BoxShape.circle,
                      border: Border.all(color: line),
                    ),
                    child: Icon(
                      Icons.camera_alt_outlined,
                      color: ink,
                      size: 19,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              // Voice mic button (tap for Pause/Send bar, or hold & release to send directly)
              Semantics(
                button: true,
                label: isAr
                    ? 'تسجيل رسالة صوتية بالدارجة أو العربية أو الفرنسية'
                    : 'Parler en vocal (Darija, Arabe ou Français)',
                child: GestureDetector(
                  onLongPressStart: _ctrl.isSending.value
                      ? null
                      : (_) {
                          TroclyHaptics.medium();
                          _ctrl.startVoiceRecording();
                        },
                  onLongPressEnd: _ctrl.isSending.value
                      ? null
                      : (_) async {
                          if (_ctrl.isRecording.value) {
                            await _ctrl.stopAndSendVoice();
                            _scrollToBottom();
                          }
                        },
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: _ctrl.isSending.value
                        ? null
                        : () {
                            TroclyHaptics.medium();
                            _ctrl.startVoiceRecording();
                          },
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.mic_rounded,
                        color: AppColors.accent,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _textCtrl,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _submitText(),
                  style: AppTypography.sans(size: 13.5, color: ink),
                  decoration: InputDecoration(
                    hintText: isAr
                        ? 'اكتب بالدارجة أو العربية أو الفرنسية (مثلاً: كاسكيطة)...'
                        : 'Darija, Arabe ou Français (ex. troquer casquette)…',
                    hintStyle: AppTypography.sans(size: 12.5, color: sub),
                    filled: true,
                    fillColor: AppColors.bgOf(context),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 11,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide(color: line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide(color: line),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: const BorderSide(color: AppColors.accent),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Semantics(
                button: true,
                label: isAr ? 'إرسال الرسالة' : 'Envoyer le message',
                child: InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: _ctrl.isSending.value ? null : () => _submitText(),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.send_rounded,
                      color: Colors.white,
                      size: 19,
                    ),
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../controllers/auth_controller.dart';
import '../../../../controllers/chat_controller.dart';
import '../../../../controllers/meeting_controller.dart';
import '../../../../core/i18n/app_translations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/in_app_toast.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/state_page.dart';
import '../../../../core/widgets/trocly_bottom_nav.dart';
import '../../../../core/widgets/trocly_brand_header.dart';

class QrScreen extends StatefulWidget {
  const QrScreen({Key? key}) : super(key: key);

  @override
  State<QrScreen> createState() => _QrScreenState();
}

class _QrScreenState extends State<QrScreen> {
  final MeetingController _meetingController = Get.find<MeetingController>();
  final AuthController _authController = Get.find<AuthController>();
  final GlobalKey _certBoundaryKey = GlobalKey();
  String? _meetingId;
  Timer? _syncTimer;

  Future<void> _exportCertificatePng(MeetingModel meeting) async {
    try {
      final boundary = _certBoundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;
      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final Uint8List pngBytes = byteData.buffer.asUint8List();
      final ref = _shortRef(meeting.id).replaceAll(' ', '');
      await Share.shareXFiles(
        [
          XFile.fromData(
            pngBytes,
            mimeType: 'image/png',
            name: '$ref.png',
          ),
        ],
        subject: 'Certificat Trocly ${_shortRef(meeting.id)}',
      );
    } catch (e) {
      Get.snackbar(
        'qr_export_png'.tr,
        'qr_export_error'.trParams({'error': e.toString()}),
      );
    }
  }

  List<String> get _weekdays => [
        'qr_weekday_mon'.tr,
        'qr_weekday_tue'.tr,
        'qr_weekday_wed'.tr,
        'qr_weekday_thu'.tr,
        'qr_weekday_fri'.tr,
        'qr_weekday_sat'.tr,
        'qr_weekday_sun'.tr,
      ];

  List<String> get _months => [
        'qr_month_jan'.tr,
        'qr_month_feb'.tr,
        'qr_month_mar'.tr,
        'qr_month_apr'.tr,
        'qr_month_may'.tr,
        'qr_month_jun'.tr,
        'qr_month_jul'.tr,
        'qr_month_aug'.tr,
        'qr_month_sep'.tr,
        'qr_month_oct'.tr,
        'qr_month_nov'.tr,
        'qr_month_dec'.tr,
      ];

  @override
  void initState() {
    super.initState();
    _meetingId = Get.parameters['meetingId'];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Get.isRegistered<ChatController>()) {
        Get.find<ChatController>().ensureGlobalSocket();
      }
      if (_meetingId != null) {
        _meetingController.fetchMeeting(_meetingId!);
        if (!WidgetsBinding.instance.runtimeType.toString().contains('Test')) {
          _syncTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
            if (!mounted || _meetingId == null) return;
            final prev = _meetingController.currentMeeting.value;
            if (prev != null &&
                (prev.status == 'cancelled' ||
                    prev.status == 'expired' ||
                    prev.status == 'validated' ||
                    prev.status == 'completed')) {
              return;
            }
            final prevStatus = prev?.status;
            final updated = await _meetingController.fetchMeeting(_meetingId!);
            if (!mounted || updated == null || prevStatus == null) return;
            if (prevStatus != updated.status) {
              final uid = _authController.userId.value;
              if (updated.status == 'accepted' && updated.isInitiator(uid)) {
                InAppToast.show(
                  title: 'qr_toast_confirmed_title'.tr,
                  body:
                      'qr_toast_confirmed_body'.trParams({'location': updated.proposedLocation}),
                  icon: Icons.qr_code_2_rounded,
                  accentColor: AppColors.success,
                );
              } else if (updated.status == 'cancelled' &&
                  updated.cancelledById != uid) {
                InAppToast.show(
                  title: 'qr_toast_cancelled_title'.tr,
                  body: updated.cancelReason?.isNotEmpty == true
                      ? updated.cancelReason!
                      : 'qr_toast_cancelled_body'.tr,
                  icon: Icons.event_busy_rounded,
                  accentColor: AppColors.error,
                );
              }
            }
          });
        }
      }
    });
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }

  String _hhmm(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  String _shortRef(String id) {
    final clean = id.replaceAll('-', '').toUpperCase();
    if (clean.length < 8) return 'TRC · $clean';
    return 'TRC · ${clean.substring(0, 4)} · ${clean.substring(4, 8)}';
  }

  void _showCancelDialog(MeetingModel meeting, String partnerName) {
    final reasonCtrl = TextEditingController();
    String selectedPreset = 'qr_cancel_preset_1'.tr;
    final presets = [
      'qr_cancel_preset_1'.tr,
      'qr_cancel_preset_2'.tr,
      'qr_cancel_preset_3'.tr,
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceOf(context),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  14,
                  20,
                  MediaQuery.of(ctx).viewInsets.bottom + 20,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.borderStrong,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text('qr_cancel_dialog_title'.tr,
                        style: AppTypography.serif(size: 21)),
                    const SizedBox(height: 6),
                    Text(
                      'qr_cancel_dialog_sub'.trParams({'partner': partnerName}),
                      style: AppTypography.sans(
                          size: 13, color: AppColors.textSecondary, height: 1.45),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: presets.map((p) {
                        final active = selectedPreset == p &&
                            reasonCtrl.text.trim().isEmpty;
                        return GestureDetector(
                          onTap: () {
                            setModalState(() {
                              selectedPreset = p;
                              reasonCtrl.clear();
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 13, vertical: 8),
                            decoration: BoxDecoration(
                              color: active ? AppColors.accent : AppColors.surfaceOf(context),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: active ? AppColors.accent : AppColors.lineOf(context),
                              ),
                            ),
                            child: Text(
                              p,
                              style: AppTypography.sans(
                                size: 12.5,
                                weight: FontWeight.w600,
                                color: active ? Colors.white : AppColors.inkOf(context),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: reasonCtrl,
                      onChanged: (_) => setModalState(() {}),
                      decoration: InputDecoration(
                        hintText: 'qr_cancel_other_hint'.tr,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: PrimaryButton(
                            label: 'qr_cancel_keep'.tr,
                            isOutlined: true,
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: PrimaryButton(
                            label: 'qr_cancel_confirm'.tr,
                            backgroundColor: AppColors.error,
                            onPressed: () async {
                              final chosenReason =
                                  reasonCtrl.text.trim().isNotEmpty
                                      ? reasonCtrl.text.trim()
                                      : selectedPreset;
                              Navigator.pop(ctx);
                              await _meetingController.cancelMeeting(
                                meeting.id,
                                reason: chosenReason,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = _authController.userId.value;
    final isAr = ArabicContentHelper.isArabic;

    return Scaffold(
      backgroundColor: AppColors.bgOf(context),
      bottomNavigationBar: const TroclyBottomNav(currentIndex: 3),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => Get.back(),
        ),
        title: TroclyAppBarTitle(
          pageTitle: 'nav_messages'.tr,
        ),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.verified_user_outlined, size: 21),
            tooltip: 'qr_verify_cert_title'.tr,
            onPressed: _showVerifyCertDialog,
          ),
        ],
      ),
      body: Obx(() {
        if (_meetingController.isLoading.value &&
            _meetingController.currentMeeting.value == null) {
          return Center(
            child: CircularProgressIndicator(color: AppColors.inkOf(context), strokeWidth: 2),
          );
        }

        final meeting = _meetingController.currentMeeting.value;
        if (meeting == null) {
          return StatePage(
            type: StatePageType.emptyResults,
            customTitle: 'qr_not_found_title'.tr,
            actionLabel: 'qr_not_found_action'.tr,
            onAction: () => Get.back(),
          );
        }

        if (meeting.status == 'expired') {
          return StatePage(
            type: StatePageType.meetingExpired,
            actionLabel: 'qr_expired_action'.tr,
            onAction: () => Get.offAllNamed('/messages'),
          );
        }

        final dt = meeting.scheduledAt;
        final endSlot = dt.add(const Duration(minutes: 30));
        final partnerName = meeting.partnerName(uid);
        final myQr = meeting.myQrPayload(uid);
        final partnerScannedMe = meeting.partnerScannedMe(uid);
        final iScannedPartner = meeting.iScannedPartner(uid);
        final isValidated =
            meeting.status == 'validated' || meeting.status == 'completed';
        final isCancelled = meeting.status == 'cancelled';
        final canCancel =
            meeting.status == 'proposed' || meeting.status == 'accepted';

        return Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(
                  children: [
                    // Cut-ticket card (matching Phone 6 of v3 mockup)
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surfaceOf(context),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Column(
                        children: [
                          // Top half: date + place + expiry
                          Padding(
                            padding: const EdgeInsets.all(18),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.only(right: 16),
                                  decoration: const BoxDecoration(
                                    border: Border(right: BorderSide(color: AppColors.line)),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        _weekdays[(dt.weekday - 1) % 7].toUpperCase(),
                                        style: AppTypography.eyebrow(),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${dt.day}',
                                        style: AppTypography.serif(size: 38, height: 1.0),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _months[(dt.month - 1) % 12],
                                        style: AppTypography.sans(
                                          size: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${_hhmm(dt)} – ${_hhmm(endSlot)}',
                                        style: AppTypography.sans(
                                          size: 15,
                                          weight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        meeting.proposedLocation,
                                        style: AppTypography.sans(
                                          size: 13,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        children: [
                                          const Icon(Icons.schedule_rounded,
                                              size: 14, color: AppColors.accent),
                                          const SizedBox(width: 5),
                                          Text(
                                            'Expire à ${_hhmm(meeting.expiresAt)}',
                                            style: AppTypography.sans(
                                              size: 12,
                                              weight: FontWeight.w500,
                                              color: AppColors.accent,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Perforated divider with circular ticket cutouts
                          SizedBox(
                            height: 22,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                LayoutBuilder(
                                  builder: (context, constraints) {
                                    final count = (constraints.maxWidth / 10).floor();
                                    return Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: List.generate(
                                        count,
                                        (_) => Container(
                                          width: 5,
                                          height: 1.2,
                                          color: AppColors.borderLight,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                Positioned(
                                  left: -12,
                                  child: Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceOf(context),
                                      shape: BoxShape.circle,
                                      border: Border.all(color: AppColors.line),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: -12,
                                  child: Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceOf(context),
                                      shape: BoxShape.circle,
                                      border: Border.all(color: AppColors.line),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Bottom half: cancelled, pending acceptance, or QR
                          Padding(
                            padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
                            child: isCancelled
                                ? Column(
                                    children: [
                                      Container(
                                        width: 58,
                                        height: 58,
                                        decoration: const BoxDecoration(
                                          color: AppColors.errorLight,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.event_busy_rounded,
                                          size: 28,
                                          color: AppColors.error,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        'Rendez-vous annulé',
                                        textAlign: TextAlign.center,
                                        style: AppTypography.serif(
                                          size: 20,
                                          color: AppColors.error,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        (meeting.cancelReason != null &&
                                                meeting.cancelReason!.isNotEmpty)
                                            ? meeting.cancelReason!
                                            : 'Ce rendez-vous a été annulé et les codes QR sont désactivés.',
                                        textAlign: TextAlign.center,
                                        style: AppTypography.sans(
                                          size: 13,
                                          color: AppColors.textSecondary,
                                          height: 1.45,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      PrimaryButton(
                                        label: 'Retour aux messages',
                                        isOutlined: true,
                                        onPressed: () =>
                                            Get.offAllNamed('/messages'),
                                      ),
                                    ],
                                  )
                                : meeting.status == 'proposed'
                                ? (meeting.isInitiator(uid)
                                    ? Column(
                                        children: [
                                          Container(
                                            width: 56,
                                            height: 56,
                                            decoration: const BoxDecoration(
                                              color: AppColors.accentLight,
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons.hourglass_top_rounded,
                                              size: 28,
                                              color: AppColors.accent,
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                          Text(
                                            'En attente de $partnerName',
                                            textAlign: TextAlign.center,
                                            style: AppTypography.serif(size: 19),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            'Votre proposition de rendez-vous a été envoyée. Seul $partnerName peut l\'accepter pour générer vos deux codes QR.',
                                            textAlign: TextAlign.center,
                                            style: AppTypography.sans(
                                              size: 12.5,
                                              color: AppColors.textSecondary,
                                              height: 1.45,
                                            ),
                                          ),
                                          const SizedBox(height: 14),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12, vertical: 7),
                                            decoration: BoxDecoration(
                                              color: AppColors.successLight,
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Container(
                                                  width: 7,
                                                  height: 7,
                                                  decoration: const BoxDecoration(
                                                    color: AppColors.success,
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                                const SizedBox(width: 7),
                                                Text(
                                                  'Mise à jour automatique en direct',
                                                  style: AppTypography.sans(
                                                    size: 11.5,
                                                    weight: FontWeight.w600,
                                                    color: AppColors.success,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      )
                                    : Column(
                                        children: [
                                          Container(
                                            width: 56,
                                            height: 56,
                                            decoration: const BoxDecoration(
                                              color: AppColors.accentLight,
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons.event_available_rounded,
                                              size: 28,
                                              color: AppColors.accent,
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                          Text(
                                            'Proposition de $partnerName',
                                            textAlign: TextAlign.center,
                                            style: AppTypography.serif(size: 19),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            'Acceptez ce rendez-vous pour générer vos deux codes QR personnels de validation.',
                                            textAlign: TextAlign.center,
                                            style: AppTypography.sans(
                                              size: 12.5,
                                              color: AppColors.textSecondary,
                                              height: 1.45,
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                          PrimaryButton(
                                            label: 'Accepter et générer les QR',
                                            isLoading: _meetingController.isLoading.value,
                                            onPressed: () =>
                                                _meetingController.acceptMeeting(meeting.id),
                                          ),
                                        ],
                                      ))
                                : Column(
                                    children: [
                                      Builder(builder: (_) {
                                        final isAr = ArabicContentHelper.isArabic;
                                        final scansDone =
                                            (meeting.initiatorScannedAt != null ? 1 : 0) +
                                                (meeting.responderScannedAt != null ? 1 : 0);
                                        final label = isAr
                                            ? (scansDone == 1
                                                ? 'تم مسح رمز 1/2 — في انتظار الطرف الآخر'
                                                : '$scansDone/2 عمليات مسح — اعرض رمزك وامسح رمز الآخر')
                                            : (scansDone == 1
                                                ? '1/2 scan effectué — en attente de l\'autre participant'
                                                : '$scansDone/2 scans — présentez votre QR et scannez celui de l\'autre');
                                        return Container(
                                          margin: const EdgeInsets.only(bottom: 12),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 7),
                                          decoration: BoxDecoration(
                                            color: scansDone == 1
                                                ? AppColors.accentLight
                                                : AppColors.surfaceOf(context),
                                            borderRadius: BorderRadius.circular(14),
                                            border: Border.all(color: AppColors.line),
                                          ),
                                          child: Text(
                                            label,
                                            textAlign: TextAlign.center,
                                            style: AppTypography.sans(
                                              size: 11.5,
                                              weight: FontWeight.w600,
                                              color: scansDone == 1
                                                  ? AppColors.accent
                                                  : AppColors.textSecondary,
                                            ),
                                          ),
                                        );
                                      }),
                                      if (myQr != null && myQr.isNotEmpty)
                                        QrImageView(
                                          data: myQr,
                                          version: QrVersions.auto,
                                          size: 185,
                                          eyeStyle: const QrEyeStyle(
                                            eyeShape: QrEyeShape.square,
                                            color: AppColors.ink,
                                          ),
                                          dataModuleStyle: const QrDataModuleStyle(
                                            dataModuleShape: QrDataModuleShape.square,
                                            color: AppColors.ink,
                                          ),
                                        ),
                                      const SizedBox(height: 10),
                                      InkWell(
                                        onTap: () {
                                          if (myQr != null) {
                                            Clipboard.setData(ClipboardData(text: myQr));
                                            Get.snackbar('Copié', 'Code QR copié dans le presse-papiers');
                                          }
                                        },
                                        child: Text(
                                          _shortRef(meeting.id),
                                          style: AppTypography.sans(
                                            size: 12,
                                            color: AppColors.textHint,
                                            letterSpacing: 1.5,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Digital Swap Certificate when both QR codes are validated
                    if (isValidated) ...[
                      RepaintBoundary(
                        key: _certBoundaryKey,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEAF6EE),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: AppColors.success.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.verified_rounded,
                                      size: 22, color: AppColors.success),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      isAr
                                          ? 'شهادة مقايضة موثّقة ✓'
                                          : 'Certificat d\'échange vérifié ✓',
                                      style: AppTypography.serif(
                                        size: 18,
                                        color: AppColors.success,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                isAr
                                    ? 'المرجع: ${_shortRef(meeting.id)}\nالمكان: ${meeting.proposedLocation}\nالشريك: $partnerName\nالتاريخ: ${dt.day}/${dt.month}/${dt.year} · ${_hhmm(dt)}'
                                    : 'Réf : ${_shortRef(meeting.id)}\nLieu : ${meeting.proposedLocation}\nPartenaire : $partnerName\nDate : ${dt.day}/${dt.month}/${dt.year} à ${_hhmm(dt)}',
                                style: AppTypography.sans(
                                  size: 12.5,
                                  color: AppColors.inkOf(context),
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: () {
                                      final certText =
                                          'TROCLY · CERTIFICAT D\'ÉCHANGE VÉRIFIÉ\n'
                                          'Référence : ${_shortRef(meeting.id)}\n'
                                          'Partenaires : ${_authController.userName.value} ⇄ $partnerName\n'
                                          'Lieu : ${meeting.proposedLocation}\n'
                                          'Date : ${dt.day}/${dt.month}/${dt.year} ${_hhmm(dt)}';
                                      Share.share(certText,
                                          subject:
                                              'Certificat Trocly ${_shortRef(meeting.id)}');
                                    },
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(
                                          color: AppColors.success),
                                      foregroundColor: AppColors.success,
                                    ),
                                    icon: const Icon(Icons.ios_share_rounded,
                                        size: 16),
                                    label: Text(
                                      isAr
                                          ? 'مشاركة الشهادة'
                                          : 'Partager le certificat',
                                      style: AppTypography.sans(
                                        size: 12,
                                        weight: FontWeight.w700,
                                        color: AppColors.success,
                                      ),
                                    ),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () =>
                                        _exportCertificatePng(meeting),
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(
                                          color: AppColors.success),
                                      foregroundColor: AppColors.success,
                                    ),
                                    icon: const Icon(Icons.download_rounded,
                                        size: 16),
                                    label: Text(
                                      isAr ? 'تحميل PNG' : 'Image PNG',
                                      style: AppTypography.sans(
                                        size: 12,
                                        weight: FontWeight.w700,
                                        color: AppColors.success,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Double-scan checklist (D3)
                    if (meeting.status != 'proposed' && !isCancelled) ...[
                      _checkRow(
                        context,
                        done: partnerScannedMe,
                        label: partnerScannedMe
                            ? '$partnerName a scanné votre code'
                            : 'En attente que $partnerName scanne votre code',
                      ),
                      const SizedBox(height: 10),
                      _checkRow(
                        context,
                        done: iScannedPartner,
                        label: iScannedPartner
                            ? 'Vous avez scanné le code de $partnerName'
                            : 'Scannez le code de $partnerName',
                      ),
                    ],

                    if (canCancel) ...[
                      const SizedBox(height: 16),
                      Center(
                        child: TextButton.icon(
                          onPressed: () {
                            Share.share(
                              '📍 Sécurité Trocly — J\'ai un rendez-vous d\'échange avec $partnerName à « ${meeting.proposedLocation} » le ${dt.day}/${dt.month}/${dt.year} à ${_hhmm(dt)}.',
                              subject: 'Mon rendez-vous Trocly',
                            );
                          },
                          icon: const Icon(Icons.shield_outlined,
                              size: 17, color: AppColors.success),
                          label: Text(
                            ArabicContentHelper.isArabic
                                ? 'مشاركة تفاصيل الموعد'
                                : 'Partager le rendez-vous',
                            style: AppTypography.sans(
                              size: 13,
                              weight: FontWeight.w700,
                              color: AppColors.success,
                            ),
                          ),
                        ),
                      ),
                      Center(
                        child: TextButton.icon(
                          onPressed: () => _showCancelDialog(meeting, partnerName),
                          icon: const Icon(Icons.cancel_outlined,
                              size: 17, color: AppColors.error),
                          label: Text(
                            'Annuler ce rendez-vous',
                            style: AppTypography.sans(
                              size: 13,
                              weight: FontWeight.w700,
                              color: AppColors.error,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Sticky bottom actions
            if (meeting.status != 'proposed' && !isCancelled)
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceOf(context),
                  border: const Border(top: BorderSide(color: AppColors.line)),
                ),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                child: SafeArea(
                  top: false,
                  child: isValidated
                      ? PrimaryButton(
                          label: isAr
                              ? 'تقييم الشريك $partnerName'
                              : 'Laisser un avis à $partnerName',
                          icon: Icons.star_outline_rounded,
                          backgroundColor: AppColors.success,
                          onPressed: () => Get.toNamed('/review/${meeting.id}', arguments: meeting),
                        )
                      : PrimaryButton(
                          label: isAr ? 'مسح رمز الشريك' : 'Scanner son code',
                          icon: Icons.qr_code_scanner_rounded,
                          onPressed: () async {
                            await Get.toNamed('/scan-qr/${meeting.id}');
                            _meetingController.fetchMeeting(meeting.id);
                          },
                        ),
                ),
              ),
          ],
        );
      }),
    );
  }

  Widget _checkRow(
    BuildContext context, {
    required bool done,
    required String label,
  }) {
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: done ? AppColors.success : Colors.transparent,
            shape: BoxShape.circle,
            border: Border.all(
              color: done ? AppColors.success : AppColors.borderStrong,
              width: 1.5,
            ),
          ),
          child: done
              ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
              : null,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: AppTypography.sans(
              size: 13.5,
              color: done ? AppColors.inkOf(context) : AppColors.textSecondary,
              weight: done ? FontWeight.w500 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _showVerifyCertDialog() async {
    final isAr = ArabicContentHelper.isArabic;
    final ctrl = TextEditingController();
    String? resultText;
    bool checking = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(isAr ? 'التحقق من الشهادة' : 'Vérifier un certificat'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrl,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  hintText: 'Ex: TRC-A1B2C3',
                  labelText: isAr ? 'رقم الشهادة' : 'Référence du certificat',
                ),
              ),
              if (resultText != null) ...[
                const SizedBox(height: 12),
                Text(
                  resultText!,
                  style: AppTypography.sans(size: 12.5, weight: FontWeight.w600),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(isAr ? 'إغلاق' : 'Fermer'),
            ),
            ElevatedButton(
              onPressed: checking
                  ? null
                  : () async {
                      final ref = ctrl.text.trim();
                      if (ref.isEmpty) return;
                      setModalState(() => checking = true);
                      try {
                        final res = await http.get(
                          Uri.parse('${ApiConstants.baseUrl}/meetings/verify/$ref'),
                        );
                        final data = jsonDecode(res.body);
                        if (res.statusCode == 200 && data['verified'] == true) {
                          setModalState(() {
                            resultText = isAr
                                ? 'صالح: ${data['participants'] ?? ''} (${data['location'] ?? 'مكان آمن'})'
                                : 'Valide : ${data['participants'] ?? ''} (${data['location'] ?? 'Lieu sûr'})';
                            checking = false;
                          });
                        } else {
                          setModalState(() {
                            resultText = isAr
                                ? 'الشهادة غير موجودة أو غير مصادق عليها.'
                                : 'Certificat introuvable ou non validé.';
                            checking = false;
                          });
                        }
                      } catch (_) {
                        setModalState(() {
                          resultText = isAr
                              ? 'خطأ في الشبكة أثناء التحقق.'
                              : 'Erreur réseau lors de la vérification.';
                          checking = false;
                        });
                      }
                    },
              child: Text(
                checking
                    ? (isAr ? 'جاري التحقق…' : 'Vérification…')
                    : (isAr ? 'تحقق' : 'Vérifier'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

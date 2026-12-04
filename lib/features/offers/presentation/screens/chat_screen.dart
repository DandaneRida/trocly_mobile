import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/i18n/app_translations.dart';
import '../../../../controllers/auth_controller.dart';
import '../../../../controllers/chat_controller.dart';
import '../../../../controllers/listings_controller.dart';
import '../../../../controllers/meeting_controller.dart';
import '../../../../controllers/offers_controller.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/trocly_bottom_nav.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({Key? key}) : super(key: key);

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final AuthController _authController = Get.find<AuthController>();
  final ChatController _chatController = Get.find<ChatController>();
  final OffersController _offersController = Get.find<OffersController>();
  final MeetingController? _meetingController =
      Get.isRegistered<MeetingController>() ? Get.find<MeetingController>() : null;
  final _textController = TextEditingController();
  final _scrollController = ScrollController();

  String? _offerId;
  ConversationModel? _conversation;
  OfferModel? _offerDetails;
  String _offerStatus = 'pending';
  bool _isResponder = false;
  String _otherUserName = 'Conversation';
  String _otherUserId = '';
  String _itemSummary = '';
  double _soulte = 0;

  @override
  void initState() {
    super.initState();
    _offerId = Get.parameters['offerId'];
    if (Get.arguments is ConversationModel) {
      _conversation = Get.arguments as ConversationModel;
      _offerStatus = _conversation!.offerStatus;
      _isResponder = _conversation!.isResponder;
      _otherUserName = _conversation!.otherUserName;
      _otherUserId = _conversation!.otherUserId;
      _itemSummary = _conversation!.itemSummary;
      _soulte = _conversation!.soulte;
    } else if (Get.arguments is Map) {
      final args = Map<String, dynamic>.from(Get.arguments as Map);
      if (args['otherUserName'] != null) {
        _otherUserName = args['otherUserName'].toString();
      }
      if (args['otherUserId'] != null) {
        _otherUserId = args['otherUserId'].toString();
      }
    }
    if (_offerId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _offerId == null) return;
        _chatController.messages.clear();
        _chatController.loadMessages(_offerId!);
        _chatController.connectWebSocket(_offerId!);
        _refreshOfferDetails();
        _meetingController?.fetchOfferMeeting(_offerId!);
      });
    }
  }

  Future<void> _refreshOfferDetails() async {
    if (_offerId == null) return;
    final offer = await _offersController.fetchOfferById(_offerId!);
    if (offer != null && mounted) {
      final uid = _authController.userId.value;
      final responder = offer.responderId.isNotEmpty && offer.responderId == uid;
      setState(() {
        _offerDetails = offer;
        _offerStatus = offer.status;
        _isResponder = responder;
        _soulte = offer.soulte ?? _soulte;
        if (responder) {
          if (offer.initiatorName.isNotEmpty) _otherUserName = offer.initiatorName;
          if (offer.initiatorId.isNotEmpty) _otherUserId = offer.initiatorId;
        } else {
          if (offer.responderName.isNotEmpty) _otherUserName = offer.responderName;
          if (offer.responderId.isNotEmpty) _otherUserId = offer.responderId;
        }
        if (offer.items.isNotEmpty) {
          _itemSummary = offer.items.map((e) => e.title).join(' ↔ ');
        }
      });
    }
  }

  void _showOfferDetailsSheet() {
    final offer = _offerDetails;
    if (offer == null) {
      _refreshOfferDetails();
      return;
    }
    final initiatorItems = offer.items
        .where((i) => i.ownerId.isEmpty || i.ownerId == offer.initiatorId)
        .toList();
    final responderItems = offer.items
        .where((i) => i.ownerId.isNotEmpty && i.ownerId == offer.responderId)
        .toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.paper,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.72,
            maxChildSize: 0.92,
            minChildSize: 0.45,
            builder: (_, scrollCtrl) {
              return ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'offer_details_title'.tr,
                          style: AppTypography.serif(size: 21),
                        ),
                      ),
                      if ((offer.soulte ?? 0) > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.accentLight,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            'soulte_possible'.tr,
                            style: AppTypography.sans(
                              size: 11.5,
                              weight: FontWeight.w700,
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'tap_to_inspect'.tr,
                    style: AppTypography.sans(
                        size: 12, color: AppColors.textSecondary),
                  ),
                  if (offer.message.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Text(
                        '« ${offer.message.trim()} »',
                        style: AppTypography.sans(
                            size: 13, color: AppColors.ink, height: 1.4),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text(
                    '${'offered_items'.tr} (${offer.initiatorName})',
                    style: AppTypography.eyebrow(color: AppColors.accent),
                  ),
                  const SizedBox(height: 8),
                  ...initiatorItems.map((it) => _offerItemPreviewCard(it, ctx)),
                  if (responderItems.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(
                      '${'target_items'.tr} (${offer.responderName})',
                      style: AppTypography.eyebrow(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 8),
                    ...responderItems.map((it) => _offerItemPreviewCard(it, ctx)),
                  ],
                  if (_isResponder && _offerStatus == 'pending') ...[
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: _compactBtn(
                            label: 'reject'.tr,
                            borderColor: AppColors.line,
                            fg: AppColors.textSecondary,
                            onTap: () async {
                              Navigator.pop(ctx);
                              if (_offerId != null) {
                                final ok = await _offersController
                                    .rejectOffer(_offerId!);
                                if (ok && mounted) {
                                  setState(() => _offerStatus = 'rejected');
                                }
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _compactBtn(
                            label: 'accept'.tr,
                            bg: AppColors.accent,
                            fg: Colors.white,
                            onTap: () async {
                              Navigator.pop(ctx);
                              if (_offerId != null) {
                                final ok = await _offersController
                                    .acceptOffer(_offerId!);
                                if (ok && mounted) {
                                  setState(() => _offerStatus = 'accepted');
                                }
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _offerItemPreviewCard(OfferItemModel item, BuildContext modalCtx) {
    final photo = item.photos.isNotEmpty ? item.photos.first : null;
    return GestureDetector(
      onTap: () {
        Navigator.pop(modalCtx);
        Get.toNamed('/listing/${item.id}', arguments: item.listingModel);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          boxShadow: AppColors.cardShadow,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: 82,
                height: 82,
                color: AppColors.imagePlaceholder,
                child: photo != null && photo.isNotEmpty
                    ? Image.network(
                        photo,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.photo_outlined,
                          color: AppColors.textSecondary,
                        ),
                      )
                    : const Icon(
                        Icons.inventory_2_outlined,
                        color: AppColors.textSecondary,
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.localizedTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.sans(
                        size: 14, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${item.localizedCategory} · ${item.localizedCondition} · ${item.localizedCity}',
                    style: AppTypography.sans(
                        size: 11.5, color: AppColors.textSecondary),
                  ),
                  if (item.localizedDescription.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      item.localizedDescription.trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.sans(
                          size: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                size: 18, color: AppColors.textHint),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _chatController.disconnectWebSocket(silent: true);
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    final text = _textController.text.trim();
    if (text.isEmpty || _offerId == null) return;
    _chatController.sendMessage(_offerId!, text);
    _chatController.setTyping(_offerId!, false);
    _textController.clear();
  }

  Future<void> _sendQuickPhoto() async {
    if (_offerId == null) return;
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1000,
      imageQuality: 82,
    );
    if (picked == null) return;
    final listingsCtrl = Get.isRegistered<ListingsController>()
        ? Get.find<ListingsController>()
        : Get.put(ListingsController());
    final url = await listingsCtrl.uploadImage(picked);
    if (url != null && url.isNotEmpty) {
      await _chatController.sendMessage(_offerId!, '[PHOTO:$url]');
    }
  }

  void _sendSafeSpotMenu() {
    if (_offerId == null) return;
    final isAr = ArabicContentHelper.isArabic;
    final spots = [
      'Gare ONCF Meknès Al Amir',
      'Campus ENSAM Meknès — Marjane',
      'Borj Fez Mall',
      'Gare TGV Casa-Voyageurs',
      'Gare Rabat-Agdal',
      'Gare ONCF Marrakech — Guéliz',
    ];
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.paper,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isAr ? 'اقتراح نقطة التقاء آمنة' : 'Partager un lieu sûr',
                style: AppTypography.serif(size: 19),
              ),
              const SizedBox(height: 10),
              ...spots.map(
                (s) => ListTile(
                  dense: true,
                  leading: const Icon(Icons.location_on_outlined,
                      color: AppColors.accent),
                  title: Text(s,
                      style: AppTypography.sans(
                          size: 13.5, weight: FontWeight.w600)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _chatController.sendMessage(_offerId!, '[LIEU:$s]');
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Phase 1.2 — Contre-proposition directe depuis le chat (Écran 14)
  Future<void> _showCounterOfferSheet() async {
    if (_offerId == null) return;
    final listingsCtrl = Get.isRegistered<ListingsController>()
        ? Get.find<ListingsController>()
        : Get.put(ListingsController());
    await listingsCtrl.fetchMyListings(status: 'active');
    if (!mounted) return;

    final selectedIds = <String>{
      ...listingsCtrl.myListings.take(1).map((e) => e.id),
    };
    bool soultePossible = _soulte > 0;
    final msgCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.paper,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final myItems = listingsCtrl.myListings;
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
                    const SizedBox(height: 16),
                    Text('Contre-proposer',
                        style: AppTypography.serif(size: 21)),
                    const SizedBox(height: 4),
                    Text(
                      'Ajustez les objets inclus ou l\'option soulte (sans prix fixe).',
                      style: AppTypography.sans(
                          size: 12.5, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 14),
                    if (myItems.isNotEmpty)
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 170),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: myItems.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 6),
                          itemBuilder: (_, i) {
                            final it = myItems[i];
                            final checked = selectedIds.contains(it.id);
                            return CheckboxListTile(
                              dense: true,
                              contentPadding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              tileColor: AppColors.surface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              activeColor: AppColors.accent,
                              value: checked,
                              title: Text(it.title,
                                  style: AppTypography.sans(
                                      size: 13.5, weight: FontWeight.w600)),
                              subtitle: Text(it.city,
                                  style: AppTypography.sans(
                                      size: 11.5,
                                      color: AppColors.textSecondary)),
                              onChanged: (v) {
                                setModalState(() {
                                  if (v == true) {
                                    selectedIds.add(it.id);
                                  } else {
                                    selectedIds.remove(it.id);
                                  }
                                });
                              },
                            );
                          },
                        ),
                      ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Soulte possible (à discuter)',
                              style: AppTypography.sans(
                                  size: 13, weight: FontWeight.w600)),
                          Switch(
                            value: soultePossible,
                            activeTrackColor: AppColors.accent,
                            onChanged: (v) =>
                                setModalState(() => soultePossible = v),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: msgCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Message d\'accompagnement (facultatif)…',
                      ),
                    ),
                    const SizedBox(height: 16),
                    PrimaryButton(
                      label: 'Envoyer la contre-proposition',
                      onPressed: () async {
                        Navigator.pop(ctx);
                        final counter =
                            await _offersController.createCounterOffer(
                          originalOfferId: _offerId!,
                          counterListingIds: selectedIds.toList(),
                          soultePossible: soultePossible,
                          message: msgCtrl.text.trim(),
                        );
                        if (counter != null && mounted) {
                          Get.offNamed('/chat/${counter.id}');
                        }
                      },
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
    final otherName = _otherUserName;
    final initials = otherName
        .split(' ')
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
    final status = _offerStatus;
    final soulte = _soulte;
    final canPlanMeeting = status == 'accepted';

    return Scaffold(
      backgroundColor: AppColors.paper,
      bottomNavigationBar: const TroclyBottomNav(currentIndex: 3),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => Get.back(),
        ),
        titleSpacing: 0,
        title: Row(
          children: [
            GestureDetector(
              onTap: () => Get.offAllNamed('/feed'),
              child: AppTypography.wordmark(size: 17),
            ),
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 17,
              backgroundColor: AppColors.bubble,
              child: Text(
                initials.isEmpty ? 'T' : initials,
                style: AppTypography.sans(size: 12, weight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(otherName, style: AppTypography.sans(size: 14.5, weight: FontWeight.w600)),
                  Obx(() => Text(
                        _chatController.isConnected.value
                            ? (ArabicContentHelper.isArabic
                                ? 'متصل · مباشر'
                                : 'En ligne · Temps réel')
                            : (ArabicContentHelper.isArabic
                                ? 'جاري الاتصال...'
                                : 'Connexion...'),
                        style: AppTypography.sans(
                          size: 11,
                          color: _chatController.isConnected.value
                              ? AppColors.success
                              : AppColors.textHint,
                        ),
                      )),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (canPlanMeeting)
            Obx(() {
              final activeMeeting = _offerId != null
                  ? _meetingController?.activeMeetingForOffer(_offerId!)
                  : null;
              return IconButton(
                icon: Icon(
                  activeMeeting != null
                      ? Icons.qr_code_2_rounded
                      : Icons.calendar_today_outlined,
                  size: 20,
                  color: AppColors.accent,
                ),
                tooltip: activeMeeting != null
                    ? 'Voir le rendez-vous QR'
                    : 'Proposer un rendez-vous',
                onPressed: () {
                  if (_offerId == null) return;
                  if (activeMeeting != null) {
                    Get.toNamed('/my-qr/${activeMeeting.id}');
                  } else {
                    Get.toNamed('/plan-meeting/$_offerId', arguments: {
                      'offerId': _offerId,
                      'responderId': _otherUserId,
                      'otherUserName': otherName,
                    });
                  }
                },
              );
            }),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: Column(
        children: [
          // Pinned offer summary card (modern white rounded card)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              boxShadow: AppColors.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      status == 'accepted'
                          ? 'offer_accepted'.tr
                          : status == 'rejected'
                              ? 'offer_rejected'.tr
                              : status == 'cancelled'
                                  ? 'offer_cancelled'.tr
                                  : status == 'countered'
                                      ? 'offer_countered'.tr
                                      : _isResponder
                                          ? 'offer_received'.tr
                                          : 'offer_sent'.tr,
                      style: AppTypography.eyebrow(
                        color: status == 'accepted'
                            ? AppColors.success
                            : (status == 'rejected' || status == 'cancelled')
                                ? AppColors.error
                                : AppColors.accent,
                      ),
                    ),
                    if (soulte > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.accentLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'soulte_possible'.tr,
                          style: AppTypography.sans(
                            size: 11,
                            weight: FontWeight.w700,
                            color: AppColors.accent,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _itemSummary.isNotEmpty
                      ? _itemSummary
                      : status == 'cancelled'
                          ? 'Annonce supprimée · Échange annulé'
                          : status == 'rejected'
                              ? 'Proposition déclinée'
                              : 'Échange en cours de négociation',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.sans(size: 13.5, weight: FontWeight.w600),
                ),
                if (_offerDetails != null && _offerDetails!.items.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: _showOfferDetailsSheet,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 7),
                      decoration: BoxDecoration(
                        color: AppColors.paper,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.visibility_outlined,
                              size: 15, color: AppColors.accent),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              '${'view_offer_details'.tr} (${_offerDetails!.items.length})',
                              style: AppTypography.sans(
                                size: 12,
                                weight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded,
                              size: 16, color: AppColors.textSecondary),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 11),
                if (status == 'accepted')
                  _buildMeetingBanner(otherName)
                else if (status == 'rejected' || status == 'cancelled')
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: AppColors.errorLight,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.event_busy_rounded,
                            size: 16, color: AppColors.error),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            status == 'rejected'
                                ? 'Cette proposition d\'échange a été refusée.'
                                : 'Une annonce de cet échange a été supprimée — impossible de planifier un rendez-vous.',
                            style: AppTypography.sans(
                              size: 12,
                              weight: FontWeight.w600,
                              color: AppColors.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (_isResponder)
                  Row(
                    children: [
                      Expanded(
                        child: _compactBtn(
                          label: 'reject'.tr,
                          borderColor: AppColors.line,
                          fg: AppColors.textSecondary,
                          onTap: () async {
                            if (_offerId != null) {
                              final ok = await _offersController.rejectOffer(_offerId!);
                              if (ok && mounted) {
                                setState(() => _offerStatus = 'rejected');
                              }
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _compactBtn(
                          label: 'counter_offer'.tr,
                          borderColor: AppColors.accent,
                          fg: AppColors.accent,
                          onTap: _showCounterOfferSheet,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _compactBtn(
                          label: 'accept'.tr,
                          bg: AppColors.accent,
                          fg: Colors.white,
                          onTap: () async {
                            if (_offerId != null) {
                              final ok = await _offersController.acceptOffer(_offerId!);
                              if (ok && mounted) {
                                setState(() => _offerStatus = 'accepted');
                              }
                            }
                          },
                        ),
                      ),
                    ],
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: AppColors.accentLight,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.hourglass_top_rounded,
                            size: 15, color: AppColors.accent),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'En attente de réponse de $otherName (seul le destinataire peut accepter)',
                            style: AppTypography.sans(
                              size: 12,
                              weight: FontWeight.w600,
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // Messages stream
          Expanded(
            child: Obx(() {
              final messages = _chatController.messages;
              final typing = _chatController.typingUsers;

              if (messages.isEmpty && _chatController.isMessagesLoading.value) {
                return const Center(
                  child: CircularProgressIndicator(
                      color: AppColors.accent, strokeWidth: 2.5),
                );
              }

              if (messages.isEmpty && !_chatController.isMessagesLoading.value) {
                return Center(
                  child: Text(
                    'Envoyez un premier message pour convenir des détails.',
                    style: AppTypography.sans(size: 13, color: AppColors.textSecondary),
                  ),
                );
              }

              return ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                itemCount: messages.length + (typing.isNotEmpty ? 1 : 0),
                itemBuilder: (ctx, idx) {
                  if (idx == messages.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '$otherName est en train d\'écrire…',
                        style: AppTypography.sans(size: 11.5, color: AppColors.textHint),
                      ),
                    );
                  }

                  final msg = messages[idx];
                  final isMe = msg.isMe;

                  return Align(
                    alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.76,
                      ),
                      decoration: BoxDecoration(
                        color: isMe ? AppColors.accent : AppColors.surface,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(18),
                          topRight: const Radius.circular(18),
                          bottomLeft: Radius.circular(isMe ? 18 : 6),
                          bottomRight: Radius.circular(isMe ? 6 : 18),
                        ),
                        boxShadow: AppColors.pillShadow,
                      ),
                      child: Column(
                        crossAxisAlignment:
                            isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                        children: [
                          if (msg.content.startsWith('[PHOTO:') &&
                              msg.content.endsWith(']')) ...[
                            Builder(builder: (_) {
                              final raw = msg.content.substring(7, msg.content.length - 1);
                              final full = raw.startsWith('http')
                                  ? raw
                                  : '${ApiConstants.baseUrl}${raw.startsWith('/') ? raw : '/$raw'}';
                              return ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  full,
                                  width: 195,
                                  height: 165,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Text(
                                    '📷 Photo',
                                    style: AppTypography.sans(
                                      size: 13,
                                      color: isMe ? Colors.white : AppColors.ink,
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ] else if (msg.content.startsWith('[LIEU:') &&
                              msg.content.endsWith(']')) ...[
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.location_on_rounded,
                                  size: 16,
                                  color: isMe ? Colors.white : AppColors.accent,
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    msg.content.substring(6, msg.content.length - 1),
                                    style: AppTypography.sans(
                                      size: 13,
                                      weight: FontWeight.w700,
                                      color: isMe ? Colors.white : AppColors.ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ] else
                            Text(
                              msg.content,
                              style: AppTypography.sans(
                                size: 13.5,
                                color: isMe ? Colors.white : AppColors.ink,
                                height: 1.35,
                              ),
                            ),
                          const SizedBox(height: 3),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                msg.timestampStr,
                                style: AppTypography.sans(
                                  size: 10,
                                  color: isMe ? Colors.white70 : AppColors.textHint,
                                ),
                              ),
                              if (isMe) ...[
                                const SizedBox(width: 4),
                                Icon(
                                  msg.readAt != null
                                      ? Icons.done_all_rounded
                                      : Icons.check_rounded,
                                  size: 13,
                                  color: msg.readAt != null
                                      ? Colors.white
                                      : Colors.white70,
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            }),
          ),

          // Quick replies
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                'Toujours disponible ?',
                'D\'accord pour l\'échange !',
                'Soulte possible ?',
                'On se retrouve à…',
              ].map((phrase) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8, bottom: 4),
                  child: ActionChip(
                    label: Text(
                      phrase,
                      style: AppTypography.sans(
                        size: 11.5,
                        color: AppColors.inkOf(context),
                      ),
                    ),
                    backgroundColor: AppColors.surfaceOf(context),
                    side: BorderSide(color: AppColors.lineOf(context)),
                    onPressed: () {
                      _textController.text = phrase;
                      _textController.selection = TextSelection.fromPosition(
                        TextPosition(offset: phrase.length),
                      );
                    },
                  ),
                );
              }).toList(),
            ),
          ),

          // Composer bar
          Container(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.line)),
            ),
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  if (canPlanMeeting)
                    IconButton(
                      icon: const Icon(Icons.calendar_today_outlined, size: 20, color: AppColors.accent),
                      onPressed: () {
                        if (_offerId != null) {
                          Get.toNamed('/plan-meeting/$_offerId', arguments: {
                            'offerId': _offerId,
                            'responderId': _otherUserId,
                            'otherUserName': otherName,
                          });
                        }
                      },
                    ),
                  IconButton(
                    icon: const Icon(Icons.photo_camera_outlined,
                        size: 20, color: AppColors.textSecondary),
                    tooltip: ArabicContentHelper.isArabic ? 'إرسال صورة' : 'Envoyer une photo',
                    onPressed: _sendQuickPhoto,
                  ),
                  IconButton(
                    icon: const Icon(Icons.location_on_outlined,
                        size: 20, color: AppColors.textSecondary),
                    tooltip: ArabicContentHelper.isArabic ? 'نقطة آمنة' : 'Partager un lieu sûr',
                    onPressed: _sendSafeSpotMenu,
                  ),
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      onChanged: (v) {
                        if (_offerId != null) {
                          _chatController.setTyping(_offerId!, v.trim().isNotEmpty);
                        }
                      },
                      onSubmitted: (_) => _sendMessage(),
                      decoration: InputDecoration(
                        hintText: 'Message',
                        filled: true,
                        fillColor: AppColors.paper,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(color: AppColors.line),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: _sendMessage,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: const BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                        boxShadow: AppColors.coralShadow,
                      ),
                      child: const Icon(Icons.arrow_forward_rounded, size: 19, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _fmtMeetingSlot(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')} · $hh:$mm';
  }

  Widget _buildMeetingBanner(String otherName) {
    final mc = _meetingController;
    final oid = _offerId ?? '';
    if (mc == null || oid.isEmpty) {
      return SizedBox(
        height: 40,
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: () {
            Get.toNamed('/plan-meeting/$_offerId', arguments: {
              'offerId': _offerId,
              'responderId': _otherUserId,
              'otherUserName': otherName,
            });
          },
          icon: const Icon(Icons.calendar_today_outlined, size: 15),
          label: Text('plan_qr_meeting'.tr),
        ),
      );
    }

    return Obx(() {
      final active = mc.activeMeetingForOffer(oid);
      final uid = _authController.userId.value;

      // 1. Aucun rendez-vous actif (NULL, CANCELLED, EXPIRED)
      if (active == null) {
        return SizedBox(
          height: 40,
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () {
              Get.toNamed('/plan-meeting/$oid', arguments: {
                'offerId': oid,
                'responderId': _otherUserId,
                'otherUserName': otherName,
              });
            },
            icon: const Icon(Icons.calendar_today_outlined, size: 15),
            label: Text('plan_qr_meeting'.tr),
          ),
        );
      }

      // 2. Statut ACCEPTED (Confirmé) -> Voir mon QR Code / Rendez-vous
      if (active.status == 'accepted') {
        return SizedBox(
          height: 42,
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.success,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Get.toNamed('/my-qr/${active.id}'),
            icon: const Icon(Icons.qr_code_2_rounded, size: 18),
            label: Text(
              ArabicContentHelper.isArabic
                  ? 'عرض رمز QR / الموعد'
                  : 'Voir mon QR Code / Rendez-vous',
            ),
          ),
        );
      }

      // 3. Statut PENDING ('proposed')
      final isCreator = active.isInitiator(uid);
      final slotText =
          '${active.proposedLocation} · ${_fmtMeetingSlot(active.scheduledAt)}';

      if (isCreator) {
        // Pour le créateur (A): "En attente de confirmation..." + Voir détails + Annuler
        return Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: AppColors.accentLight,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.accent.withValues(alpha: 0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.hourglass_top_rounded,
                      size: 16, color: AppColors.accent),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      ArabicContentHelper.isArabic
                          ? 'في انتظار التأكيد...'
                          : 'En attente de confirmation...',
                      style: AppTypography.sans(
                        size: 12.5,
                        weight: FontWeight.w700,
                        color: AppColors.accent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                slotText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.sans(
                  size: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 9),
              Row(
                children: [
                  Expanded(
                    child: _compactBtn(
                      label: ArabicContentHelper.isArabic
                          ? 'التفاصيل'
                          : 'Voir détails',
                      borderColor: AppColors.accent.withValues(alpha: 0.4),
                      fg: AppColors.accent,
                      onTap: () => Get.toNamed('/my-qr/${active.id}'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _compactBtn(
                      label: ArabicContentHelper.isArabic ? 'إلغاء' : 'Annuler',
                      borderColor: AppColors.error.withValues(alpha: 0.35),
                      fg: AppColors.error,
                      onTap: () async {
                        await mc.cancelMeeting(
                          active.id,
                          reason: 'Annulé par le proposant',
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }

      // Pour le destinataire (B): Accepter ou Refuser / Proposer un autre créneau
      return Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: AppColors.accentLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.accent.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.event_available_rounded,
                    size: 16, color: AppColors.accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    ArabicContentHelper.isArabic
                        ? 'مقترح موعد QR جديد'
                        : 'Proposition de rendez-vous QR reçue',
                    style: AppTypography.sans(
                      size: 12.5,
                      weight: FontWeight.w700,
                      color: AppColors.accent,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              slotText,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.sans(
                size: 12,
                weight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                Expanded(
                  child: _compactBtn(
                    label: ArabicContentHelper.isArabic
                        ? 'وقت آخر / رفض'
                        : 'Autre créneau',
                    borderColor: AppColors.line,
                    fg: AppColors.textSecondary,
                    onTap: () async {
                      final cancelled = await mc.cancelMeeting(
                        active.id,
                        reason: 'Autre créneau souhaité',
                      );
                      if (cancelled != null) {
                        Get.toNamed('/plan-meeting/$oid', arguments: {
                          'offerId': oid,
                          'responderId': _otherUserId,
                          'otherUserName': otherName,
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _compactBtn(
                    label: ArabicContentHelper.isArabic ? 'قبول' : 'Accepter',
                    bg: AppColors.accent,
                    fg: Colors.white,
                    onTap: () async {
                      final accepted = await mc.acceptMeeting(active.id);
                      if (accepted != null) {
                        Get.toNamed('/my-qr/${accepted.id}');
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }

  Widget _compactBtn({
    required String label,
    Color? bg,
    Color? borderColor,
    required Color fg,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg ?? Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          border: borderColor != null ? Border.all(color: borderColor) : null,
        ),
        child: Text(
          label,
          style: AppTypography.sans(size: 12.5, weight: FontWeight.w600, color: fg),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../meeting/presentation/screens/scan_qr_screen.dart';
import '../../../../controllers/auth_controller.dart';
import '../../../../controllers/cycles_controller.dart';
import '../../../../core/i18n/app_translations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/swap_celebration.dart';
import '../../../../core/widgets/trocly_image.dart';
import '../../../../core/widgets/trocly_bottom_nav.dart';
import '../../../../core/widgets/trocly_brand_header.dart';

/// Hub screen listing AI-detected 3-Way Barter Cycles (A -> B -> C -> A) and active tripartite swaps.
class CyclesHubScreen extends StatefulWidget {
  const CyclesHubScreen({Key? key}) : super(key: key);

  @override
  State<CyclesHubScreen> createState() => _CyclesHubScreenState();
}

class _CyclesHubScreenState extends State<CyclesHubScreen>
    with SingleTickerProviderStateMixin {
  final CyclesController _cyclesCtrl = Get.find<CyclesController>();
  final AuthController _authCtrl = Get.find<AuthController>();
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _cyclesCtrl.refreshAll();
    });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
          pageTitle: isAr ? 'مقايضة ثلاثية (A⇄B⇄C)' : 'Échange à 3 (Cycles)',
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(44),
          child: Container(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.line)),
            ),
            child: TabBar(
              controller: _tabCtrl,
              indicatorColor: AppColors.accent,
              labelColor: AppColors.accent,
              unselectedLabelColor: AppColors.textSecondary,
              labelStyle:
                  AppTypography.sans(size: 13, weight: FontWeight.w700),
              dividerColor: Colors.transparent,
              tabs: [
                Tab(
                  text: isAr ? 'دورات مكتشفة 🔄' : 'Cycles détectés 🔄',
                ),
                Obx(
                  () => Tab(
                    text: isAr
                        ? 'مقايضاتي الثلاثية (${_cyclesCtrl.myCycles.length})'
                        : 'Mes cycles (${_cyclesCtrl.myCycles.length})',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: Obx(() {
        if (_cyclesCtrl.isLoading.value &&
            _cyclesCtrl.discoveredCycles.isEmpty &&
            _cyclesCtrl.myCycles.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.accent),
          );
        }
        return TabBarView(
          controller: _tabCtrl,
          children: [
            _buildDetectedTab(context, isAr),
            _buildMyCyclesTab(context, isAr),
          ],
        );
      }),
    );
  }

  Widget _buildDetectedTab(BuildContext context, bool isAr) {
    final list = _cyclesCtrl.discoveredCycles;
    if (list.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: AppColors.accentLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.hub_outlined,
                  size: 30,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                isAr
                    ? 'لا توجد دورة ثلاثية حالياً'
                    : 'Aucun cycle à 3 détecté pour l\'instant',
                textAlign: TextAlign.center,
                style: AppTypography.serif(size: 20),
              ),
              const SizedBox(height: 8),
              Text(
                isAr
                    ? 'أضف إعلاناً وحدد رغباتك في المقايضة ليكتشف الذكاء الاصطناعي دورات تبادل ثلاثية (A → B → C → A).'
                    : 'Publiez une annonce avec vos souhaits d\'échange : l\'algorithme détecte automatiquement quand A veut B, B veut C et C veut A !',
                textAlign: TextAlign.center,
                style: AppTypography.sans(
                  size: 13,
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: _cyclesCtrl.refreshAll,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        itemCount: list.length,
        itemBuilder: (_, i) => _buildCycleCard(
          context,
          list[i],
          isAr,
          isDetected: true,
        ),
      ),
    );
  }

  Widget _buildMyCyclesTab(BuildContext context, bool isAr) {
    final list = _cyclesCtrl.myCycles;
    if (list.isEmpty) {
      return Center(
        child: Text(
          isAr
              ? 'لم تشارك في أي مقايضة ثلاثية بعد.'
              : 'Vous n\'avez pas encore d\'échange à 3 actif.',
          style: AppTypography.sans(size: 13.5, color: AppColors.textSecondary),
        ),
      );
    }
    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: _cyclesCtrl.refreshAll,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        itemCount: list.length,
        itemBuilder: (_, i) => _buildCycleCard(
          context,
          list[i],
          isAr,
          isDetected: false,
        ),
      ),
    );
  }

  Widget _buildCycleCard(
    BuildContext context,
    CycleModel c,
    bool isAr, {
    required bool isDetected,
  }) {
    final uid = _authCtrl.userId.value;
    final amInCycle = c.stepA.userId == uid ||
        c.stepB.userId == uid ||
        c.stepC.userId == uid;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppColors.cardShadow,
        border: Border.all(
          color: amInCycle
              ? AppColors.accent.withValues(alpha: 0.35)
              : AppColors.line,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.accentLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.loop_rounded,
                        size: 14, color: AppColors.accent),
                    const SizedBox(width: 4),
                    Text(
                      '${c.matchScore}% ${isAr ? "توافق ثلاثي" : "Cycle à 3"}',
                      style: AppTypography.sans(
                        size: 11.5,
                        weight: FontWeight.w700,
                        color: AppColors.accent,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (!isDetected || c.id.isNotEmpty)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: c.status == 'accepted' || c.status == 'completed'
                        ? AppColors.successLight
                        : AppColors.surfaceOf(context),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    c.status == 'accepted'
                        ? (isAr ? 'مؤكد 3/3 ✅' : 'Confirmé 3/3 ✅')
                        : c.status == 'completed'
                            ? (isAr ? 'مكتمل' : 'Terminé')
                            : '${c.acceptedCount}/3 ${isAr ? "موافقون" : "validés"}',
                    style: AppTypography.sans(
                      size: 11,
                      weight: FontWeight.w700,
                      color: c.status == 'accepted'
                          ? AppColors.success
                          : AppColors.inkOf(context),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),

          // Visual 3-node loop: StepA -> StepC -> StepB -> StepA
          Row(
            children: [
              Expanded(child: _miniNode(context, c.stepA, c.acceptedByA)),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Icon(Icons.arrow_forward_rounded,
                    size: 16, color: AppColors.accent),
              ),
              Expanded(child: _miniNode(context, c.stepC, c.acceptedByC)),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Icon(Icons.arrow_forward_rounded,
                    size: 16, color: AppColors.accent),
              ),
              Expanded(child: _miniNode(context, c.stepB, c.acceptedByB)),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surfaceOf(context),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _transferLine(
                  giver: c.stepA.userName,
                  item: c.stepA.localizedTitle,
                  receiver: c.stepC.userName,
                  isAr: isAr,
                  context: context,
                ),
                const SizedBox(height: 4),
                _transferLine(
                  giver: c.stepC.userName,
                  item: c.stepC.localizedTitle,
                  receiver: c.stepB.userName,
                  isAr: isAr,
                  context: context,
                ),
                const SizedBox(height: 4),
                _transferLine(
                  giver: c.stepB.userName,
                  item: c.stepB.localizedTitle,
                  receiver: c.stepA.userName,
                  isAr: isAr,
                  context: context,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.place_outlined,
                  size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${isAr ? "نقطة التقاء مقترحة:" : "Point central sûr :"} ${c.meetingHubName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.sans(
                    size: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (c.id.isNotEmpty)
            PrimaryButton(
              label: isAr
                  ? 'فتح غرفة التبادل الثلاثي'
                  : 'Ouvrir l\'échange à 3 (${c.acceptedCount}/3)',
              icon: Icons.hub_rounded,
              onPressed: () => Get.toNamed('/cycle/${c.id}'),
            )
          else if (amInCycle)
            PrimaryButton(
              label: isAr
                  ? 'اقتراح هذه المقايضة الثلاثية'
                  : 'Lancer cet échange à 3',
              icon: Icons.swap_calls_rounded,
              isLoading: _cyclesCtrl.isSubmitting.value,
              onPressed: () async {
                final created = await _cyclesCtrl.proposeCycle(c);
                if (created != null && created.id.isNotEmpty) {
                  Get.toNamed('/cycle/${created.id}');
                }
              },
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.surfaceOf(context),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                isAr
                    ? 'دورة ثلاثية نشطة في مجتمع تروكلي'
                    : 'Exemple de cycle détecté dans la communauté Trocly',
                textAlign: TextAlign.center,
                style: AppTypography.sans(
                  size: 12,
                  weight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _miniNode(
    BuildContext context,
    CycleStepNode node,
    bool accepted,
  ) {
    final photo = node.photos.isNotEmpty ? node.photos.first : null;
    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 58,
                height: 58,
                color: AppColors.imagePlaceholder,
                child: photo != null
                    ? TroclyImage(url: photo, fit: BoxFit.cover)
                    : const Icon(
                        Icons.inventory_2_outlined,
                        size: 22,
                        color: AppColors.textSecondary,
                      ),
              ),
            ),
            if (accepted)
              Positioned(
                right: -4,
                bottom: -4,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check, size: 11, color: Colors.white),
                ),
              ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          node.localizedTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: AppTypography.sans(size: 11.5, weight: FontWeight.w700),
        ),
        Text(
          node.userName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: AppTypography.sans(size: 10.5, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _transferLine({
    required BuildContext context,
    required String giver,
    required String item,
    required String receiver,
    required bool isAr,
  }) {
    return Row(
      children: [
        const Icon(Icons.subdirectory_arrow_right_rounded,
            size: 14, color: AppColors.accent),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            isAr
                ? '$giver يعطي « $item » إلى $receiver'
                : '$giver donne « $item » à $receiver',
            style: AppTypography.sans(
              size: 11.5,
              color: AppColors.inkOf(context),
            ),
          ),
        ),
      ],
    );
  }
}

/// Detailed 3-Way Cycle Room: consensus status (3/3), central safe meeting point, and live 3-user group chat!
class CycleDetailScreen extends StatefulWidget {
  const CycleDetailScreen({Key? key}) : super(key: key);

  @override
  State<CycleDetailScreen> createState() => _CycleDetailScreenState();
}

class _CycleDetailScreenState extends State<CycleDetailScreen> {
  final CyclesController _cyclesCtrl = Get.find<CyclesController>();
  final AuthController _authCtrl = Get.find<AuthController>();
  final _msgCtrl = TextEditingController();
  String? _cycleId;

  @override
  void initState() {
    super.initState();
    _cycleId = Get.parameters['id'];
    if (_cycleId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _cyclesCtrl.fetchCycleById(_cycleId!);
      });
    }
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ArabicContentHelper.isArabic;
    final uid = _authCtrl.userId.value;

    return Scaffold(
      backgroundColor: AppColors.bgOf(context),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => Get.back(),
        ),
        title: TroclyAppBarTitle(
          pageTitle: isAr ? 'غرفة التبادل الثلاثي' : 'Salon Échange à 3',
        ),
      ),
      body: Obx(() {
        final c = _cyclesCtrl.activeCycle.value;
        if (c == null || (_cycleId != null && c.id != _cycleId)) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.accent),
          );
        }

        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                children: [
                  // Top Cycle Consensus Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceOf(context),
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
                              isAr
                                  ? 'موافقة الأطراف الثلاثة (${c.acceptedCount}/3)'
                                  : 'Validation tripartite (${c.acceptedCount}/3)',
                              style: AppTypography.serif(size: 17),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: c.status == 'accepted' ||
                                        c.status == 'completed'
                                    ? AppColors.successLight
                                    : c.status == 'rejected'
                                        ? AppColors.errorLight
                                        : AppColors.accentLight,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                c.status == 'accepted'
                                    ? (isAr ? 'مؤكد 3/3' : 'Confirmé 3/3')
                                    : c.status == 'completed'
                                        ? (isAr ? 'مكتمل ✅' : 'Échange terminé ✅')
                                        : c.status == 'rejected'
                                            ? (isAr ? 'مرفوض' : 'Refusé')
                                            : (isAr ? 'قيد التأكيد' : 'En attente'),
                                style: AppTypography.sans(
                                  size: 11.5,
                                  weight: FontWeight.w700,
                                  color: c.status == 'accepted' ||
                                          c.status == 'completed'
                                      ? AppColors.success
                                      : c.status == 'rejected'
                                          ? AppColors.error
                                          : AppColors.accent,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _participantRow(
                          node: c.stepA,
                          givesTo: c.stepC.userName,
                          accepted: c.acceptedByA,
                          isMe: c.stepA.userId == uid,
                          isAr: isAr,
                        ),
                        const Divider(height: 16),
                        _participantRow(
                          node: c.stepC,
                          givesTo: c.stepB.userName,
                          accepted: c.acceptedByC,
                          isMe: c.stepC.userId == uid,
                          isAr: isAr,
                        ),
                        const Divider(height: 16),
                        _participantRow(
                          node: c.stepB,
                          givesTo: c.stepA.userName,
                          accepted: c.acceptedByB,
                          isMe: c.stepB.userId == uid,
                          isAr: isAr,
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceOf(context),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.shield_outlined,
                                  size: 18, color: AppColors.success),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${isAr ? "نقطة الالتقاء الوسطى الآمنة:" : "Point de RDV équidistant sûr :"} ${c.meetingHubName} (${c.meetingHubCity})',
                                  style: AppTypography.sans(
                                    size: 12,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (c.status == 'proposed' && !c.myAccepted) ...[
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: PrimaryButton(
                                  label: isAr ? 'رفض' : 'Refuser',
                                  isOutlined: true,
                                  onPressed: () =>
                                      _cyclesCtrl.rejectCycle(c.id),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: PrimaryButton(
                                  label: isAr ? 'أوافق على الدور' : 'Accepter ma part',
                                  isLoading: _cyclesCtrl.isSubmitting.value,
                                  onPressed: () =>
                                      _cyclesCtrl.acceptCycle(c.id),
                                ),
                              ),
                            ],
                          ),
                        ] else if (c.status == 'accepted') ...[
                          const SizedBox(height: 14),
                          PrimaryButton(
                            label: isAr
                                ? 'مسح رموز QR الثلاثية (${c.qrScansCount}/3)'
                                : 'Scanner les QR à 3 (${c.qrScansCount}/3)',
                            backgroundColor: AppColors.success,
                            icon: Icons.qr_code_2_rounded,
                            isLoading: _cyclesCtrl.isSubmitting.value,
                            onPressed: () => _openCycleQrSheet(c),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isAr
                                ? 'تكتمل المقايضة الثلاثية تلقائياً بعد مسح رموز الأطراف الثلاثة على أرض الواقع.'
                                : 'L\'échange à 3 se valide automatiquement une fois les 3 QR scannés sur place.',
                            textAlign: TextAlign.center,
                            style: AppTypography.sans(
                              size: 11.5,
                              color: AppColors.subTextOf(context),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isAr
                        ? 'محادثة جماعية بين الأطراف الثلاثة'
                        : 'Discussion de groupe à 3 en direct',
                    style: AppTypography.serif(size: 16),
                  ),
                  const SizedBox(height: 10),
                  if (c.messages.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceOf(context),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        isAr
                            ? 'ابدأ المحادثة مع المشاركين الآخرين لتحديد وقت اللقاء!'
                            : 'Écrivez un message aux 2 autres participants pour convenir de l\'heure du rendez-vous !',
                        textAlign: TextAlign.center,
                        style: AppTypography.sans(
                          size: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    )
                  else
                    ...c.messages.map((m) {
                      final isMe = m['senderId']?.toString() == uid;
                      return Align(
                        alignment: isMe
                            ? AlignmentDirectional.centerEnd
                            : AlignmentDirectional.centerStart,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 13, vertical: 9),
                          constraints: const BoxConstraints(maxWidth: 290),
                          decoration: BoxDecoration(
                            color: isMe
                                ? AppColors.accent
                                : AppColors.surfaceOf(context),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (!isMe)
                                Text(
                                  (m['senderName'] ?? 'Membre').toString(),
                                  style: AppTypography.sans(
                                    size: 10.5,
                                    weight: FontWeight.w700,
                                    color: AppColors.accent,
                                  ),
                                ),
                              Text(
                                (m['content'] ?? '').toString(),
                                style: AppTypography.sans(
                                  size: 13,
                                  color: isMe
                                      ? Colors.white
                                      : AppColors.inkOf(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),

            // 3-Way Group Message Input Bar
            SafeArea(
              top: false,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceOf(context),
                  border: const Border(top: BorderSide(color: AppColors.line)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _msgCtrl,
                        onSubmitted: (_) => _send(c.id),
                        decoration: InputDecoration(
                          hintText: isAr
                              ? 'رسالة إلى المجموعة الثلاثية...'
                              : 'Message aux 3 participants...',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.send_rounded, size: 18),
                      onPressed: () => _send(c.id),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  Future<void> _send(String cycleId) async {
    final txt = _msgCtrl.text.trim();
    if (txt.isEmpty) return;
    _msgCtrl.clear();
    await _cyclesCtrl.sendCycleMessage(cycleId, txt);
  }

  Future<void> _celebrateCycleCompletion() {
    return SwapCelebrationDialog.show(
      context,
      title: 'celebration_title_3way'.tr,
      subtitle: 'celebration_sub_3way'.tr,
      ecoBadge: 'celebration_eco_badge'.trParams({'count': '10.5'}),
    );
  }

  Future<void> _openCycleQrSheet(CycleModel c) async {
    final isAr = ArabicContentHelper.isArabic;
    final qrData = await _cyclesCtrl.fetchMyCycleQr(c.id);
    final mpData = await _cyclesCtrl.fetchCycleMeetingPoint(c.id);
    if (!mounted) return;
    final payload = qrData?['qrPayload']?.toString() ?? '';
    final slot = qrData?['slot']?.toString() ?? '?';
    final participants = mpData?['participants'] is List
        ? List<Map<String, dynamic>>.from(
            (mpData!['participants'] as List).whereType<Map>(),
          )
        : <Map<String, dynamic>>[];
    final scanCtrl = TextEditingController();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                isAr
                    ? 'رمز QR ونقطة اللقاء الثلاثية'
                    : 'QR Code & Rendez-vous à 3',
                style: AppTypography.serif(size: 20),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceOf(context),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.place_rounded,
                            size: 16, color: AppColors.accent),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            c.meetingHubName,
                            style: AppTypography.sans(
                                size: 13, weight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    if (participants.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: participants
                            .map((p) => Text(
                                  '${p['name']} (${p['city']}) · ${p['distanceKm']} km',
                                  style: AppTypography.sans(
                                    size: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ))
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (payload.isNotEmpty) ...[
                Center(
                  child: Column(
                    children: [
                      Text(
                        isAr
                            ? 'رمزك الشخصي (الطرف $slot)'
                            : 'Votre QR personnel (Participant $slot)',
                        style: AppTypography.sans(
                          size: 12.5,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE8DED6)),
                        ),
                        child: QrImageView(
                          data: payload,
                          version: QrVersions.auto,
                          size: 165,
                          backgroundColor: Colors.white,
                          eyeStyle: const QrEyeStyle(
                            eyeShape: QrEyeShape.square,
                            color: Color(0xFF1F1C1A),
                          ),
                          dataModuleStyle: const QrDataModuleStyle(
                            dataModuleShape: QrDataModuleShape.square,
                            color: Color(0xFF1F1C1A),
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: payload));
                          Get.snackbar(
                            isAr ? 'تم النسخ' : 'Copié',
                            isAr
                                ? 'تم نسخ رمز QR للمشاركة مع شريكك'
                                : 'Code QR copié dans le presse-papiers.',
                          );
                        },
                        icon: const Icon(Icons.copy_rounded, size: 15),
                        label: Text(
                          isAr ? 'نسخ الرمز' : 'Copier mon code QR',
                          style: AppTypography.sans(
                            size: 12,
                            color: AppColors.accent,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final scanned = await Get.to<String>(
                      () => const ScanQrScreen(rawReturnOnly: true),
                    );
                    if (scanned != null && scanned.trim().isNotEmpty) {
                      final updated =
                          await _cyclesCtrl.scanCycleQr(c.id, scanned);
                      if (updated != null && ctx.mounted) {
                        Navigator.of(ctx).pop();
                        if (updated.status == 'completed' && mounted) {
                          await _celebrateCycleCompletion();
                          return;
                        }
                        Get.snackbar(
                          isAr ? 'تم التحقق ✓' : 'QR vérifié ✓',
                          '${updated.qrScansCount}/3 QR validés',
                          backgroundColor: AppColors.success,
                          colorText: Colors.white,
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                  label: Text(
                    isAr
                        ? 'مسح رمز الشريك بالكاميرا'
                        : 'Scanner avec la caméra',
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                isAr
                    ? 'أو إدخال رمز شريك في الدورة يدوياً'
                    : 'Ou valider le code QR d\'un partenaire manuellement',
                style: AppTypography.sans(size: 12.5, weight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: scanCtrl,
                      decoration: InputDecoration(
                        hintText: 'TROCLY3:...',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () async {
                      if (scanCtrl.text.trim().isEmpty) return;
                      final updated =
                          await _cyclesCtrl.scanCycleQr(c.id, scanCtrl.text);
                      if (updated != null && ctx.mounted) {
                        Navigator.of(ctx).pop();
                        if (updated.status == 'completed' && mounted) {
                          await _celebrateCycleCompletion();
                          return;
                        }
                        Get.snackbar(
                          isAr ? 'تم التحقق ✓' : 'QR vérifié ✓',
                          '${updated.qrScansCount}/3 QR validés',
                          backgroundColor: AppColors.success,
                          colorText: Colors.white,
                        );
                      }
                    },
                    child: Text(isAr ? 'تأكيد' : 'Valider'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    Future<void>.delayed(
      const Duration(milliseconds: 350),
      scanCtrl.dispose,
    );
  }

  Widget _participantRow({
    required CycleStepNode node,
    required String givesTo,
    required bool accepted,
    required bool isMe,
    required bool isAr,
  }) {
    final photo = node.photos.isNotEmpty ? node.photos.first : null;
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 46,
            height: 46,
            color: AppColors.imagePlaceholder,
            child: photo != null
                ? TroclyImage(url: photo, fit: BoxFit.cover)
                : const Icon(
                    Icons.inventory_2_outlined,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${node.userName}${isMe ? (isAr ? " (أنت)" : " (Vous)") : ""} · ${node.localizedTitle}',
                style: AppTypography.sans(size: 13, weight: FontWeight.w700),
              ),
              Text(
                isAr
                    ? 'يسلّم السلعة إلى $givesTo'
                    : 'Donne cet objet à $givesTo',
                style: AppTypography.sans(
                  size: 11.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Icon(
          accepted ? Icons.check_circle_rounded : Icons.schedule_rounded,
          color: accepted ? AppColors.success : AppColors.textHint,
          size: 20,
        ),
      ],
    );
  }
}

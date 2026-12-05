import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../controllers/auth_controller.dart';
import '../../../../controllers/favorites_controller.dart';
import '../../../../controllers/listings_controller.dart';
import '../../../../controllers/meeting_controller.dart';
import '../../../../controllers/reviews_controller.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/i18n/app_translations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/state_page.dart';
import '../../../../core/widgets/trocly_bottom_nav.dart';
import '../../../../core/widgets/trocly_brand_header.dart';
import '../../../../core/widgets/profile_verification_status.dart';
import '../../../../core/widgets/trust_score_explanation_button.dart';
import '../../../../core/widgets/trocly_image.dart';

/// Écran Profil moderne : avatar centré avec pastille corail, carte stats blanche,
/// onglets pilules corail et cartes blanches arrondies pour Mes annonces / Historique / Avis.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthController _auth = Get.find<AuthController>();
  final ListingsController _listings = Get.find<ListingsController>();
  final ReviewsController _reviews = Get.find<ReviewsController>();
  final MeetingController _meetings = Get.find<MeetingController>();

  int _selectedTab = 0;
  double _co2SavedKg = 0;
  double _wasteAvoidedKg = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshProfileData();
    });
  }

  Future<void> _refreshProfileData() async {
    if (_auth.authToken.value.isEmpty) return;
    await Future.wait([
      _listings.fetchMyListings(),
      _meetings.fetchMyMeetings(),
      if (_auth.userId.value.isNotEmpty)
        _reviews.fetchUserStats(_auth.userId.value),
      _fetchEcoImpact(),
    ]);
  }

  Future<void> _openThemeModeSheet(ThemeController themeCtrl) async {
    final options = <({ThemeMode mode, String label, IconData icon})>[
      (
        mode: ThemeMode.system,
        label: 'theme_system',
        icon: Icons.brightness_auto_rounded,
      ),
      (
        mode: ThemeMode.light,
        label: 'theme_light',
        icon: Icons.light_mode_rounded,
      ),
      (
        mode: ThemeMode.dark,
        label: 'theme_dark',
        icon: Icons.dark_mode_rounded,
      ),
    ];

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.bgOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Obx(() {
          final selectedMode = themeCtrl.mode.value;
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'theme_preference'.tr,
                  style: AppTypography.serif(size: 20),
                ),
                const SizedBox(height: 8),
                for (final option in options)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                    leading: Icon(
                      option.icon,
                      color: selectedMode == option.mode
                          ? AppColors.accentTextOf(sheetContext)
                          : AppColors.subTextOf(sheetContext),
                    ),
                    title: Text(option.label.tr),
                    selected: selectedMode == option.mode,
                    selectedTileColor:
                        AppColors.accent.withValues(alpha: 0.1),
                    trailing: selectedMode == option.mode
                        ? Icon(Icons.check_rounded,
                            color: AppColors.accentTextOf(sheetContext))
                        : null,
                    onTap: () => _selectThemeMode(
                      sheetContext,
                      themeCtrl,
                      option.mode,
                    ),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Future<void> _selectThemeMode(
    BuildContext sheetContext,
    ThemeController themeCtrl,
    ThemeMode mode,
  ) async {
    Navigator.of(sheetContext).pop();
    try {
      await themeCtrl.setMode(mode);
    } on Exception catch (error, stackTrace) {
      debugPrint('[ThemePreference] Failed to save preference: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) {
        Get.snackbar(
          'theme_save_error_title'.tr,
          'theme_save_error'.tr,
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    }
  }

  Future<void> _fetchEcoImpact() async {
    final uid = _auth.userId.value;
    if (uid.isEmpty) return;
    try {
      final resp = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/users/$uid/public-profile'),
      );
      if (resp.statusCode == 200 && mounted) {
        final d = jsonDecode(resp.body);
        if (d is Map) {
          final eco = d['eco'] is Map ? d['eco'] as Map : {};
          setState(() {
            _co2SavedKg = (eco['co2SavedKg'] as num?)?.toDouble() ?? 0;
            _wasteAvoidedKg = (eco['wasteAvoidedKg'] as num?)?.toDouble() ?? 0;
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _openEditProfileSheet() async {
    final isAr = ArabicContentHelper.isArabic;
    final nameCtrl = TextEditingController(text: _auth.userName.value);
    final rawPhone = _auth.phone.value;
    final phoneCtrl = TextEditingController(
      text: rawPhone.startsWith('google:') ? '' : rawPhone,
    );
    String chosenCity = _auth.selectedCity.value.isNotEmpty
        ? _auth.selectedCity.value
        : 'Meknès';
    String uploadedPhoto = _auth.userPhoto.value;
    bool uploading = false;
    bool saving = false;

    final cityList = AuthController.cityIdMap.keys.toList();
    if (!cityList.contains(chosenCity)) chosenCity = cityList.first;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final avatarFull = uploadedPhoto.isNotEmpty
              ? (uploadedPhoto.startsWith('http')
                  ? uploadedPhoto
                  : '${ApiConstants.baseUrl}$uploadedPhoto')
              : '';
          return Padding(
            padding: EdgeInsets.fromLTRB(
              22,
              16,
              22,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.borderStrong,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isAr ? 'تعديل الملف الشخصي' : 'Modifier mon profil',
                    style: AppTypography.serif(size: 21),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 40,
                          backgroundColor: AppColors.accentLight,
                          backgroundImage: avatarFull.isNotEmpty
                              ? NetworkImage(avatarFull)
                              : null,
                          child: avatarFull.isEmpty
                              ? Icon(
                                  Icons.person_rounded,
                                  size: 36,
                                  color: AppColors.accentTextOf(ctx),
                                )
                              : null,
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: InkWell(
                            onTap: uploading
                                ? null
                                : () async {
                                    final picked = await ImagePicker().pickImage(
                                      source: ImageSource.gallery,
                                      maxWidth: 600,
                                      imageQuality: 85,
                                    );
                                    if (picked == null) return;
                                    setModalState(() => uploading = true);
                                    final url =
                                        await _listings.uploadImage(picked);
                                    if (ctx.mounted) {
                                      setModalState(() {
                                        uploading = false;
                                        if (url != null) uploadedPhoto = url;
                                      });
                                    }
                                  },
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: AppColors.accent,
                                shape: BoxShape.circle,
                              ),
                              child: uploading
                                  ?                                     const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.onAccent,
                                      ),
                                    )
                                  : const Icon(
                                    Icons.camera_alt_rounded,
                                    size: 14,
                                    color: AppColors.onAccent,
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('fullname_label'.tr,
                      style: AppTypography.sans(
                          size: 12, color: AppColors.subTextOf(context))),
                  const SizedBox(height: 6),
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(hintText: 'fullname_hint'.tr),
                  ),
                  const SizedBox(height: 12),
                  Text('city_label'.tr,
                      style: AppTypography.sans(
                          size: 12, color: AppColors.subTextOf(context))),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceOf(context),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.lineOf(context)),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: chosenCity,
                        isExpanded: true,
                        items: cityList
                            .map((c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(ArabicContentHelper.translateCity(c)),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setModalState(() => chosenCity = v);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isAr
                        ? 'رقم واتساب (مغربي +212 — اختياري لحسابات Google)'
                        : 'Numéro WhatsApp (+212 — recommandé pour comptes Google)',
                    style: AppTypography.sans(
                        size: 12, color: AppColors.subTextOf(context)),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      hintText: '+212 6XX XX XX XX',
                      prefixIcon: Icon(Icons.phone_outlined, size: 18),
                    ),
                  ),
                  const SizedBox(height: 18),
                  PrimaryButton(
                    label: 'save'.tr,
                    isLoading: saving,
                    onPressed: () async {
                      if (nameCtrl.text.trim().length < 2) return;
                      setModalState(() => saving = true);
                      final ok = await _auth.updateOwnProfile(
                        displayName: nameCtrl.text,
                        city: chosenCity,
                        photoUrl: uploadedPhoto,
                        whatsappNumber: phoneCtrl.text.trim().isNotEmpty
                            ? phoneCtrl.text.trim()
                            : null,
                      );
                      if (ctx.mounted) {
                        setModalState(() => saving = false);
                        if (ok) {
                          Navigator.pop(ctx);
                          _listings.changeCity(chosenCity);
                          Get.snackbar(
                            'success'.tr,
                            isAr
                                ? 'تم تحديث ملفك الشخصي'
                                : 'Profil mis à jour !',
                            backgroundColor: AppColors.success,
                            colorText: Colors.white,
                          );
                        } else if (_auth.errorMessage.value.isNotEmpty) {
                          Get.snackbar(
                            'error'.tr,
                            _auth.errorMessage.value,
                            backgroundColor: AppColors.error,
                            colorText: Colors.white,
                          );
                        }
                      }
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      nameCtrl.dispose();
      phoneCtrl.dispose();
    });
  }

  Future<void> _openCertificatesSheet() async {
    final isAr = ArabicContentHelper.isArabic;
    final completed = _meetings.myMeetings
        .where((m) => m.status == 'validated' || m.status == 'completed')
        .toList();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isAr
                    ? 'سجل المقايضات المكتملة والشهادات ✓'
                    : 'Mes échanges terminés & Certificats ✓',
                style: AppTypography.serif(size: 19),
              ),
              const SizedBox(height: 12),
              if (completed.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    isAr
                        ? 'لم تكتمل أي مقايضة موثّقة برمز QR بعد.'
                        : 'Aucun échange validé par QR code pour le moment.',
                    style: AppTypography.sans(
                        size: 13, color: AppColors.subTextOf(context)),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 380),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: completed.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final m = completed[idx];
                      final partner = m.partnerName(_auth.userId.value);
                      final dt = m.scheduledAt.toLocal();
                      final ref =
                          'TRC-${m.id.replaceAll('-', '').substring(0, 8).toUpperCase()}';
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceOf(context),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppColors.success.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.verified_rounded,
                                color: AppColors.success, size: 22),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '$ref · $partner',
                                    style: AppTypography.sans(
                                        size: 13.5, weight: FontWeight.w700),
                                  ),
                                  Text(
                                    '${m.proposedLocation} · ${dt.day}/${dt.month}/${dt.year}',
                                    style: AppTypography.sans(
                                      size: 11.5,
                                      color: AppColors.subTextOf(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: isAr ? 'مشاركة' : 'Partager',
                              icon: Icon(
                                Icons.ios_share_rounded,
                                size: 18,
                                color: AppColors.accentTextOf(context),
                              ),
                              onPressed: () {
                                Share.share(
                                  'TROCLY · CERTIFICAT D\'ÉCHANGE VÉRIFIÉ\n'
                                  'Référence : $ref\n'
                                  'Partenaires : ${_auth.userName.value} ⇄ $partner\n'
                                  'Lieu : ${m.proposedLocation}\n'
                                  'Date : ${dt.day}/${dt.month}/${dt.year}',
                                  subject: 'Certificat Trocly $ref',
                                );
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openBlockedUsersSheet() async {
    final isAr = ArabicContentHelper.isArabic;
    await _listings.fetchBlockedUsers();
    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Obx(() {
            final list = _listings.blockedUsers;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'المستخدمون المحظورون' : 'Utilisateurs bloqués',
                  style: AppTypography.serif(size: 19),
                ),
                const SizedBox(height: 12),
                if (list.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      isAr
                          ? 'لا يوجد أي مستخدم محظور.'
                          : 'Aucun utilisateur bloqué.',
                      style: AppTypography.sans(
                          size: 13, color: AppColors.subTextOf(context)),
                    ),
                  )
                else
                  ...list.map((u) {
                    final uid = (u['id'] ?? '').toString();
                    final name = (u['displayName'] ?? 'Membre').toString();
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        backgroundColor: AppColors.accentLight,
                        child: Icon(Icons.block_rounded,
                            size: 18, color: AppColors.error),
                      ),
                      title: Text(name,
                          style: AppTypography.sans(
                              size: 13.5, weight: FontWeight.w700)),
                      trailing: TextButton(
                        onPressed: () => _listings.unblockUser(uid),
                        child: Text(
                          isAr ? 'إلغاء الحظر' : 'Débloquer',
                          style: TextStyle(
                              color: AppColors.accentTextOf(context)),
                        ),
                      ),
                    );
                  }),
              ],
            );
          }),
        ),
      ),
    );
  }

  void _confirmLogout() {
    final isAr = ArabicContentHelper.isArabic;
    Get.dialog(
      AlertDialog(
        backgroundColor: AppColors.bgOf(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          isAr ? 'تسجيل الخروج؟' : 'Se déconnecter ?',
          style: AppTypography.serif(size: 20),
        ),
        content: Text(
          isAr
              ? 'ستعود إلى وضع الضيف. يمكنك تسجيل الدخول في أي وقت.'
              : 'Vous reviendrez en mode invité. Vous pourrez vous reconnecter à tout moment.',
          style: AppTypography.sans(
              size: 13, color: AppColors.subTextOf(context), height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text('cancel'.tr,
                style: AppTypography.sans(
                    color: AppColors.subTextOf(context), weight: FontWeight.w600)),
          ),
          TextButton(
            onPressed: () {
              Get.back();
              _auth.logout();
            },
            child: Text(
              'logout'.tr,
              style: AppTypography.sans(
                  color: AppColors.error, weight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgOf(context),
      bottomNavigationBar: const TroclyBottomNav(currentIndex: 4),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: TroclyAppBarTitle(pageTitle: 'profile_title'.tr),
        actions: [
          Obx(() {
            if (_auth.authToken.value.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Row(
                children: [
                  TroclyCircleIconBtn(
                    icon: Icons.notifications_none_rounded,
                    tooltip: 'Notifications',
                    onTap: () => Get.toNamed('/notifications'),
                  ),
                  const SizedBox(width: 8),
                  TroclyCircleIconBtn(
                    icon: Icons.logout_rounded,
                    iconColor: AppColors.error,
                    tooltip: 'Se déconnecter',
                    onTap: _confirmLogout,
                  ),
                ],
              ),
            );
          }),
        ],
      ),
      body: Obx(() {
        if (_auth.authToken.value.isEmpty) {
          return StatePage(
            type: StatePageType.emptyResults,
            customTitle: 'login_profile_title'.tr,
            customMessage: 'login_profile_sub'.tr,
            actionLabel: 'sign_in'.tr,
            onAction: () {
              _auth.setPendingRedirect('/profile');
              Get.toNamed('/login');
            },
          );
        }

        final displayName = _auth.userName.value.isNotEmpty
            ? _auth.userName.value
            : 'Membre Trocly';
        final initials = displayName
            .split(' ')
            .where((p) => p.isNotEmpty)
            .take(2)
            .map((p) => p[0].toUpperCase())
            .join();
        final stats = _reviews.userStats.value;
        final trustScore = stats?.trustScore;
        final exchanges = stats?.completedExchanges ?? 0;
        final avgRating = stats?.averageRating ?? 0.0;
        final totalReviews = stats?.totalReviews ?? 0;

        return RefreshIndicator(
          onRefresh: _refreshProfileData,
          color: AppColors.accentTextOf(context),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
            children: [
              // Avatar centré moderne (style Account du modèle)
              Center(
                child: Column(
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 92,
                          height: 92,
                          decoration: BoxDecoration(
                            color: AppColors.imagePlaceholder,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: AppColors.surfaceOf(context), width: 4),
                            boxShadow: AppColors.cardShadow,
                            image: _auth.userPhoto.value.isNotEmpty
                                ? DecorationImage(
                                    image: NetworkImage(
                                      _auth.userPhoto.value.startsWith('http')
                                          ? _auth.userPhoto.value
                                          : '${ApiConstants.baseUrl}${_auth.userPhoto.value}',
                                    ),
                                    fit: BoxFit.cover,
                                  )
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: _auth.userPhoto.value.isEmpty
                              ? Text(
                                  initials.isEmpty ? 'T' : initials,
                                  style: AppTypography.serif(
                                    size: 28,
                                    color: AppColors.inkOf(context),
                                  ),
                                )
                              : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(displayName, style: AppTypography.serif(size: 22)),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: _openEditProfileSheet,
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.accentLight,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.edit_outlined,
                              size: 15,
                              color: AppColors.accentTextOf(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${ArabicContentHelper.translateCity(_auth.selectedCity.value)}${_auth.phone.value.isNotEmpty && !_auth.phone.value.startsWith('google:') ? ' · ${_auth.phone.value}' : (_auth.email.value.isNotEmpty ? ' · ${_auth.email.value}' : '')}',
                      style: AppTypography.sans(
                          size: 12.5, color: AppColors.subTextOf(context)),
                    ),
                    const SizedBox(height: 10),
                    Obx(
                      () => ProfileVerificationStatus(
                        whatsappVerified: _auth.whatsappVerified.value,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Carte Impact Écologique CO2 (Feature 4)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.isDark(context)
                      ? const Color(0xFF1E3026)
                      : const Color(0xFFEAF6EE),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                      color: AppColors.success.withValues(alpha: 0.28)),
                ),
                child: Row(
                  children: [
                    const Text('🌱', style: TextStyle(fontSize: 26)),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ArabicContentHelper.isArabic
                                ? 'أثرك البيئي الشخصي'
                                : 'Votre impact écologique',
                            style: AppTypography.sans(
                              size: 13,
                              weight: FontWeight.w800,
                              color: AppColors.isDark(context)
                                  ? const Color(0xFFA8D8B8)
                                  : AppColors.success,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            ArabicContentHelper.isArabic
                                ? '$_co2SavedKg كغ CO₂ موفرة · $_wasteAvoidedKg كغ نفايات أقل'
                                : '$_co2SavedKg kg CO₂ évités · $_wasteAvoidedKg kg de déchets évités',
                            style: AppTypography.sans(
                              size: 12,
                              color: AppColors.inkOf(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Carte blanche stats de confiance (3 colonnes)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceOf(context),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: AppColors.cardShadow,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        _statCell(
                          trustScore == null ? '—' : '$trustScore%',
                          'trust_label'.tr,
                          highlight: trustScore != null,
                        ),
                        Container(
                            width: 1,
                            height: 34,
                            color: AppColors.lineOf(context)),
                        _statCell('$exchanges', 'exchanges_label'.tr),
                        Container(
                            width: 1,
                            height: 34,
                            color: AppColors.lineOf(context)),
                        _statCell(
                          totalReviews > 0
                              ? avgRating.toStringAsFixed(1).replaceAll('.', ',')
                              : '—',
                          '$totalReviews ${'reviews_label'.tr}',
                        ),
                      ],
                    ),
                    const TrustScoreExplanationButton(),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Barre d'onglets pilules blanches + capsule corail active
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: AppColors.surfaceOf(context),
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: AppColors.pillShadow,
                ),
                child: Row(
                  children: [
                    _pillTab(0, '${'tab_listings'.tr} (${_listings.myListings.length})'),
                    _pillTab(1, '${'tab_meetings'.tr} (${_meetings.myMeetings.length})'),
                    _pillTab(2, '${'tab_reviews'.tr} ($totalReviews)'),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Contenu de l'onglet sélectionné
              if (_selectedTab == 0) _buildMyListings(),
              if (_selectedTab == 1) _buildHistoryList(),
              if (_selectedTab == 2)
                _buildReviewsList(stats?.reviews ?? const []),

              const SizedBox(height: 18),

              // Raccourcis en cartes blanches (style menu Account)
              if (Get.isRegistered<FavoritesController>())
                Obx(() {
                  final favCount =
                      Get.find<FavoritesController>().favoriteIds.length;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _menuCardTile(
                      icon: Icons.favorite_border_rounded,
                      title: '${'favorites'.tr} ($favCount)',
                      onTap: () => Get.toNamed('/favorites'),
                    ),
                  );
                }),
              _menuCardTile(
                icon: Icons.auto_awesome_outlined,
                title: ArabicContentHelper.isArabic
                    ? 'قائمة رغباتي والتوصيات المخصصة'
                    : 'Ma Wishlist & Recommandations IA',
                onTap: () => Get.toNamed('/wishlist'),
              ),
              const SizedBox(height: 10),
              _menuCardTile(
                icon: Icons.add_box_outlined,
                title: 'publish_item'.tr,
                onTap: () => Get.toNamed('/publish'),
              ),
              const SizedBox(height: 10),
              _menuCardTile(
                icon: Icons.inventory_2_outlined,
                title: 'manage_listings'.tr,
                onTap: () => Get.toNamed('/my-listings'),
              ),
              const SizedBox(height: 10),
              if (Get.isRegistered<LocaleController>())
                Obx(() {
                  final localeCtrl = Get.find<LocaleController>();
                  final isAr = localeCtrl.isArabic.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _menuCardTile(
                      icon: Icons.translate_rounded,
                      title: isAr
                          ? 'اللغة : Français (LTR)'
                          : 'Langue : العربية (RTL)',
                      onTap: localeCtrl.toggleLanguage,
                    ),
                  );
                }),
              if (Get.isRegistered<ThemeController>())
                Obx(() {
                  final themeCtrl = Get.find<ThemeController>();
                  final mode = themeCtrl.mode.value;
                  final label = switch (mode) {
                    ThemeMode.system => 'theme_system',
                    ThemeMode.light => 'theme_light',
                    ThemeMode.dark => 'theme_dark',
                  };
                  final separator =
                      ArabicContentHelper.isArabic ? ': ' : ' : ';
                  final title =
                      '${'theme_preference'.tr}$separator${label.tr}';
                  final icon = switch (mode) {
                    ThemeMode.system => Icons.brightness_auto_rounded,
                    ThemeMode.light => Icons.light_mode_rounded,
                    ThemeMode.dark => Icons.dark_mode_rounded,
                  };
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _menuCardTile(
                      icon: icon,
                      title: title,
                      onTap: () => _openThemeModeSheet(themeCtrl),
                    ),
                  );
                }),
              _menuCardTile(
                icon: Icons.workspace_premium_rounded,
                title: ArabicContentHelper.isArabic
                    ? 'مقايضاتي المكتملة والشهادات'
                    : 'Mes échanges terminés & Certificats',
                iconColor: AppColors.success,
                onTap: _openCertificatesSheet,
              ),
              const SizedBox(height: 10),
              _menuCardTile(
                icon: Icons.block_rounded,
                title: ArabicContentHelper.isArabic
                    ? 'المستخدمون المحظورون'
                    : 'Utilisateurs bloqués',
                onTap: _openBlockedUsersSheet,
              ),
              const SizedBox(height: 10),
              _menuCardTile(
                icon: Icons.admin_panel_settings_outlined,
                title: 'admin_panel'.tr,
                onTap: () => Get.toNamed('/admin'),
              ),
              const SizedBox(height: 10),
              _menuCardTile(
                icon: Icons.logout_rounded,
                title: 'logout'.tr,
                iconColor: AppColors.error,
                titleColor: AppColors.error,
                onTap: _confirmLogout,
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _pillTab(int index, String label) {
    final active = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: active ? AppColors.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.sans(
              size: 12.5,
              weight: active ? FontWeight.w700 : FontWeight.w500,
              color: active
                  ? AppColors.onAccent
                  : AppColors.subTextOf(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _statCell(String number, String label, {bool highlight = false}) {
    return Expanded(
      child: Column(
        children: [
          Text(
            number,
            style: AppTypography.serif(
              size: 20,
              color: highlight
                  ? AppColors.accentTextOf(context)
                  : AppColors.inkOf(context),
            ),
          ),
          const SizedBox(height: 2),
          Text(label,
              style:
                  AppTypography.sans(size: 11.5, color: AppColors.subTextOf(context))),
        ],
      ),
    );
  }

  Widget _menuCardTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? iconColor,
    Color? titleColor,
  }) {
    final effectiveIconColor = iconColor ?? AppColors.accentTextOf(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surfaceOf(context),
          borderRadius: BorderRadius.circular(18),
          boxShadow: AppColors.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: effectiveIconColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18, color: effectiveIconColor),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Text(
                title,
                style: AppTypography.sans(
                  size: 14,
                  weight: FontWeight.w600,
                  color: titleColor ?? AppColors.inkOf(context),
                ),
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                color: titleColor ?? AppColors.subTextOf(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildMyListings() {
    if (_listings.isMyListingsLoading.value) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Center(
          child: CircularProgressIndicator(
              color: AppColors.accentTextOf(context), strokeWidth: 2.5),
        ),
      );
    }
    final items = _listings.myListings;
    if (items.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: AppColors.surfaceOf(context),
          borderRadius: BorderRadius.circular(20),
          boxShadow: AppColors.cardShadow,
        ),
        child: Column(
          children: [
            Text('no_listings_title'.tr, style: AppTypography.serif(size: 17)),
            const SizedBox(height: 6),
            Text(
              'no_listings_sub'.tr,
              textAlign: TextAlign.center,
              style:
                  AppTypography.sans(size: 12.5, color: AppColors.subTextOf(context)),
            ),
            const SizedBox(height: 16),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 210),
              child: PrimaryButton(
                label: 'publish_item'.tr,
                height: 44,
                onPressed: () => Get.toNamed('/publish'),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: items.map((item) {
        return GestureDetector(
          onTap: () => Get.toNamed('/listing/${item.id}', arguments: item),
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceOf(context),
              borderRadius: BorderRadius.circular(18),
              boxShadow: AppColors.cardShadow,
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 60,
                    height: 60,
                    color: AppColors.imagePlaceholder,
                    child: item.photos.isNotEmpty
                        ? TroclyImage(
                            url: item.photos.first,
                            fit: BoxFit.cover,
                          )
                        : Icon(Icons.photo_outlined,
                            color: AppColors.subTextOf(context)),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.localizedTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.sans(
                              size: 14.5, weight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text('${item.localizedCondition} · ${item.localizedCity}',
                          style: AppTypography.sans(
                              size: 12, color: AppColors.subTextOf(context))),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: item.status == 'active'
                        ? AppColors.successLight
                        : AppColors.bubble,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    ArabicContentHelper.translateStatus(item.status),
                    style: AppTypography.sans(
                      size: 11,
                      weight: FontWeight.w700,
                      color: item.status == 'active'
                          ? AppColors.success
                          : AppColors.subTextOf(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildHistoryList() {
    final list = _meetings.myMeetings;
    if (list.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: AppColors.surfaceOf(context),
          borderRadius: BorderRadius.circular(20),
          boxShadow: AppColors.cardShadow,
        ),
        child: Center(
          child: Text(
            ArabicContentHelper.isArabic
                ? 'لا توجد مواعيد مسجلة حالياً.'
                : 'Aucun rendez-vous enregistré pour le moment.',
            style: AppTypography.sans(size: 13, color: AppColors.subTextOf(context)),
          ),
        ),
      );
    }
    return Column(
      children: list.map((m) {
        final isCancelled = m.status == 'cancelled';
        final isExpired = m.status == 'expired';
        final isAccepted = m.status == 'accepted';
        final isValidated = m.status == 'validated' || m.status == 'completed';

        final Color badgeBg = (isAccepted || isValidated)
            ? AppColors.successLight
            : isCancelled
                ? AppColors.errorLight
                : isExpired
                    ? AppColors.bubble
                    : AppColors.accentLight;
        final Color badgeFg = (isAccepted || isValidated)
            ? AppColors.success
            : isCancelled
                ? AppColors.error
                : isExpired
                    ? AppColors.subTextOf(context)
                    : AppColors.accentTextOf(context);

        return GestureDetector(
          onTap: () async {
            await Get.toNamed('/my-qr/${m.id}');
            _meetings.fetchMyMeetings();
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceOf(context),
              borderRadius: BorderRadius.circular(18),
              boxShadow: AppColors.cardShadow,
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isCancelled
                        ? Icons.event_busy_rounded
                        : isValidated
                            ? Icons.verified_rounded
                            : Icons.qr_code_2_rounded,
                    size: 20,
                    color: badgeFg,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.proposedLocation,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.sans(
                          size: 14,
                          weight: FontWeight.w700,
                          color: isCancelled ? AppColors.subTextOf(context) : AppColors.inkOf(context),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${m.scheduledAt.day.toString().padLeft(2, '0')}/${m.scheduledAt.month.toString().padLeft(2, '0')}/${m.scheduledAt.year}',
                        style: AppTypography.sans(
                            size: 12, color: AppColors.subTextOf(context)),
                      ),
                      if (isCancelled &&
                          m.cancelReason != null &&
                          m.cancelReason!.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          m.cancelReason!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.sans(
                            size: 11.5,
                            weight: FontWeight.w600,
                            color: AppColors.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    m.statusLabel,
                    style: AppTypography.sans(
                      size: 11,
                      weight: FontWeight.w700,
                      color: badgeFg,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildReviewsList(List<ReviewModel> reviews) {
    if (reviews.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: AppColors.surfaceOf(context),
          borderRadius: BorderRadius.circular(20),
          boxShadow: AppColors.cardShadow,
        ),
        child: Center(
          child: Text(
            ArabicContentHelper.isArabic
                ? 'لا توجد تقييمات مستلمة حتى الآن.'
                : 'Aucun avis reçu pour le moment.',
            style: AppTypography.sans(size: 13, color: AppColors.subTextOf(context)),
          ),
        ),
      );
    }
    return Column(
      children: reviews.map((r) {
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: AppColors.surfaceOf(context),
            borderRadius: BorderRadius.circular(18),
            boxShadow: AppColors.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(r.reviewerName,
                      style: AppTypography.sans(
                          size: 14, weight: FontWeight.w700)),
                  Row(
                    children: List.generate(
                      5,
                      (i) => Icon(
                        i < r.rating
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 16,
                        color: i < r.rating
                            ? const Color(0xFFF5B400)
                            : AppColors.borderStrong,
                      ),
                    ),
                  ),
                ],
              ),
              if (r.comment.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(r.comment,
                    style: AppTypography.sans(
                        size: 13,
                        color: AppColors.subTextOf(context),
                        height: 1.45)),
              ],
            ],
          ),
        );
      }).toList(),
    );
  }
}

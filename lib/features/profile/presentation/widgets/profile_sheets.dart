import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../controllers/auth_controller.dart';
import '../../../../controllers/listings_controller.dart';
import '../../../../controllers/meeting_controller.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/i18n/app_translations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/primary_button.dart';

/// Feuilles modales extraites de ProfileScreen : thème, édition profil,
/// certificats QR et utilisateurs bloqués.
class ProfileSheets {
  ProfileSheets._();

  static Future<void> openThemeModeSheet(
    BuildContext context,
    ThemeController themeCtrl,
  ) async {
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

  static Future<void> _selectThemeMode(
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
      Get.snackbar(
        'theme_save_error_title'.tr,
        'theme_save_error'.tr,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  static Future<void> openEditProfileSheet({
    required BuildContext context,
    required AuthController auth,
    required ListingsController listings,
  }) async {
    final isAr = ArabicContentHelper.isArabic;
    final nameCtrl = TextEditingController(text: auth.userName.value);
    final rawPhone = auth.phone.value;
    final phoneCtrl = TextEditingController(
      text: rawPhone.startsWith('google:') ? '' : rawPhone,
    );
    String chosenCity =
        auth.selectedCity.value.isNotEmpty ? auth.selectedCity.value : 'Meknès';
    String uploadedPhoto = auth.userPhoto.value;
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
                                        await listings.uploadImage(picked);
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
                                  ? const SizedBox(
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
                          size: 12, color: AppColors.subTextOf(ctx))),
                  const SizedBox(height: 6),
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(hintText: 'fullname_hint'.tr),
                  ),
                  const SizedBox(height: 12),
                  Text('city_label'.tr,
                      style: AppTypography.sans(
                          size: 12, color: AppColors.subTextOf(ctx))),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceOf(ctx),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.lineOf(ctx)),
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
                        size: 12, color: AppColors.subTextOf(ctx)),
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
                      final ok = await auth.updateOwnProfile(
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
                          listings.changeCity(chosenCity);
                          Get.snackbar(
                            'success'.tr,
                            isAr
                                ? 'تم تحديث ملفك الشخصي'
                                : 'Profil mis à jour !',
                            backgroundColor: AppColors.success,
                            colorText: Colors.white,
                          );
                        } else if (auth.errorMessage.value.isNotEmpty) {
                          Get.snackbar(
                            'error'.tr,
                            auth.errorMessage.value,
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

  static Future<void> openCertificatesSheet({
    required BuildContext context,
    required AuthController auth,
    required MeetingController meetings,
  }) async {
    final isAr = ArabicContentHelper.isArabic;
    final completed = meetings.myMeetings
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
                        size: 13, color: AppColors.subTextOf(ctx)),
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
                      final partner = m.partnerName(auth.userId.value);
                      final dt = m.scheduledAt.toLocal();
                      final ref =
                          'TRC-${m.id.replaceAll('-', '').substring(0, 8).toUpperCase()}';
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceOf(ctx),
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
                                      color: AppColors.subTextOf(ctx),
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
                                color: AppColors.accentTextOf(ctx),
                              ),
                              onPressed: () {
                                Share.share(
                                  'TROCLY · CERTIFICAT D\'ÉCHANGE VÉRIFIÉ\n'
                                  'Référence : $ref\n'
                                  'Partenaires : ${auth.userName.value} ⇄ $partner\n'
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

  static Future<void> openBlockedUsersSheet({
    required BuildContext context,
    required ListingsController listings,
    required bool Function() isMounted,
  }) async {
    final isAr = ArabicContentHelper.isArabic;
    await listings.fetchBlockedUsers();
    if (!isMounted() || !context.mounted) return;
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
            final list = listings.blockedUsers;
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
                          size: 13, color: AppColors.subTextOf(ctx)),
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
                        onPressed: () => listings.unblockUser(uid),
                        child: Text(
                          isAr ? 'إلغاء الحظر' : 'Débloquer',
                          style: TextStyle(color: AppColors.accentTextOf(ctx)),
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
}

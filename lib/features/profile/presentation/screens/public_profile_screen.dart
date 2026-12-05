import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import '../../../../controllers/auth_controller.dart';
import '../../../../controllers/listings_controller.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/i18n/app_translations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/trocly_brand_header.dart';
import '../../../../core/widgets/trust_badges_row.dart';
import '../../../../core/widgets/trocly_image.dart';

/// Public seller profile: trust score, badges, eco impact (CO₂), reviews and active listings.
class PublicProfileScreen extends StatefulWidget {
  const PublicProfileScreen({Key? key}) : super(key: key);

  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = Get.parameters['id'] ?? '';
    try {
      final resp = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/users/$id/public-profile'),
      );
      if (resp.statusCode == 200) {
        _data = Map<String, dynamic>.from(jsonDecode(resp.body));
      } else {
        _error = ArabicContentHelper.isArabic ? 'العضو غير موجود' : 'Membre introuvable';
      }
    } catch (e) {
      _error = 'Erreur réseau : $e';
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _toggleBlock(bool isAr) async {
    final targetId = Get.parameters['id'] ?? '';
    if (targetId.isEmpty || !Get.isRegistered<ListingsController>()) return;
    final listingsCtrl = Get.find<ListingsController>();
    final alreadyBlocked = listingsCtrl.blockedUserIds.contains(targetId);
    final confirm = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: AppColors.paper,
        title: Text(
          alreadyBlocked
              ? (isAr ? 'إلغاء حظر المستخدم؟' : 'Débloquer cet utilisateur ?')
              : (isAr ? 'حظر هذا المستخدم؟' : 'Bloquer cet utilisateur ?'),
          style: AppTypography.serif(size: 19),
        ),
        content: Text(
          alreadyBlocked
              ? (isAr
                  ? 'ستظهر إعلاناته مجدداً ويمكنه مراسلتك.'
                  : 'Ses annonces redeviendront visibles et il pourra à nouveau vous contacter.')
              : (isAr
                  ? 'لن تظهر إعلاناته ولن يتمكن من إرسال عروض أو رسائل إليك.'
                  : 'Ses annonces seront masquées et il ne pourra plus vous envoyer d\'offres ni de messages.'),
          style: AppTypography.sans(size: 13, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text(isAr ? 'إلغاء' : 'Annuler'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: Text(
              alreadyBlocked
                  ? (isAr ? 'إلغاء الحظر' : 'Débloquer')
                  : (isAr ? 'حظر' : 'Bloquer'),
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    final ok = alreadyBlocked
        ? await listingsCtrl.unblockUser(targetId)
        : await listingsCtrl.blockUser(targetId);
    if (ok) {
      Get.snackbar(
        alreadyBlocked
            ? (isAr ? 'تم إلغاء الحظر' : 'Utilisateur débloqué')
            : (isAr ? 'تم الحظر' : 'Utilisateur bloqué'),
        alreadyBlocked
            ? (isAr ? 'تم رفع الحظر بنجاح.' : 'Le blocage a été levé.')
            : (isAr
                ? 'تم إخفاء إعلاناته ومنع مراسلاته.'
                : 'Ses annonces et messages sont désormais bloqués.'),
        backgroundColor: AppColors.ink,
        colorText: Colors.white,
      );
      if (!alreadyBlocked) Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ArabicContentHelper.isArabic;
    return Scaffold(
      backgroundColor: AppColors.bgOf(context),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => Get.back(),
        ),
        title: TroclyAppBarTitle(pageTitle: isAr ? 'ملف العضو' : 'Profil du membre'),
        actions: [
          if (Get.isRegistered<AuthController>() &&
              Get.find<AuthController>().authToken.value.isNotEmpty &&
              Get.find<AuthController>().userId.value !=
                  (Get.parameters['id'] ?? ''))
            IconButton(
              tooltip: isAr ? 'حظر هذا المستخدم' : 'Bloquer cet utilisateur',
              icon: const Icon(Icons.block_rounded,
                  size: 20, color: AppColors.error),
              onPressed: () => _toggleBlock(isAr),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
          : _error != null
              ? Center(child: Text(_error!))
              : _content(isAr),
    );
  }

  Widget _content(bool isAr) {
    final d = _data!;
    final name = (d['displayName'] ?? 'Membre').toString();
    final initials = name
        .split(' ')
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
    final stats = Map<String, dynamic>.from(d['stats'] ?? {});
    final eco = Map<String, dynamic>.from(d['eco'] ?? {});
    final badges = (d['badges'] as List? ?? []);
    final reviews = (d['reviews'] as List? ?? []);
    final listings = (d['listings'] as List? ?? []);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
      children: [
        Center(
          child: Column(
            children: [
              CircleAvatar(
                radius: 44,
                backgroundColor: AppColors.accentLight,
                child: Text(
                  initials.isEmpty ? 'T' : initials,
                  style: AppTypography.serif(size: 28, color: AppColors.accent),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(name, style: AppTypography.serif(size: 22)),
                  if (d['whatsappVerified'] == true) ...[
                    const SizedBox(width: 6),
                    const Icon(Icons.verified_rounded, size: 18, color: AppColors.success),
                  ],
                ],
              ),
              Text(
                ArabicContentHelper.translateCity((d['city'] ?? '').toString()),
                style: AppTypography.sans(size: 12.5, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TrustBadgesRow(
          whatsappVerified: d['whatsappVerified'] == true,
          googleVerified: d['googleVerified'] == true,
          completedSwaps: stats['exchangesCompleted'] is num
              ? (stats['exchangesCompleted'] as num).toInt()
              : 0,
        ),
        const SizedBox(height: 16),
        if (badges.isNotEmpty)
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: badges.map((b) {
              final m = Map<String, dynamic>.from(b);
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.accentLight,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  (isAr ? m['labelAr'] : m['labelFr']).toString(),
                  style: AppTypography.sans(
                    size: 11.5,
                    weight: FontWeight.w700,
                    color: AppColors.accent,
                  ),
                ),
              );
            }).toList(),
          ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppColors.cardShadow,
          ),
          child: Row(
            children: [
              _stat('${d['trustScore'] ?? 0}%', isAr ? 'الثقة' : 'Confiance', hl: true),
              _divider(),
              _stat('${stats['exchangesCompleted'] ?? 0}', isAr ? 'مقايضات' : 'Échanges'),
              _divider(),
              _stat(
                (stats['totalReviews'] ?? 0) > 0
                    ? '${stats['avgRating']}'.replaceAll('.', ',')
                    : '—',
                '${stats['totalReviews'] ?? 0} ${isAr ? "تقييم" : "avis"}',
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // Eco impact card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF6EE),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              const Text('🌱', style: TextStyle(fontSize: 30)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr ? 'الأثر البيئي' : 'Impact écologique',
                      style: AppTypography.sans(size: 13.5, weight: FontWeight.w800, color: AppColors.success),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isAr
                          ? '${eco['co2SavedKg'] ?? 0} كغ CO₂ تم توفيرها · ${eco['wasteAvoidedKg'] ?? 0} كغ نفايات تم تجنبها · ${eco['itemsReused'] ?? 0} أغراض أُعيد استعمالها'
                          : '${eco['co2SavedKg'] ?? 0} kg CO₂ évités · ${eco['wasteAvoidedKg'] ?? 0} kg de déchets évités · ${eco['itemsReused'] ?? 0} objet(s) réutilisé(s)',
                      style: AppTypography.sans(size: 12, color: AppColors.ink, height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          '${isAr ? "إعلانات نشطة" : "Annonces actives"} (${listings.length})',
          style: AppTypography.serif(size: 17),
        ),
        const SizedBox(height: 10),
        if (listings.isEmpty)
          Text(
            isAr ? 'لا توجد إعلانات نشطة.' : 'Aucune annonce active.',
            style: AppTypography.sans(size: 13, color: AppColors.textSecondary),
          )
        else
          SizedBox(
            height: 150,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: listings.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final l = Map<String, dynamic>.from(listings[i]);
                final photos = (l['photos'] as List? ?? []);
                String? photo = photos.isNotEmpty ? photos.first.toString() : null;
                if (photo != null && !photo.startsWith('http')) {
                  photo = '${ApiConstants.baseUrl}${photo.startsWith('/') ? photo : '/$photo'}';
                }
                final title = (isAr && (l['titleAr'] ?? '').toString().isNotEmpty)
                    ? l['titleAr'].toString()
                    : (l['title'] ?? '').toString();
                return GestureDetector(
                  onTap: () async {
                    final ctrl = Get.find<ListingsController>();
                    final model = await ctrl.fetchListingById(l['id'].toString());
                    if (model != null) {
                      Get.toNamed('/listing/${model.id}', arguments: model);
                    }
                  },
                  child: SizedBox(
                    width: 110,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            width: 110,
                            height: 108,
                            color: AppColors.imagePlaceholder,
                            child: photo != null
                                ? TroclyImage(
                                    url: photo,
                                    fit: BoxFit.cover,
                                  )
                                : const Icon(Icons.inventory_2_outlined, color: AppColors.textSecondary),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.sans(size: 12, weight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        const SizedBox(height: 20),
        Text(
          '${isAr ? "التقييمات" : "Avis reçus"} (${reviews.length})',
          style: AppTypography.serif(size: 17),
        ),
        const SizedBox(height: 10),
        if (reviews.isEmpty)
          Text(
            isAr ? 'لا توجد تقييمات بعد.' : 'Aucun avis pour le moment.',
            style: AppTypography.sans(size: 13, color: AppColors.textSecondary),
          )
        else
          ...reviews.map((r) {
            final m = Map<String, dynamic>.from(r);
            final rating = (m['rating'] ?? 5) as int;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        (m['reviewerName'] ?? 'Membre').toString(),
                        style: AppTypography.sans(size: 13, weight: FontWeight.w700),
                      ),
                      const Spacer(),
                      Text(
                        '★' * rating + '☆' * (5 - rating),
                        style: const TextStyle(color: Color(0xFFF5A623), fontSize: 13),
                      ),
                    ],
                  ),
                  if ((m['comment'] ?? '').toString().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      m['comment'].toString(),
                      style: AppTypography.sans(size: 12.5, color: AppColors.textSecondary, height: 1.4),
                    ),
                  ],
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _divider() => Container(width: 1, height: 34, color: AppColors.line);

  Widget _stat(String value, String label, {bool hl = false}) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: AppTypography.serif(size: 22, color: hl ? AppColors.accent : AppColors.ink),
          ),
          const SizedBox(height: 2),
          Text(label, style: AppTypography.sans(size: 11.5, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

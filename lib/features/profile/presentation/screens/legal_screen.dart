import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/i18n/app_translations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/trocly_brand_header.dart';

/// Page bilingue FR/AR : Politique de confidentialité & Conditions d'utilisation.
class LegalScreen extends StatelessWidget {
  const LegalScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isAr = ArabicContentHelper.isArabic;
    final sections = isAr
        ? const [
            (
              title: '1. مبدأ المقايضة بدون أسعار ثابتة',
              body:
                  'تروكلي منصة للمقايضة المباشرة والآمنة في المغرب. يُمنع عرض أو فرض أسعار بيع ثابتة؛ يظل خيار «إمكانية فرق مالي» (Soulte) اتفاقاً اختيارياً بالكامل بين الأعضاء.',
            ),
            (
              title: '2. الخصوصية والبيانات الشخصية',
              body:
                  'نستخدم بريدك الإلكتروني أو رقم واتساب فقط لتأمين حسابك، وإشعارات التبادل، والتحقق عبر Google أو رمز OTP. لا نبيع بياناتك لأي طرف ثالث.',
            ),
            (
              title: '3. الكاميرا والموقع الجغرافي',
              body:
                  'تُستعمل الكاميرا لتصوير أغراضك ومسح رموز QR عند اللقاءات. يُستعمل الموقع التقريبي فقط لاقتراح نقاط لقاء عمومية وآمنة دون كشف عنوانك الشخصي.',
            ),
            (
              title: '4. الأمان والإبلاغ',
              body:
                  'يمكنك حظر أي مستخدم أو الإبلاغ عن أي إعلان مخالف في أي وقت. يقوم فريق الإشراف بمراجعة البلاغات وحماية المجتمع.',
            ),
          ]
        : const [
            (
              title: '1. Principe du troc sans prix fixe',
              body:
                  'Trocly est une plateforme dédiée à l\'échange d\'objets au Maroc. Aucun prix de vente fixe n\'est affiché ; la mention « Soulte possible » reste un ajustement libre et optionnel entre membres.',
            ),
            (
              title: '2. Confidentialité & Données personnelles',
              body:
                  'Votre e-mail, identifiant Google ou numéro WhatsApp sont utilisés uniquement pour sécuriser votre compte et vos notifications d\'échange. Aucune donnée n\'est revendue à des tiers.',
            ),
            (
              title: '3. Caméra & Géolocalisation',
              body:
                  'L\'accès caméra sert à photographier vos annonces et scanner les QR codes de rencontre. La localisation sert uniquement à suggérer des lieux publics sûrs sans exposer votre adresse exacte.',
            ),
            (
              title: '4. Modération, blocage & signalement',
              body:
                  'Vous pouvez bloquer un membre ou signaler une annonce suspecte à tout moment. Chaque rencontre validée par double scan QR génère un certificat d\'échange traçable.',
            ),
          ];

    return Scaffold(
      backgroundColor: AppColors.bgOf(context),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => Get.back(),
        ),
        title: TroclyAppBarTitle(
          pageTitle: isAr
              ? 'الخصوصية وشروط الاستخدام'
              : 'Confidentialité & Conditions',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
        children: [
          for (final s in sections)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceOf(context),
                borderRadius: BorderRadius.circular(18),
                boxShadow: AppColors.cardShadow,
                border: Border.all(color: AppColors.lineOf(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.title,
                    style: AppTypography.serif(
                      size: 16.5,
                      color: AppColors.inkOf(context),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    s.body,
                    style: AppTypography.sans(
                      size: 13.5,
                      color: AppColors.subTextOf(context),
                      height: 1.55,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

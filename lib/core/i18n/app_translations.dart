import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mode Bilingue complet Français / Arabe (RTL automatique via GetX)
class LocaleController extends GetxController {
  final isArabic = false.obs;

  Future<void> loadSavedLocale() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final code = prefs.getString('app_locale') ?? 'fr';
      isArabic.value = code == 'ar';
      if (isArabic.value) {
        Get.updateLocale(const Locale('ar', 'MA'));
      }
    } catch (_) {}
  }

  Future<void> toggleLanguage() async {
    isArabic.value = !isArabic.value;
    final next = isArabic.value
        ? const Locale('ar', 'MA')
        : const Locale('fr', 'MA');
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('app_locale', isArabic.value ? 'ar' : 'fr');
    } catch (_) {}
    Get.updateLocale(next);
  }
}

/// Helper pour traduire dynamiquement villes, catégories, états, statuts et contenus
class ArabicContentHelper {
  static bool get isArabic {
    if (Get.locale?.languageCode == 'ar') return true;
    if (Get.isRegistered<LocaleController>()) {
      return Get.find<LocaleController>().isArabic.value;
    }
    return false;
  }

  static const Map<String, String> _cityMap = {
    'Meknès': 'مكناس',
    'Meknes': 'مكناس',
    'Fès': 'فاس',
    'Fes': 'فاس',
    'Rabat': 'الرباط',
    'Casablanca': 'الدار البيضاء',
    'Marrakech': 'مراكش',
    'Tanger': 'طنجة',
    'Agadir': 'أكادير',
    'Oujda': 'وجدة',
    'Kénitra': 'القنيطرة',
    'Kenitra': 'القنيطرة',
    'Tétouan': 'تطوان',
    'Tetouan': 'تطوان',
    'Toutes les villes': 'جميع المدن',
    'Toutes': 'جميع المدن',
    'Inconnue': 'غير محددة',
  };

  static const Map<String, String> _catMap = {
    'Tout': 'الكل',
    'Tous': 'الكل',
    'Vêtements': 'ملابس',
    'Électronique': 'إلكترونيات',
    'Maison': 'منزل',
    'Véhicules': 'مركبات',
    'Sport': 'رياضة',
    'Livres': 'كتب',
    'Bricolage': 'أدوات',
    'Autre': 'أخرى',
  };

  static String translateCity(String? city) {
    final c = (city ?? '').trim();
    if (c.isEmpty) return isArabic ? 'مكناس' : 'Meknès';
    if (!isArabic) return c;
    return _cityMap[c] ?? c;
  }

  static String translateCategory(String? cat) {
    final c = (cat ?? '').trim();
    if (c.isEmpty) return '';
    if (!isArabic) return c;
    return _catMap[c] ?? c;
  }

  static String translateCondition(String? raw) {
    switch ((raw ?? '').toLowerCase()) {
      case 'neuf':
        return isArabic ? 'جديد' : 'Neuf';
      case 'comme_neuf':
        return isArabic ? 'كالجديد' : 'Comme neuf';
      case 'tres_bon':
        return isArabic ? 'حالة ممتازة' : 'Très bon état';
      case 'bon':
        return isArabic ? 'حالة جيدة' : 'Bon état';
      case 'correct':
        return isArabic ? 'حالة مقبولة' : 'Correct';
      case 'use':
        return isArabic ? 'مستعمل' : 'Usé';
      default:
        return (raw != null && raw.isNotEmpty)
            ? raw
            : (isArabic ? 'حالة جيدة' : 'Bon état');
    }
  }

  static String translateStatus(String? status) {
    switch ((status ?? '').toLowerCase()) {
      case 'pending_review':
        return isArabic ? 'قيد مراجعة الإدارة' : 'En attente de validation';
      case 'active':
        return isArabic ? 'نشط' : 'Active';
      case 'rejected':
        return isArabic ? 'مرفوض' : 'Refusée';
      case 'archived':
        return isArabic ? 'مؤرشف' : 'Archivée';
      case 'exchanged':
        return isArabic ? 'تم التبادل' : 'Échangée';
      case 'pending':
        return isArabic ? 'قيد الانتظار' : 'En attente';
      case 'countered':
        return isArabic ? 'عرض مضاد' : 'Contre-offre';
      case 'accepted':
        return isArabic ? 'مقبول' : 'Acceptée';
      case 'cancelled':
        return isArabic ? 'ملغى' : 'Annulée';
      default:
        return status ?? '';
    }
  }
}

class AppTranslations extends Translations {
  @override
  Map<String, Map<String, String>> get keys => {
        'fr_MA': {
          // Navigation
          'nav_home': 'Accueil',
          'nav_explore': 'Explorer',
          'nav_publish': 'Publier',
          'nav_messages': 'Messages',
          'nav_profile': 'Profil',
          // Common
          'login_btn': 'Connexion',
          'logout': 'Se déconnecter',
          'cancel': 'Annuler',
          'confirm': 'Confirmer',
          'save': 'Enregistrer',
          'loading': 'Chargement…',
          'error': 'Erreur',
          'success': 'Succès',
          'retry': 'Réessayer',
          'reset': 'Réinitialiser',
          'edit': 'Modifier',
          'delete': 'Supprimer',
          'all_cities': 'Toutes les villes',
          'change_city': 'changer',
          'choose_city': 'Choisir une ville',
          'choose_city_sub': 'Affichez les objets disponibles à l\'échange autour de vous.',
          'barter_badge': 'Troc',
          // Auth (Email + Password + 1-time WhatsApp)
          'auth_login_tab': 'Se connecter',
          'auth_register_tab': 'Créer un compte',
          'auth_login_title': 'Bon retour sur Trocly',
          'auth_login_sub': 'Connectez-vous avec votre e-mail et mot de passe — aucun code WhatsApp nécessaire après vérification !',
          'auth_register_title': 'Créer votre compte',
          'auth_register_sub': 'Inscrivez-vous par e-mail. Votre WhatsApp est vérifié une seule fois pour sécuriser vos échanges.',
          'email_label': 'Adresse e-mail',
          'email_hint': 'exemple@email.com',
          'password_label': 'Mot de passe',
          'password_hint': 'Minimum 6 caractères',
          'fullname_label': 'Nom complet',
          'fullname_hint': 'Ex : Salma Bennani',
          'whatsapp_label': 'Numéro WhatsApp (vérifié 1 seule fois)',
          'city_label': 'Votre ville',
          'login_submit': 'Se connecter',
          'register_submit': 'S\'inscrire et vérifier WhatsApp',
          'otp_step': 'Vérification unique',
          'otp_title': 'Vérifiez votre WhatsApp',
          'otp_sent_to': 'Code envoyé au',
          'otp_once_note': 'Cette vérification n\'est demandée qu\'une seule fois.',
          'otp_resend_in': 'Renvoyer dans',
          'otp_resend': 'Renvoyer un nouveau code',
          'otp_validate': 'Valider et continuer',
          'alt_whatsapp_login': 'Connexion rapide par code WhatsApp uniquement',
          // Feed & Categories
          'search_hint': 'Vêtements, vélo, console…',
          'search_full_hint': 'Rechercher un vêtement, un vélo, une console…',
          'hero_title': 'Échangez malin,\nzéro frais !',
          'hero_sub': 'Troc sécurisé par double QR',
          'publish_item': 'Publier un objet',
          'smart_matches': 'Échanges compatibles pour vous',
          'recent_nearby': 'Nouveautés près de vous',
          'categories': 'Catégories',
          'cat_all': 'Tout',
          'cat_vetements': 'Vêtements',
          'cat_electronique': 'Électronique',
          'cat_maison': 'Maison',
          'cat_vehicules': 'Véhicules',
          'cat_sport': 'Sport',
          'cat_livres': 'Livres',
          'cat_bricolage': 'Bricolage',
          'cat_autre': 'Autre',
          'filter_city': 'Ville',
          'filter_category': 'Catégorie',
          'filter_condition': 'État',
          // Profile & Favorites
          'profile_title': 'Profil',
          'favorites': 'Mes favoris',
          'no_favorites_title': 'Aucun favori enregistré',
          'no_favorites_sub': 'Appuyez sur le cœur d\'une annonce pour la retrouver rapidement ici.',
          'explore_listings': 'Explorer les annonces',
          'manage_listings': 'Gérer toutes mes annonces',
          'admin_panel': 'Administration & Modération',
          'lang_switch': 'العربية (RTL)',
          'trust_label': 'Confiance',
          'exchanges_label': 'Échanges',
          'reviews_label': 'avis',
          'tab_listings': 'Annonces',
          'tab_meetings': 'RDV',
          'tab_reviews': 'Avis',
          'no_listings_title': 'Aucune annonce publiée',
          'no_listings_sub': 'Ajoutez un objet pour commencer à proposer des échanges.',
          'login_profile_title': 'Connectez-vous à votre profil',
          'login_profile_sub': 'Consultez vos annonces, votre score de confiance, vos RDV QR et vos avis.',
          'sign_in': 'Se connecter',
          // My Listings & Moderation
          'my_listings': 'Mes annonces',
          'tab_pending_review': 'En attente',
          'tab_active': 'Actives',
          'tab_rejected': 'Refusées',
          'tab_archived': 'Archivées',
          'tab_exchanged': 'Échangées',
          'pending_review_banner': 'Annonce envoyée ! Elle sera publiée dès validation par l\'administrateur.',
          'updated_banner': 'Annonce mise à jour avec succès !',
          'rejection_reason_prefix': 'Motif :',
          'no_listing_in_tab': 'Aucune annonce dans cette catégorie',
          // Listing detail
          'details_title': 'Détails',
          'wishes_label': 'RECHERCHE EN ÉCHANGE',
          'open_swap': 'Échange ouvert',
          'description_label': 'Description',
          'no_description': 'Aucune description supplémentaire.',
          'report_listing': 'Signaler cette annonce',
          'propose_swap': 'Proposer un troc',
          'edit_listing': 'Modifier l\'annonce',
          'owner_member': 'Membre Trocly',
          // Messages Inbox & Chat & Offers
          'inbox_all': 'Tous',
          'inbox_active': 'En cours',
          'inbox_done': 'Terminés',
          'inbox_login_title': 'Connectez-vous pour discuter',
          'inbox_login_sub': 'Vos négociations et échanges en cours apparaîtront ici.',
          'inbox_empty_title': 'Aucune conversation',
          'inbox_empty_sub': 'Proposez un échange sur une annonce pour ouvrir une discussion en temps réel.',
          'offer_received': 'PROPOSITION REÇUE',
          'offer_sent': 'PROPOSITION ENVOYÉE',
          'offer_countered': 'CONTRE-OFFRE',
          'offer_accepted': 'ÉCHANGE ACCEPTÉ',
          'offer_rejected': 'PROPOSITION REFUSÉE',
          'offer_cancelled': 'OFFRE ANNULÉE',
          'offer_received_badge': 'PROPOSITION REÇUE',
          'offer_sent_badge': 'PROPOSITION ENVOYÉE',
          'offer_counter_badge': 'CONTRE-OFFRE',
          'offer_accepted_badge': 'ÉCHANGE ACCEPTÉ',
          'offer_rejected_badge': 'PROPOSITION REFUSÉE',
          'offer_cancelled_badge': 'OFFRE ANNULÉE',
          'soulte_possible': 'Soulte possible',
          'view_offer_details': 'Voir les détails de l\'offre',
          'offer_details_title': 'Détails de l\'offre',
          'offered_items': 'Objets proposés',
          'target_items': 'Objet demandé',
          'items_offered': 'Objets proposés',
          'items_requested': 'Objet demandé',
          'tap_to_inspect': 'Appuyez sur un objet pour ouvrir sa fiche complète',
          'accept': 'Accepter',
          'reject': 'Refuser',
          'accept_offer': 'Accepter',
          'reject_offer': 'Refuser',
          'counter_offer': 'Contre-offre',
          'plan_qr_meeting': 'Planifier un rendez-vous QR',
          'schedule_meeting': 'Fixer le rendez-vous',
          'view_meeting_qr': 'Voir le RDV / QR',
          'write_message': 'Écrivez un message…',
          'type_message_hint': 'Écrivez un message…',
          'no_messages_yet': 'Démarrez la discussion pour organiser votre troc.',
          // Reports
          'report_title': 'Signaler',
          'report_heading': 'Signaler un problème',
          'report_sub': 'Aidez-nous à garder la communauté Trocly fiable et bienveillante.',
          'report_reason_label': 'Motif du signalement',
          'report_details_label': 'Précisions (optionnel)',
          'report_details_hint': 'Décrivez brièvement ce qui s\'est passé…',
          'report_submit': 'Envoyer le signalement',
          'report_success': 'Signalement transmis à l\'équipe Trocly. Merci !',
          'reason_fraud': 'Fausse annonce / Arnaque',
          'reason_inappropriate': 'Photos inappropriées',
          'reason_abusive': 'Harcèlement / Comportement abusif',
          'reason_spam': 'Spam / Contenu répété',
          'reason_other': 'Autre problème (ex. absent au RDV)',
          'report_confidential': 'Signalement confidentiel traité par l\'équipe Trocly.',
          'report_reason_fraud': 'Fausse annonce / Arnaque',
          'report_reason_spam': 'Spam / Contenu répété',
          'report_reason_images': 'Photos inappropriées ou interdites',
          'report_reason_abusive': 'Harcèlement / Comportement abusif',
          'report_reason_other': 'Autre problème (ex. absent au RDV)',
          'report_sent_title': 'Signalement envoyé',
          'report_sent_body': 'Merci ! Notre équipe va examiner ce signalement.',
          // Splash
          'splash_tagline': 'Échangez malin, sans payer',
          // Onboarding
          'onboarding_skip': 'Passer',
          'onboarding_next': 'Suivant',
          'onboarding_start': 'Commencer à troquer',
          'onboarding_slide1_title': 'Échangez sans prix fixe',
          'onboarding_slide1_sub': 'Publiez ce que vous avez et indiquez ce que vous cherchez. Besoin d\'équilibrer ? L\'option « Soulte possible » reste 100% libre entre vous.',
          'onboarding_slide2_title': 'Rendez-vous sécurisé par QR',
          'onboarding_slide2_sub': 'Choisissez un lieu public sûr sur la carte, scannez vos QR codes face à face et obtenez votre certificat d\'échange officiel.',
          'onboarding_slide3_title': 'Cycles intelligents à 3',
          'onboarding_slide3_sub': 'Vous voulez l\'objet de B, B veut celui de C et C veut le vôtre ? Trocly détecte automatiquement les échanges triangulaires.',
          // Chat Quick Replies
          'chat_quick_reply_1': 'Toujours disponible ?',
          'chat_quick_reply_2': 'D\'accord pour l\'échange !',
          'chat_quick_reply_3': 'Soulte possible ?',
          'chat_quick_reply_4': 'On se retrouve à…',
          // Trust Badges
          'trust_whatsapp_verified': 'WhatsApp vérifié',
          'trust_google_verified': 'Google vérifié',
          'trust_10_plus_swaps': '10+ trocs',
          'trust_level_ambassador': 'Ambassadeur Trocly',
          'trust_level_expert': 'Troqueur Expert',
          'trust_level_active': 'Troqueur Actif',
          'trust_level_new': 'Nouveau membre',
          'trust_eco_kg': '{kg} kg évités',
          // Swap Celebration
          'celebration_continue': 'Continuer',
          // QR Screen
          'qr_export_png': 'Export PNG',
          'qr_export_error': 'Impossible de générer l\'image : {error}',
          'qr_weekday_mon': 'Lun.',
          'qr_weekday_tue': 'Mar.',
          'qr_weekday_wed': 'Mer.',
          'qr_weekday_thu': 'Jeu.',
          'qr_weekday_fri': 'Ven.',
          'qr_weekday_sat': 'Sam.',
          'qr_weekday_sun': 'Dim.',
          'qr_month_jan': 'janv.',
          'qr_month_feb': 'févr.',
          'qr_month_mar': 'mars',
          'qr_month_apr': 'avr.',
          'qr_month_may': 'mai',
          'qr_month_jun': 'juin',
          'qr_month_jul': 'juil.',
          'qr_month_aug': 'août',
          'qr_month_sep': 'sept.',
          'qr_month_oct': 'oct.',
          'qr_month_nov': 'nov.',
          'qr_month_dec': 'déc.',
          'qr_toast_confirmed_title': 'Rendez-vous confirmé !',
          'qr_toast_confirmed_body': 'Vos codes QR pour {location} sont prêts.',
          'qr_toast_cancelled_title': 'Rendez-vous annulé',
          'qr_toast_cancelled_body': 'Le rendez-vous a été annulé.',
          'qr_toast_cancelled_body_reason': '{reason}',
          'qr_cancel_dialog_title': 'Annuler le rendez-vous ?',
          'qr_cancel_dialog_sub': '{partner} recevra immédiatement une notification avec le motif de l\'annulation.',
          'qr_cancel_preset_1': 'Empêchement imprévu',
          'qr_cancel_preset_2': 'Autre créneau souhaité',
          'qr_cancel_preset_3': 'Objet plus disponible',
          'qr_cancel_other_hint': 'Autre motif (facultatif)…',
          'qr_cancel_keep': 'Garder',
          'qr_cancel_confirm': 'Confirmer l\'annulation',
          'qr_not_found_title': 'Rendez-vous introuvable',
          'qr_not_found_action': 'Retour',
          'qr_expired_action': 'Retour aux messages',
          'qr_waiting_initiator_title': 'En attente de {partner}',
          'qr_waiting_initiator_sub': 'Votre proposition de rendez-vous a été envoyée. Seul {partner} peut l\'accepter pour générer vos deux codes QR.',
          'qr_live_update': 'Mise à jour automatique en direct',
          'qr_proposal_title': 'Proposition de {partner}',
          'qr_proposal_sub': 'Acceptez ce rendez-vous pour générer vos deux codes QR personnels de validation.',
          'qr_accept_generate_qr': 'Accepter et générer les QR',
          'qr_scan_label_1': '1/2 scan effectué — en attente de l\'autre participant',
          'qr_scan_label_2': '{count}/2 scans — présentez votre QR et scannez celui de l\'autre',
          'qr_copied_title': 'Copié',
          'qr_copied_body': 'Code QR copié dans le presse-papiers',
          'qr_cert_title': 'Certificat d\'échange vérifié ✓',
          'qr_cert_details': 'Réf : {ref}\nLieu : {location}\nPartenaire : {partner}\nDate : {date} à {time}',
          'qr_share_cert': 'Partager le certificat',
          'qr_download_png': 'Image PNG',
          'qr_check_partner_scanned': '{partner} a scanné votre code',
          'qr_check_waiting_partner': 'En attente que {partner} scanne votre code',
          'qr_check_you_scanned': 'Vous avez scanné le code de {partner}',
          'qr_check_scan_partner': 'Scannez le code de {partner}',
          'qr_share_meeting': 'Partager le rendez-vous',
          'qr_cancel_meeting': 'Annuler ce rendez-vous',
          'qr_rate_partner': 'Laisser un avis à {partner}',
          'qr_scan_partner_code': 'Scanner son code',
          'celebration_title_3way': 'Échange à trois confirmé',
          'celebration_sub_3way': 'Félicitations ! Votre échange à trois est terminé.',
          'celebration_eco_badge': '{count} kg de CO₂ évités',
          'qr_verify_cert_title': 'Vérifier un certificat',
          'qr_verify_cert_hint': 'Ex: TRC-A1B2C3',
          'qr_verify_cert_label': 'Référence du certificat',
          'qr_verify_valid': 'Valide : {participants} ({location})',
          'qr_verify_invalid': 'Certificat introuvable ou non validé.',
          'qr_verify_network_error': 'Erreur réseau lors de la vérification.',
          'qr_verify_checking': 'Vérification…',
          'qr_verify_btn': 'Vérifier',
          'qr_verify_close': 'Fermer',
        },
        'ar_MA': {
          // Navigation
          'nav_home': 'الرئيسية',
          'nav_explore': 'استكشف',
          'nav_publish': 'نشر',
          'nav_messages': 'الرسائل',
          'nav_profile': 'حسابي',
          // Common
          'login_btn': 'تسجيل الدخول',
          'logout': 'تسجيل الخروج',
          'cancel': 'إلغاء',
          'confirm': 'تأكيد',
          'save': 'حفظ',
          'loading': 'جارٍ التحميل…',
          'error': 'خطأ',
          'success': 'تم بنجاح',
          'retry': 'إعادة المحاولة',
          'reset': 'إعادة ضبط',
          'edit': 'تعديل',
          'delete': 'حذف',
          'all_cities': 'جميع المدن',
          'change_city': 'تغيير',
          'choose_city': 'اختر مدينتك',
          'choose_city_sub': 'اعرض الأغراض المتاحة للمقايضة بالقرب منك.',
          'barter_badge': 'مقايضة',
          // Auth
          'auth_login_tab': 'تسجيل الدخول',
          'auth_register_tab': 'حساب جديد',
          'auth_login_title': 'مرحباً بعودتك إلى تروكلي',
          'auth_login_sub': 'سجّل الدخول ببريدك الإلكتروني وكلمة المرور — بدون رمز واتساب بعد التوثيق الأول!',
          'auth_register_title': 'إنشاء حساب جديد',
          'auth_register_sub': 'سجّل ببريدك الإلكتروني، وسيتم توثيق رقم واتساب مرة واحدة فقط لحماية مبادلاتك.',
          'email_label': 'البريد الإلكتروني',
          'email_hint': 'exemple@email.com',
          'password_label': 'كلمة المرور',
          'password_hint': '6 أحرف على الأقل',
          'fullname_label': 'الاسم الكامل',
          'fullname_hint': 'مثال: سلمى بناني',
          'whatsapp_label': 'رقم واتساب (يُوثَّق مرة واحدة فقط)',
          'city_label': 'مدينتك',
          'login_submit': 'تسجيل الدخول',
          'register_submit': 'إنشاء الحساب وتوثيق واتساب',
          'otp_step': 'توثيق لمرة واحدة',
          'otp_title': 'أكّد رقم واتساب',
          'otp_sent_to': 'تم إرسال الرمز إلى',
          'otp_once_note': 'يُطلب هذا التحقق مرة واحدة فقط ولن يتكرر.',
          'otp_resend_in': 'إعادة الإرسال خلال',
          'otp_resend': 'إرسال رمز جديد',
          'otp_validate': 'تأكيد ومتابعة',
          'alt_whatsapp_login': 'دخول سريع عبر رمز واتساب فقط',
          // Feed & Categories
          'search_hint': 'ملابس، دراجة، إلكترونيات…',
          'search_full_hint': 'ابحث عن ملابس، دراجة، إلكترونيات…',
          'hero_title': 'قايض بذكاء،\nبدون مصاريف!',
          'hero_sub': 'تبادل آمن برمز QR مزدوج',
          'publish_item': 'أضف غرضاً',
          'smart_matches': 'مبادلات مناسبة لك',
          'recent_nearby': 'الأحدث بالقرب منك',
          'categories': 'الفئات',
          'cat_all': 'الكل',
          'cat_vetements': 'ملابس',
          'cat_electronique': 'إلكترونيات',
          'cat_maison': 'منزل',
          'cat_vehicules': 'مركبات',
          'cat_sport': 'رياضة',
          'cat_livres': 'كتب',
          'cat_bricolage': 'أدوات',
          'cat_autre': 'أخرى',
          'filter_city': 'المدينة',
          'filter_category': 'الفئة',
          'filter_condition': 'الحالة',
          // Profile & Favorites
          'profile_title': 'حسابي',
          'favorites': 'المفضلة',
          'no_favorites_title': 'لا توجد إعلانات مفضلة',
          'no_favorites_sub': 'اضغط على القلب في أي إعلان للعودة إليه بسرعة هنا.',
          'explore_listings': 'استكشف الإعلانات',
          'manage_listings': 'إدارة جميع إعلاناتي',
          'admin_panel': 'الإدارة والمراقبة',
          'lang_switch': 'Français (LTR)',
          'trust_label': 'الثقة',
          'exchanges_label': 'المبادلات',
          'reviews_label': 'تقييمات',
          'tab_listings': 'إعلاناتي',
          'tab_meetings': 'المواعيد',
          'tab_reviews': 'التقييمات',
          'no_listings_title': 'لا توجد إعلانات منشورة',
          'no_listings_sub': 'أضف غرضاً للبدء في تلقي عروض المقايضة.',
          'login_profile_title': 'سجّل الدخول إلى حسابك',
          'login_profile_sub': 'اطّلع على إعلاناتك، رصيد الثقة، مواعيد QR والتقييمات.',
          'sign_in': 'تسجيل الدخول',
          // My Listings & Moderation
          'my_listings': 'إعلاناتي',
          'tab_pending_review': 'قيد المراجعة',
          'tab_active': 'النشطة',
          'tab_rejected': 'المرفوضة',
          'tab_archived': 'المؤرشفة',
          'tab_exchanged': 'المُتبادَلة',
          'pending_review_banner': 'تم إرسال إعلانك بنجاح! سيُعرض للجميع فور موافقة الإدارة.',
          'updated_banner': 'تم تحديث الإعلان بنجاح!',
          'rejection_reason_prefix': 'السبب:',
          'no_listing_in_tab': 'لا توجد إعلانات في هذا القسم',
          // Listing detail
          'details_title': 'التفاصيل',
          'wishes_label': 'يبحث مقابل ذلك عن',
          'open_swap': 'مفتوح للمقايضة',
          'description_label': 'الوصف',
          'no_description': 'لا يوجد وصف إضافي.',
          'report_listing': 'الإبلاغ عن هذا الإعلان',
          'propose_swap': 'اقترح مقايضة',
          'edit_listing': 'تعديل الإعلان',
          'owner_member': 'عضو في تروكلي',
          // Messages Inbox & Chat & Offers
          'inbox_all': 'الكل',
          'inbox_active': 'قيد التنفيذ',
          'inbox_done': 'المنتهية',
          'inbox_login_title': 'سجّل الدخول للمحادثة',
          'inbox_login_sub': 'ستظهر مفاوضاتك وعروض التبادل الجارية هنا.',
          'inbox_empty_title': 'لا توجد محادثات حالياً',
          'inbox_empty_sub': 'اقترح مقايضة على أي إعلان لبدء محادثة فورية.',
          'offer_received': 'عرض مستلم',
          'offer_sent': 'عرض مرسل',
          'offer_countered': 'عرض مضاد',
          'offer_accepted': 'تم قبول المقايضة',
          'offer_rejected': 'عرض مرفوض',
          'offer_cancelled': 'عرض ملغى',
          'offer_received_badge': 'عرض مستلم',
          'offer_sent_badge': 'عرض مرسل',
          'offer_counter_badge': 'عرض مضاد',
          'offer_accepted_badge': 'تم قبول المقايضة',
          'offer_rejected_badge': 'عرض مرفوض',
          'offer_cancelled_badge': 'عرض ملغى',
          'soulte_possible': 'فرق مالي ممكن',
          'view_offer_details': 'عرض تفاصيل العرض',
          'offer_details_title': 'تفاصيل عرض المقايضة',
          'offered_items': 'الأغراض المقترحة',
          'target_items': 'الغرض المطلوب',
          'items_offered': 'الأغراض المقترحة',
          'items_requested': 'الغرض المطلوب',
          'tap_to_inspect': 'اضغط على أي غرض لعرض صفحته الكاملة',
          'accept': 'قبول',
          'reject': 'رفض',
          'accept_offer': 'قبول',
          'reject_offer': 'رفض',
          'counter_offer': 'عرض مضاد',
          'plan_qr_meeting': 'تحديد موعد اللقاء QR',
          'schedule_meeting': 'تحديد موعد اللقاء',
          'view_meeting_qr': 'عرض الموعد / رمز QR',
          'write_message': 'اكتب رسالة…',
          'type_message_hint': 'اكتب رسالة…',
          'no_messages_yet': 'ابدأ المحادثة لتنظيم عملية التبادل.',
          // Reports
          'report_title': 'إبلاغ',
          'report_heading': 'الإبلاغ عن مشكلة',
          'report_sub': 'ساعدنا في الحفاظ على مجتمع تروكلي آمناً وموثوقاً.',
          'report_reason_label': 'سبب الإبلاغ',
          'report_details_label': 'تفاصيل إضافية (اختياري)',
          'report_details_hint': 'اشرح بإيجاز ما حدث…',
          'report_submit': 'إرسال البلاغ',
          'report_success': 'تم إرسال البلاغ إلى فريق تروكلي بنجاح. شكراً لك!',
          'reason_fraud': 'إعلان مزيف / احتيال',
          'reason_inappropriate': 'صور غير لائقة',
          'reason_abusive': 'تحرش / سلوك مسيء',
          'reason_spam': 'رسائل مزعجة / محتوى مكرر',
          'reason_other': 'مشكلة أخرى (مثلاً عدم الحضور للموعد)',
          'report_confidential': 'يتم التعامل مع جميع البلاغات بسرية تامة من قبل فريق تروكلي.',
          'report_reason_fraud': 'إعلان مزيف / احتيال',
          'report_reason_spam': 'رسائل مزعجة / محتوى مكرر',
          'report_reason_images': 'صور غير لائقة أو محظورة',
          'report_reason_abusive': 'تحرش / سلوك مسيء',
          'report_reason_other': 'مشكلة أخرى (مثلاً عدم الحضور للموعد)',
          'report_sent_title': 'تم إرسال البلاغ',
          'report_sent_body': 'شكراً لك! سيقوم فريقنا بمراجعة البلاغ فوراً.',
        // Splash
          'splash_tagline': 'قايض بذكاء، بدون مقابل مادي',
          // Onboarding
          'onboarding_skip': 'تخطي',
          'onboarding_next': 'التالي',
          'onboarding_start': 'ابدأ المقايضة',
          'onboarding_slide1_title': 'قايض بدون سعر ثابت',
          'onboarding_slide1_sub': 'انشر ما لديك وحدد ما تبحث عنه. إذا احتجت لتوازن بسيط، يظل خيار « إمكانية فرق مالي » حراً 100% بينكما.',
          'onboarding_slide2_title': 'موعد آمن برمز QR',
          'onboarding_slide2_sub': 'اختر مكاناً عمومياً آمناً على الخريطة، امسح رمزي QR وجهاً لوجه واحصل على شهادة مقايضة رسمية.',
          'onboarding_slide3_title': 'دورات ثلاثية ذكية',
          'onboarding_slide3_sub': 'تريد غرض ب، وب يريد غرض ج، وج يريد غرضك؟ تروكلي يكتشف التبادلات الثلاثية تلقائياً.',
          // Chat Quick Replies
          'chat_quick_reply_1': 'هل ما زال متوفراً؟',
          'chat_quick_reply_2': 'موافق على المقايضة!',
          'chat_quick_reply_3': 'هل يمكن إضافة فرق بسيط؟',
          'chat_quick_reply_4': 'نلتقي في…',
          // Trust Badges
          'trust_whatsapp_verified': 'واتساب موثق',
          'trust_google_verified': 'جوجل موثق',
          'trust_10_plus_swaps': '10+ مقايضات',
          'trust_level_ambassador': 'سفير تروكلي',
          'trust_level_expert': 'مقايض خبير',
          'trust_level_active': 'مقايض نشيط',
          'trust_level_new': 'عضو جديد',
          'trust_eco_kg': '{kg} كغ محفوظة',
          // Swap Celebration
          'celebration_continue': 'متابعة',
          // QR Screen
          'qr_export_png': 'تصدير PNG',
          'qr_export_error': 'تعذر إنشاء الصورة: {error}',
          'qr_weekday_mon': 'الإثنين',
          'qr_weekday_tue': 'الثلاثاء',
          'qr_weekday_wed': 'الأربعاء',
          'qr_weekday_thu': 'الخميس',
          'qr_weekday_fri': 'الجمعة',
          'qr_weekday_sat': 'السبت',
          'qr_weekday_sun': 'الأحد',
          'qr_month_jan': 'يناير',
          'qr_month_feb': 'فبراير',
          'qr_month_mar': 'مارس',
          'qr_month_apr': 'أبريل',
          'qr_month_may': 'مايو',
          'qr_month_jun': 'يونيو',
          'qr_month_jul': 'يوليو',
          'qr_month_aug': 'أغسطس',
          'qr_month_sep': 'سبتمبر',
          'qr_month_oct': 'أكتوبر',
          'qr_month_nov': 'نوفمبر',
          'qr_month_dec': 'ديسمبر',
          'qr_toast_confirmed_title': 'تم تأكيد الموعد!',
          'qr_toast_confirmed_body': 'رموز QR الخاصة بك لـ {location} جاهزة.',
          'qr_toast_cancelled_title': 'تم إلغاء الموعد',
          'qr_toast_cancelled_body': 'تم إلغاء الموعد.',
          'qr_toast_cancelled_body_reason': '{reason}',
          'qr_cancel_dialog_title': 'إلغاء الموعد؟',
          'qr_cancel_dialog_sub': 'سيتلقى {partner} فوراً إشعاراً مع سبب الإلغاء.',
          'qr_cancel_preset_1': 'ظرف طارئ',
          'qr_cancel_preset_2': 'موعد آخر مطلوب',
          'qr_cancel_preset_3': 'الغرض لم يعد متاحاً',
          'qr_cancel_other_hint': 'سبب آخر (اختياري)…',
          'qr_cancel_keep': 'الاحتفاظ',
          'qr_cancel_confirm': 'تأكيد الإلغاء',

          'celebration_title_3way': 'تم تأكيد المقايضة الثلاثية',
          'celebration_sub_3way': 'تهانينا! لقد أكملت عملية تبادل بين ثلاثة أعضاء.',
          'celebration_eco_badge': 'تم تجنب {count} كغ من ثاني أكسيد الكربون',
          'qr_not_found_title': 'الموعد غير موجود',
          'qr_not_found_action': 'رجوع',
          'qr_expired_action': 'العودة للرسائل',
          'qr_waiting_initiator_title': 'بانتظار {partner}',
          'qr_waiting_initiator_sub': 'تم إرسال اقتراح الموعد. فقط {partner} يمكنه قبوله لإنشاء رمزي QR.',
          'qr_live_update': 'تحديث مباشر تلقائي',
          'qr_proposal_title': 'اقتراح من {partner}',
          'qr_proposal_sub': 'اقبل هذا الموعد لإنشاء رمزي QR الشخصيين للتحقق.',
          'qr_accept_generate_qr': 'قبول وإنشاء رموز QR',
          'qr_scan_label_1': 'تم مسح رمز 1/2 — بانتظار الطرف الآخر',
          'qr_scan_label_2': '{count}/2 عمليات مسح — اعرض رمزك وامسح رمز الآخر',
          'qr_copied_title': 'تم النسخ',
          'qr_copied_body': 'تم نسخ رمز QR إلى الحافظة',

          'qr_cert_title': 'شهادة مقايضة موثّقة ✓',
          'qr_cert_details': 'المرجع: {ref}\nالمكان: {location}\nالشريك: {partner}\nالتاريخ: {date} · {time}',
          'qr_share_cert': 'مشاركة الشهادة',
          'qr_download_png': 'تحميل PNG',
          'qr_check_partner_scanned': '{partner} قام بمسح رمزك',
          'qr_check_waiting_partner': 'بانتظار أن يمسح {partner} رمزك',
          'qr_check_you_scanned': 'لقد مسحت رمز {partner}',
          'qr_check_scan_partner': 'امسح رمز {partner}',
          'qr_share_meeting': 'مشاركة تفاصيل الموعد',
          'qr_cancel_meeting': 'إلغاء هذا الموعد',
          'qr_rate_partner': 'تقييم الشريك {partner}',
          'qr_scan_partner_code': 'مسح رمز الشريك',
          'qr_verify_cert_title': 'التحقق من الشهادة',
          'qr_verify_cert_hint': 'مثال: TRC-A1B2C3',
          'qr_verify_cert_label': 'رقم الشهادة',
          'qr_verify_valid': 'صالح: {participants} ({location})',
          'qr_verify_invalid': 'الشهادة غير موجودة أو غير مصادق عليها.',

          'qr_verify_network_error': 'خطأ في الشبكة أثناء التحقق.',
          'qr_verify_checking': 'جاري التحقق…',
          'qr_verify_btn': 'تحقق',
          'qr_verify_close': 'إغلاق',
        },
      };
}

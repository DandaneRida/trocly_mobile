import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../controllers/auth_controller.dart';
import '../../../../controllers/listings_controller.dart';
import '../../../../core/i18n/app_translations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/trocly_bottom_nav.dart';
import '../../../../core/widgets/trocly_brand_header.dart';

class CompleteProfileScreen extends StatefulWidget {
  const CompleteProfileScreen({Key? key}) : super(key: key);

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  final AuthController _authController = Get.find<AuthController>();
  final ListingsController _listingsController = Get.find<ListingsController>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  String _selectedCity = 'Meknès';

  final List<String> _fallbackCities = const [
    'Meknès',
    'Fès',
    'Rabat',
    'Casablanca',
    'Marrakech',
    'Tanger',
    'Agadir',
    'Oujda',
    'Kénitra',
    'Tétouan',
  ];

  @override
  void initState() {
    super.initState();
    if (_authController.userName.value.trim().isNotEmpty) {
      _nameController.text = _authController.userName.value.trim();
    }
    if (_authController.phone.value.trim().isNotEmpty) {
      _phoneController.text = _authController.phone.value.trim();
    }
    if (_authController.selectedCity.value.trim().isNotEmpty) {
      _selectedCity = _authController.selectedCity.value.trim();
    }
    if (_listingsController.cities.isEmpty) {
      _listingsController.fetchCities();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _showCityPicker() {
    final cityNames = _listingsController.cities.isNotEmpty
        ? _listingsController.cities.map((c) => c.name).toList()
        : _fallbackCities;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bgOf(context),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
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
                Text('Votre ville', style: AppTypography.serif(size: 22)),
                const SizedBox(height: 10),
                const Divider(),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: cityNames.length,
                    separatorBuilder: (_, __) => const Divider(),
                    itemBuilder: (_, idx) {
                      final city = cityNames[idx];
                      final isSelected = city == _selectedCity;
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          city,
                          style: AppTypography.sans(
                            size: 14,
                            weight: isSelected ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                        trailing: isSelected
                            ? const Icon(Icons.check_rounded, size: 18, color: AppColors.accent)
                            : null,
                        onTap: () {
                          setState(() => _selectedCity = city);
                          _authController.selectedCity.value = city;
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _submit() async {
    final isAr = ArabicContentHelper.isArabic;
    final name = _nameController.text.trim();
    if (name.length < 2) {
      Get.snackbar(
        isAr ? 'تنبيه' : 'Attention',
        isAr
            ? 'أدخل اسماً لا يقل عن حرفين.'
            : 'Entrez un nom d\'affichage (au moins 2 caractères).',
      );
      return;
    }

    final rawPhone = _phoneController.text.trim();
    final formattedPhone = _authController.formatPhone(rawPhone);
    if (!RegExp(r'^\+212[567]\d{8}$').hasMatch(formattedPhone)) {
      Get.snackbar(
        isAr ? 'رقم الهاتف مطلوب' : 'Numéro de téléphone requis',
        isAr
            ? 'أدخل رقم هاتف مغربي صحيح (مثال: 0612345678).'
            : 'Entrez un numéro marocain valide (ex. 0612345678).',
      );
      return;
    }

    _authController.userName.value = name;
    _authController.phone.value = formattedPhone;
    _authController.selectedCity.value = _selectedCity;

    // Authenticated Google / Email user missing phone number -> update via PATCH /users/me
    if (_authController.authToken.value.isNotEmpty) {
      final ok = await _authController.updateOwnProfile(
        displayName: name,
        city: _selectedCity,
        whatsappNumber: formattedPhone,
      );
      if (ok) {
        await _authController.completePostAuthNavigation();
      } else if (_authController.errorMessage.value.isNotEmpty) {
        Get.snackbar('error'.tr, _authController.errorMessage.value);
      }
      return;
    }

    // Legacy OTP pending-profile flow
    await _authController.completeProfile();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ArabicContentHelper.isArabic;
    return Scaffold(
      backgroundColor: AppColors.bgOf(context),
      bottomNavigationBar: const TroclyBottomNav(currentIndex: 4),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: TroclyAppBarTitle(
          pageTitle: isAr ? 'إكمال الملف الشخصي' : 'Finaliser le profil',
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 6, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: const LinearProgressIndicator(
                  value: 1.0,
                  minHeight: 4,
                  backgroundColor: AppColors.line,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.accent),
                ),
              ),
              const SizedBox(height: 28),
              Text(
                isAr ? 'أكمل معلوماتك' : 'Complétez votre profil',
                style: AppTypography.serif(size: 28),
              ),
              const SizedBox(height: 8),
              Text(
                isAr
                    ? 'رقم هاتفك المغربي ضروري لتنسيق لقاءات التبادل بأمان.'
                    : 'Votre numéro de téléphone marocain est requis pour sécuriser vos échanges et rendez-vous.',
                style: AppTypography.sans(
                  size: 13.5,
                  color: AppColors.subTextOf(context),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                isAr ? 'الاسم المعروض' : 'Nom d\'affichage',
                style: AppTypography.sans(
                  size: 12.5,
                  weight: FontWeight.w500,
                  color: AppColors.subTextOf(context),
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(hintText: 'ex. Salma El Idrissi'),
              ),
              const SizedBox(height: 18),
              Text(
                isAr ? 'رقم الهاتف (واتساب المغرب)' : 'Numéro de téléphone (WhatsApp)',
                style: AppTypography.sans(
                  size: 12.5,
                  weight: FontWeight.w500,
                  color: AppColors.subTextOf(context),
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  hintText: '0612345678',
                  prefixIcon: Icon(Icons.phone_outlined, size: 19),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                isAr ? 'المدينة الرئيسية' : 'Ville principale',
                style: AppTypography.sans(
                  size: 12.5,
                  weight: FontWeight.w500,
                  color: AppColors.subTextOf(context),
                ),
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: _showCityPicker,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceOf(context),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.lineOf(context)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_selectedCity, style: AppTypography.sans(size: 14)),
                      const Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Obx(
                () => PrimaryButton(
                  label: isAr ? 'ابدأ المقايضة' : 'Commencer à échanger',
                  isLoading: _authController.isLoading.value,
                  onPressed: _submit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

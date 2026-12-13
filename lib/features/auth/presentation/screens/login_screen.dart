import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../controllers/auth_controller.dart';
import '../../../../core/i18n/app_translations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/google_sign_in_sheet.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/trocly_bottom_nav.dart';
import '../../../../core/widgets/trocly_brand_header.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthController _authController = Get.find<AuthController>();

  // 0 = Email Login, 1 = Register (Email + 1-time WhatsApp), 2 = Quick WhatsApp OTP
  int _mode = 0;

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  String _selectedCity = 'Meknès';
  bool _obscurePassword = true;
  String? _errorText;

  static const List<String> _cities = [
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

  void _submit() {
    setState(() => _errorText = null);

    if (_mode == 0) {
      // Login with Email + Password (ZERO WhatsApp OTP once verified!)
      final mail = _emailController.text.trim();
      final pass = _passwordController.text.trim();
      if (!mail.contains('@') || !mail.contains('.')) {
        setState(() => _errorText = 'Entrez une adresse e-mail valide.');
        return;
      }
      if (pass.length < 6) {
        setState(() => _errorText = 'Le mot de passe doit contenir au moins 6 caractères.');
        return;
      }
      _authController.loginWithEmail(mail, pass);
      return;
    }

    if (_mode == 1) {
      // Register with Email + Password + 1-time Moroccan WhatsApp verification
      final name = _nameController.text.trim();
      final mail = _emailController.text.trim();
      final pass = _passwordController.text.trim();
      final rawPhone = _phoneController.text.trim().replaceAll(' ', '');
      final phoneRegex = RegExp(r'^(0?[5-7]\d{8})$');

      if (name.length < 2) {
        setState(() => _errorText = 'Entrez votre nom complet.');
        return;
      }
      if (!mail.contains('@') || !mail.contains('.')) {
        setState(() => _errorText = 'Entrez une adresse e-mail valide.');
        return;
      }
      if (pass.length < 6) {
        setState(() => _errorText = 'Mot de passe : 6 caractères minimum.');
        return;
      }
      if (!phoneRegex.hasMatch(rawPhone)) {
        setState(() => _errorText = 'Numéro WhatsApp marocain invalide (ex: 612345678).');
        return;
      }
      final digits = rawPhone.startsWith('0') ? rawPhone.substring(1) : rawPhone;
      _authController.registerWithEmail(
        emailInput: mail,
        password: pass,
        displayName: name,
        phoneNumber: '+212$digits',
        city: _selectedCity,
      );
      return;
    }

    // Legacy WhatsApp OTP-only quick login
    final raw = _phoneController.text.trim().replaceAll(' ', '');
    final regex = RegExp(r'^(0?[5-7]\d{8})$');
    if (!regex.hasMatch(raw)) {
      setState(() {
        _errorText = 'Entrez un numéro marocain valide (9 chiffres commençant par 6 ou 7).';
      });
      return;
    }
    final digits = raw.startsWith('0') ? raw.substring(1) : raw;
    _authController.sendOTP('+212$digits');
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgOf(context),
      bottomNavigationBar: const TroclyBottomNav(currentIndex: 4),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Get.back(),
        ),
        title: TroclyAppBarTitle(
          pageTitle: _mode == 1 ? 'auth_register_tab'.tr : 'auth_login_tab'.tr,
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Mode switcher (Se connecter / Créer un compte)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceOf(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.lineOf(context)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() {
                          _mode = 0;
                          _errorText = null;
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          decoration: BoxDecoration(
                            color: _mode == 0 ? AppColors.accent : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'auth_login_tab'.tr,
                            style: AppTypography.sans(
                              size: 13,
                              weight: FontWeight.w700,
                              color: _mode == 0 ? Colors.white : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() {
                          _mode = 1;
                          _errorText = null;
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          decoration: BoxDecoration(
                            color: _mode == 1 ? AppColors.accent : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'auth_register_tab'.tr,
                            style: AppTypography.sans(
                              size: 13,
                              weight: FontWeight.w700,
                              color: _mode == 1 ? Colors.white : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              Text(
                _mode == 0
                    ? 'auth_login_title'.tr
                    : _mode == 1
                        ? 'auth_register_title'.tr
                        : 'otp_title'.tr,
                style: AppTypography.serif(size: 26),
              ),
              const SizedBox(height: 6),
              Text(
                _mode == 0
                    ? 'auth_login_sub'.tr
                    : _mode == 1
                        ? 'auth_register_sub'.tr
                        : 'otp_once_note'.tr,
                style: AppTypography.sans(
                  size: 13,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 22),

              // 1-Click Google Sign-In (zero password required)
              const GoogleSignInButton(),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Expanded(child: Divider(color: AppColors.line)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      ArabicContentHelper.isArabic ? 'أو' : 'OU',
                      style: AppTypography.sans(
                        size: 11.5,
                        weight: FontWeight.w700,
                        color: AppColors.textHint,
                      ),
                    ),
                  ),
                  const Expanded(child: Divider(color: AppColors.line)),
                ],
              ),
              const SizedBox(height: 16),

              // Registration-only fields: Full Name
              if (_mode == 1) ...[
                _fieldLabel('fullname_label'.tr),
                const SizedBox(height: 6),
                TextField(
                  controller: _nameController,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    hintText: 'fullname_hint'.tr,
                    prefixIcon: const Icon(Icons.person_outline_rounded, size: 19),
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Email + Password fields (modes 0 & 1)
              if (_mode == 0 || _mode == 1) ...[
                _fieldLabel('email_label'.tr),
                const SizedBox(height: 6),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    hintText: 'email_hint'.tr,
                    prefixIcon: const Icon(Icons.mail_outline_rounded, size: 19),
                  ),
                ),
                const SizedBox(height: 14),
                _fieldLabel('password_label'.tr),
                const SizedBox(height: 6),
                TextField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  textInputAction: _mode == 0 ? TextInputAction.done : TextInputAction.next,
                  onSubmitted: (_) {
                    if (_mode == 0) _submit();
                  },
                  decoration: InputDecoration(
                    hintText: 'password_hint'.tr,
                    prefixIcon: const Icon(Icons.lock_outline_rounded, size: 19),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 19,
                      ),
                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                ),
                if (_mode == 0)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: _showForgotPasswordSheet,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        ArabicContentHelper.isArabic
                            ? 'نسيت كلمة المرور؟'
                            : 'Mot de passe oublié ?',
                        style: AppTypography.sans(
                          size: 12.5,
                          weight: FontWeight.w600,
                          color: AppColors.accent,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 14),
              ],

              // Phone field (mode 1 register OR mode 2 quick OTP)
              if (_mode == 1 || _mode == 2) ...[
                _fieldLabel('whatsapp_label'.tr),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceOf(context),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.lineOf(context)),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '+212',
                        style: AppTypography.sans(size: 14.5, weight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        onSubmitted: (_) => _submit(),
                        decoration: const InputDecoration(
                          hintText: '6 12 34 56 78',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
              ],

              // City dropdown for registration
              if (_mode == 1) ...[
                _fieldLabel('city_label'.tr),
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
                      value: _selectedCity,
                      isExpanded: true,
                      items: _cities
                          .map((c) => DropdownMenuItem(
                                value: c,
                                child: Text(ArabicContentHelper.translateCity(c)),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedCity = v);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],

              if (_errorText != null) ...[
                const SizedBox(height: 4),
                Text(
                  _errorText!,
                  style: AppTypography.sans(
                    size: 12,
                    color: AppColors.error,
                    weight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 10),
              ],

              const SizedBox(height: 12),
              Obx(
                () => PrimaryButton(
                  label: _mode == 0
                      ? 'login_submit'.tr
                      : _mode == 1
                          ? 'register_submit'.tr
                          : 'otp_validate'.tr,
                  isLoading: _authController.isLoading.value,
                  onPressed: _submit,
                ),
              ),
              const SizedBox(height: 16),

              Center(
                child: TextButton(
                  onPressed: () => setState(() {
                    _mode = _mode == 2 ? 0 : 2;
                    _errorText = null;
                  }),
                  child: Text(
                    _mode == 2 ? 'auth_login_tab'.tr : 'alt_whatsapp_login'.tr,
                    style: AppTypography.sans(
                      size: 12.5,
                      weight: FontWeight.w600,
                      color: AppColors.accent,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showForgotPasswordSheet() async {
    final isAr = ArabicContentHelper.isArabic;
    final resetEmailCtrl = TextEditingController(text: _emailController.text.trim());
    final resetCodeCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    int step = 0; // 0 = enter email, 1 = enter OTP + new password
    bool loading = false;
    bool obscureNew = true;
    String? sheetError;
    String? infoMsg;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                16,
                24,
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
                    const SizedBox(height: 18),
                    Text(
                      isAr ? 'إعادة تعيين كلمة المرور' : 'Réinitialiser le mot de passe',
                      style: AppTypography.serif(size: 22),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      step == 0
                          ? (isAr
                              ? 'أدخل بريدك الإلكتروني وسنرسل رمز تحقق عبر واتساب.'
                              : 'Entrez votre adresse e-mail : nous vous enverrons un code à 6 chiffres sur votre WhatsApp.')
                          : (infoMsg ??
                              (isAr
                                  ? 'أدخل الرمز الذي وصلك عبر واتساب وكلمة المرور الجديدة.'
                                  : 'Saisissez le code reçu sur WhatsApp et votre nouveau mot de passe.')),
                      style: AppTypography.sans(
                        size: 13,
                        color: AppColors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (step == 0) ...[
                      _fieldLabel('email_label'.tr),
                      const SizedBox(height: 6),
                      TextField(
                        controller: resetEmailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          hintText: 'email_hint'.tr,
                          prefixIcon: const Icon(Icons.mail_outline_rounded, size: 19),
                        ),
                      ),
                    ] else ...[
                      _fieldLabel(isAr ? 'رمز واتساب (6 أرقام)' : 'Code WhatsApp (6 chiffres)'),
                      const SizedBox(height: 6),
                      TextField(
                        controller: resetCodeCtrl,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        decoration: InputDecoration(
                          hintText: '123456',
                          counterText: '',
                          prefixIcon: const Icon(Icons.pin_outlined, size: 19),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _fieldLabel(isAr ? 'كلمة المرور الجديدة' : 'Nouveau mot de passe'),
                      const SizedBox(height: 6),
                      TextField(
                        controller: newPassCtrl,
                        obscureText: obscureNew,
                        decoration: InputDecoration(
                          hintText: isAr ? '6 أحرف على الأقل' : '6 caractères minimum',
                          prefixIcon: const Icon(Icons.lock_reset_rounded, size: 19),
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscureNew
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 19,
                            ),
                            onPressed: () => setModalState(() => obscureNew = !obscureNew),
                          ),
                        ),
                      ),
                    ],
                    if (sheetError != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        sheetError!,
                        style: AppTypography.sans(
                          size: 12.5,
                          color: AppColors.error,
                          weight: FontWeight.w500,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    PrimaryButton(
                      label: step == 0
                          ? (isAr ? 'إرسال رمز واتساب' : 'Envoyer le code WhatsApp')
                          : (isAr ? 'حفظ كلمة المرور الجديدة' : 'Enregistrer le nouveau mot de passe'),
                      isLoading: loading,
                      onPressed: () async {
                        if (step == 0) {
                          final mail = resetEmailCtrl.text.trim();
                          if (mail.isEmpty || !mail.contains('@')) {
                            setModalState(() {
                              sheetError = isAr
                                  ? 'يرجى إدخال بريد إلكتروني صحيح.'
                                  : 'Veuillez entrer une adresse e-mail valide.';
                            });
                            return;
                          }
                          setModalState(() {
                            loading = true;
                            sheetError = null;
                          });
                          final res = await _authController.forgotPassword(mail);
                          setModalState(() {
                            loading = false;
                            if (res['ok'] == true) {
                              step = 1;
                              infoMsg = isAr
                                  ? (res['messageAr']?.toString() ?? res['message']?.toString())
                                  : res['message']?.toString();
                            } else {
                              sheetError = res['message']?.toString();
                            }
                          });
                        } else {
                          final code = resetCodeCtrl.text.trim();
                          final pass = newPassCtrl.text.trim();
                          if (code.length < 4) {
                            setModalState(() {
                              sheetError = isAr
                                  ? 'يرجى إدخال الرمز المكون من 6 أرقام.'
                                  : 'Veuillez entrer le code à 6 chiffres.';
                            });
                            return;
                          }
                          if (pass.length < 6) {
                            setModalState(() {
                              sheetError = isAr
                                  ? 'كلمة المرور يجب أن تحتوي على 6 أحرف على الأقل.'
                                  : 'Le mot de passe doit contenir au moins 6 caractères.';
                            });
                            return;
                          }
                          setModalState(() {
                            loading = true;
                            sheetError = null;
                          });
                          final res = await _authController.resetPassword(
                            emailInput: resetEmailCtrl.text.trim(),
                            code: code,
                            newPassword: pass,
                          );
                          setModalState(() => loading = false);
                          if (res['ok'] == true) {
                            _emailController.text = resetEmailCtrl.text.trim();
                            _passwordController.clear();
                            if (ctx.mounted) Navigator.pop(ctx);
                            Get.snackbar(
                              isAr ? 'تم بنجاح' : 'Succès',
                              isAr
                                  ? (res['messageAr']?.toString() ?? 'تم تغيير كلمة المرور بنجاح!')
                                  : (res['message']?.toString() ?? 'Mot de passe réinitialisé !'),
                              backgroundColor: Colors.green.shade700,
                              colorText: Colors.white,
                              duration: const Duration(seconds: 4),
                            );
                          } else {
                            setModalState(() {
                              sheetError = res['message']?.toString();
                            });
                          }
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    resetEmailCtrl.dispose();
    resetCodeCtrl.dispose();
    newPassCtrl.dispose();
  }

  Widget _fieldLabel(String text) {
    return Text(
      text,
      style: AppTypography.sans(
        size: 12.5,
        weight: FontWeight.w600,
        color: AppColors.textSecondary,
      ),
    );
  }
}

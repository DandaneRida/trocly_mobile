import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../../../core/constants/api_constants.dart';
import '../../../../core/i18n/app_translations.dart';
import '../../../../core/theme/app_theme.dart';

/// Boîte de dialogue de vérification publique d'un certificat d'échange `TRC-XXXX`.
Future<void> showVerifyCertificateDialog(BuildContext context) async {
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
  ctrl.dispose();
}

import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import '../i18n/app_translations.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Wraps the app root and slides in a non-intrusive offline indicator banner
/// whenever device connectivity drops (`connectivity_plus`).
class OfflineBannerShell extends StatefulWidget {
  final Widget child;
  const OfflineBannerShell({super.key, required this.child});

  @override
  State<OfflineBannerShell> createState() => _OfflineBannerShellState();
}

class _OfflineBannerShellState extends State<OfflineBannerShell> {
  bool _isOffline = false;
  StreamSubscription<List<ConnectivityResult>>? _sub;

  @override
  void initState() {
    super.initState();
    _initConnectivity();
  }

  Future<void> _initConnectivity() async {
    try {
      final initial = await Connectivity().checkConnectivity();
      _apply(initial);
      _sub = Connectivity().onConnectivityChanged.listen(_apply);
    } catch (_) {
      // Safe no-op in widget tests or platforms without connectivity plugin
    }
  }

  void _apply(List<ConnectivityResult> results) {
    final offline =
        results.isEmpty || results.every((r) => r == ConnectivityResult.none);
    if (mounted && offline != _isOffline) {
      setState(() => _isOffline = offline);
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ArabicContentHelper.isArabic;
    return Column(
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          child: _isOffline
              ? Container(
                  width: double.infinity,
                  color: AppColors.ink,
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.wifi_off_rounded,
                            size: 14,
                            color: Colors.amberAccent,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              isAr
                                  ? 'وضع عدم الاتصال · عرض البيانات المحفوظة'
                                  : 'Mode hors-ligne · Affichage des données en cache',
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.sans(
                                size: 11.5,
                                weight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
        Expanded(child: widget.child),
      ],
    );
  }
}

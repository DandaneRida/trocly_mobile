import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'skeleton_loader.dart';

/// Optimisation des URLs Cloudinary : redimensionnement serveur,
/// qualité automatique et format moderne (WebP/AVIF) selon l'appareil.
class CloudinaryUrl {
  CloudinaryUrl._();

  static String optimized(String url, {int? width}) {
    if (url.isEmpty || !url.contains('res.cloudinary.com')) return url;
    const marker = '/upload/';
    final idx = url.indexOf(marker);
    if (idx < 0) return url;
    final after = url.substring(idx + marker.length);
    if (RegExp(r'^(w_|h_|c_|q_|f_|t_)').hasMatch(after)) return url;
    final parts = <String>[
      if (width != null && width > 0) 'w_$width',
      if (width != null && width > 0) 'c_limit',
      'q_auto',
      'f_auto',
    ];
    return '${url.substring(0, idx + marker.length)}${parts.join(',')}/$after';
  }

  static String thumb(String url) => optimized(url, width: 400);
  static String full(String url) => optimized(url, width: 1200);
}

/// Image réseau Trocly : cache disque + mémoire, URL Cloudinary optimisée,
/// shimmer pendant le chargement, placeholder élégant en cas d'erreur et
/// `Hero` optionnel pour les transitions Feed → Détail.
class TroclyImage extends StatelessWidget {
  final String? url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius borderRadius;
  final int? targetWidth;
  final String? heroTag;
  final String? semanticLabel;

  const TroclyImage({
    Key? key,
    required this.url,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius = BorderRadius.zero,
    this.targetWidth = 400,
    this.heroTag,
    this.semanticLabel,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final raw = url ?? '';
    Widget child;
    if (raw.isEmpty) {
      child = _placeholder(context);
    } else {
      final optimized = CloudinaryUrl.optimized(raw, width: targetWidth);
      final dpr = MediaQuery.maybeOf(context)?.devicePixelRatio ?? 2.0;
      final memW = (width != null && width!.isFinite)
          ? (width! * dpr).round()
          : (targetWidth != null ? (targetWidth! * 1.5).round() : null);
      child = CachedNetworkImage(
        imageUrl: optimized,
        fit: fit,
        width: width,
        height: height,
        memCacheWidth: memW,
        fadeInDuration: const Duration(milliseconds: 220),
        placeholder: (_, __) => ShimmerBox(
          width: width,
          height: height ?? double.infinity,
          borderRadius: 0,
        ),
        errorWidget: (_, __, ___) => _placeholder(context),
      );
    }

    child = ClipRRect(borderRadius: borderRadius, child: child);

    if (semanticLabel != null) {
      child = Semantics(image: true, label: semanticLabel, child: child);
    }
    if (heroTag != null) {
      child = Hero(
        tag: heroTag!,
        flightShuttleBuilder: (_, anim, __, ___, toCtx) => toCtx.widget,
        child: child,
      );
    }
    return child;
  }

  Widget _placeholder(BuildContext context) {
    return Container(
      width: width,
      height: height,
      color: AppColors.isDark(context)
          ? const Color(0xFF2A2522)
          : AppColors.imagePlaceholder,
      alignment: Alignment.center,
      child: Icon(
        Icons.photo_outlined,
        color: AppColors.subTextOf(context),
        size: 26,
      ),
    );
  }
}

String listingHeroTag(String listingId, {String source = 'feed'}) =>
    'listing-photo-$source-$listingId';

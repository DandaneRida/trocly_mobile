import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Phase 1.4 — Skeleton Loaders animés (shimmer doux crème/sable)
class ShimmerBox extends StatefulWidget {
  final double? width;
  final double height;
  final double borderRadius;

  const ShimmerBox({
    Key? key,
    this.width,
    required this.height,
    this.borderRadius = 18,
  }) : super(key: key);

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final baseColor = isDark ? const Color(0xFF2B2623) : AppColors.bubble;
    final highlightColor = isDark ? const Color(0xFF3A332F) : AppColors.surface;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: Color.lerp(
              baseColor,
              highlightColor,
              _ctrl.value,
            ),
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
        );
      },
    );
  }
}

class ListingGridSkeleton extends StatelessWidget {
  final int count;
  const ListingGridSkeleton({Key? key, this.count = 4}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.68,
        crossAxisSpacing: 14,
        mainAxisSpacing: 20,
      ),
      itemCount: count,
      itemBuilder: (_, __) => const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: ShimmerBox(height: 160, borderRadius: 20)),
          SizedBox(height: 12),
          ShimmerBox(width: 120, height: 14, borderRadius: 8),
          SizedBox(height: 6),
          ShimmerBox(width: 90, height: 11, borderRadius: 8),
        ],
      ),
    );
  }
}

/// Skeleton pour la boîte de réception / listes de conversations.
class InboxListSkeleton extends StatelessWidget {
  final int count;
  const InboxListSkeleton({Key? key, this.count = 5}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      itemCount: count,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, __) => const Row(
        children: [
          ShimmerBox(width: 52, height: 52, borderRadius: 26),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerBox(width: 150, height: 14, borderRadius: 7),
                SizedBox(height: 8),
                ShimmerBox(width: 220, height: 11, borderRadius: 6),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Skeleton pour la page détail d'une annonce.
class ListingDetailSkeleton extends StatelessWidget {
  const ListingDetailSkeleton({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerBox(height: 280, borderRadius: 24),
          SizedBox(height: 18),
          ShimmerBox(width: 240, height: 22, borderRadius: 10),
          SizedBox(height: 10),
          ShimmerBox(width: 160, height: 14, borderRadius: 8),
          SizedBox(height: 20),
          ShimmerBox(height: 90, borderRadius: 18),
        ],
      ),
    );
  }
}

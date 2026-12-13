import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../controllers/listings_controller.dart';
import '../../../../core/i18n/app_translations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/state_page.dart';
import '../../../../core/widgets/trocly_bottom_nav.dart';
import '../../../../core/widgets/trocly_brand_header.dart';
import '../../../../core/widgets/trocly_image.dart';

class MyListingsScreen extends StatefulWidget {
  const MyListingsScreen({Key? key}) : super(key: key);

  @override
  State<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends State<MyListingsScreen>
    with SingleTickerProviderStateMixin {
  final ListingsController _listingsController = Get.find<ListingsController>();
  late TabController _tabController;

  final List<String> _statuses = [
    'pending_review',
    'active',
    'rejected',
    'archived',
    'exchanged',
  ];
  String? _publishedBannerText;

  @override
  void initState() {
    super.initState();
    int initialTab = 1; // default to Active tab
    if (Get.arguments is Map && (Get.arguments as Map)['justPublished'] == true) {
      final args = Get.arguments as Map;
      final isEdited = args['isEdited'] == true;
      _publishedBannerText = isEdited
          ? 'updated_banner'.tr
          : 'pending_review_banner'.tr;
      if (!isEdited) {
        initialTab = 0; // open directly on En attente de validation tab!
      }
    }
    _tabController =
        TabController(length: _statuses.length, vsync: this, initialIndex: initialTab);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        _listingsController.fetchMyListings(status: _statuses[_tabController.index]);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _listingsController.fetchMyListings(status: _statuses[initialTab]);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Color _statusBg(String s) {
    switch (s) {
      case 'active':
        return AppColors.successLight;
      case 'pending_review':
        return const Color(0xFFFFF4DE);
      case 'rejected':
        return const Color(0xFFFDECEC);
      default:
        return AppColors.bubble;
    }
  }

  Color _statusFg(String s) {
    switch (s) {
      case 'active':
        return AppColors.success;
      case 'pending_review':
        return const Color(0xFFB45309);
      case 'rejected':
        return AppColors.error;
      default:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgOf(context),
      bottomNavigationBar: const TroclyBottomNav(currentIndex: 2),
      appBar: AppBar(
        title: TroclyAppBarTitle(pageTitle: 'my_listings'.tr),
        actions: [
          TextButton.icon(
            onPressed: () async {
              final res = await Get.toNamed('/publish');
              if (res == true) {
                _listingsController.fetchMyListings(
                    status: _statuses[_tabController.index]);
              }
            },
            icon: const Icon(Icons.add_rounded, size: 18, color: AppColors.accent),
            label: Text(
              'nav_publish'.tr,
              style: AppTypography.sans(
                size: 13,
                weight: FontWeight.w600,
                color: AppColors.accent,
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(44),
          child: Container(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.line)),
            ),
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              indicatorColor: AppColors.accent,
              indicatorWeight: 2.5,
              labelColor: AppColors.accent,
              unselectedLabelColor: AppColors.textSecondary,
              labelStyle: AppTypography.sans(size: 13, weight: FontWeight.w700),
              unselectedLabelStyle:
                  AppTypography.sans(size: 13, weight: FontWeight.w500),
              dividerColor: Colors.transparent,
              tabs: [
                Tab(text: 'tab_pending_review'.tr),
                Tab(text: 'tab_active'.tr),
                Tab(text: 'tab_rejected'.tr),
                Tab(text: 'tab_archived'.tr),
                Tab(text: 'tab_exchanged'.tr),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          if (_publishedBannerText != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(20, 14, 20, 4),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.accentLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.accent.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.hourglass_top_rounded,
                      size: 18, color: AppColors.accent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _publishedBannerText!,
                      style: AppTypography.sans(
                        size: 12.5,
                        weight: FontWeight.w600,
                        color: AppColors.inkOf(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: _statuses.map(_buildListingsList).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListingsList(String statusFilter) {
    return Obx(() {
      if (_listingsController.isMyListingsLoading.value) {
        return Builder(
          builder: (ctx) => Center(
            child: CircularProgressIndicator(
              color: AppColors.inkOf(ctx),
              strokeWidth: 2,
            ),
          ),
        );
      }

      final list = _listingsController.myListings;
      if (list.isEmpty) {
        return StatePage(
          type: StatePageType.emptyResults,
          customTitle: 'no_listing_in_tab'.tr,
          customMessage: 'no_listings_sub'.tr,
          actionLabel:
              (statusFilter == 'active' || statusFilter == 'pending_review')
                  ? 'publish_item'.tr
                  : null,
          onAction:
              (statusFilter == 'active' || statusFilter == 'pending_review')
                  ? () async {
                      final res = await Get.toNamed('/publish');
                      if (res == true) {
                        _listingsController.fetchMyListings(status: statusFilter);
                      }
                    }
                  : null,
        );
      }

      return Builder(
        builder: (ctx) => RefreshIndicator(
          onRefresh: () =>
              _listingsController.fetchMyListings(status: statusFilter),
          color: AppColors.inkOf(ctx),
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          itemCount: list.length,
          separatorBuilder: (_, __) => const Divider(),
          itemBuilder: (ctx, idx) {
            final item = list[idx];
            return InkWell(
              onTap: () => Get.toNamed('/listing/${item.id}', arguments: item),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 62,
                        height: 62,
                        color: AppColors.imagePlaceholder,
                        child: item.photos.isNotEmpty
                            ? TroclyImage(
                                url: item.photos.first,
                                fit: BoxFit.cover,
                              )
                            : const Icon(Icons.photo_outlined,
                                color: AppColors.textHint),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.localizedTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.sans(
                                size: 14, weight: FontWeight.w600),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${item.localizedCategory} · ${item.localizedCity}',
                            style: AppTypography.sans(
                                size: 12, color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: _statusBg(item.status),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              ArabicContentHelper.translateStatus(item.status),
                              style: AppTypography.sans(
                                size: 11,
                                weight: FontWeight.w600,
                                color: _statusFg(item.status),
                              ),
                            ),
                          ),
                          if (item.status == 'rejected' &&
                              item.rejectionReason != null &&
                              item.rejectionReason!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              '${'rejection_reason_prefix'.tr} ${item.rejectionReason}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.sans(
                                size: 11,
                                color: AppColors.error,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      icon: Icon(Icons.more_horiz_rounded,
                          color: AppColors.subTextOf(ctx)),
                      color: AppColors.surfaceOf(ctx),
                      onSelected: (val) async {
                        if (val == 'edit') {
                          await Get.toNamed('/publish', arguments: item);
                          _listingsController.fetchMyListings(
                              status: statusFilter);
                        } else if (val == 'archive') {
                          final ok = await _listingsController
                              .changeListingStatus(item.id, 'archived');
                          if (ok) {
                            _listingsController.fetchMyListings(
                                status: statusFilter);
                          }
                        } else if (val == 'delete') {
                          final confirmed = await Get.dialog<bool>(
                            AlertDialog(
                              backgroundColor: AppColors.bgOf(ctx),
                              title: Text('delete'.tr,
                                  style: AppTypography.serif(size: 20)),
                              content: Text(
                                item.localizedTitle,
                                style: AppTypography.sans(
                                    size: 13.5, color: AppColors.subTextOf(ctx)),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Get.back(result: false),
                                  child: Text('cancel'.tr,
                                      style: AppTypography.sans(
                                          color: AppColors.textSecondary)),
                                ),
                                TextButton(
                                  onPressed: () => Get.back(result: true),
                                  child: Text(
                                    'delete'.tr,
                                    style: AppTypography.sans(
                                        color: AppColors.error,
                                        weight: FontWeight.w600),
                                  ),
                                ),
                              ],
                            ),
                          );
                          if (confirmed == true) {
                            final ok = await _listingsController
                                .deleteListing(item.id);
                            if (ok) {
                              _listingsController.fetchMyListings(
                                  status: statusFilter);
                            }
                          }
                        }
                      },
                      itemBuilder: (context) => [
                        if (item.status != 'exchanged')
                          PopupMenuItem(value: 'edit', child: Text('edit'.tr)),
                        if (item.status == 'active')
                          PopupMenuItem(
                              value: 'archive',
                              child: Text('tab_archived'.tr)),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text('delete'.tr,
                              style: const TextStyle(color: AppColors.error)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        ),
      );
    });
  }
}

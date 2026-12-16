import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'auth_controller.dart';
import '../core/constants/api_constants.dart';
import '../core/i18n/app_translations.dart';

String get apiUrl => ApiConstants.baseUrl;

// Model City
class CityModel {
  final int id;
  final String name;

  CityModel({required this.id, required this.name});

  String get localizedName => ArabicContentHelper.translateCity(name);

  factory CityModel.fromJson(Map<String, dynamic> json) {
    return CityModel(
      id: json['id'] is int ? json['id'] : int.parse(json['id'].toString()),
      name: json['name'] ?? '',
    );
  }
}

// Model Listing
class ListingModel {
  String id;
  String title;
  String? titleAr;
  String description;
  String? descriptionAr;
  List<String> wishesAr;
  String category;
  String condition;
  double estimatedValue;
  String city;
  int? cityId;
  List<String> photos;
  String status;
  String? rejectionReason;
  String userId;
  String? userName;
  Map<String, dynamic> attributes;
  int? matchScore;
  String? matchReason;

  ListingModel({
    required this.id,
    required this.title,
    this.titleAr,
    required this.description,
    this.descriptionAr,
    this.wishesAr = const [],
    required this.category,
    required this.condition,
    required this.estimatedValue,
    required this.city,
    this.cityId,
    required this.photos,
    required this.status,
    this.rejectionReason,
    required this.userId,
    this.userName,
    this.attributes = const {},
    this.matchScore,
    this.matchReason,
  });

  List<String> get wishes {
    final w = attributes['wishes'];
    if (w is List) {
      return w.map((e) => e.toString()).where((s) => s.trim().isNotEmpty).toList();
    }
    return const [];
  }

  String? get neighborhood {
    final n = attributes['neighborhood'];
    final s = n?.toString().trim();
    return (s != null && s.isNotEmpty) ? s : null;
  }

  String? get gender {
    final g = attributes['gender']?.toString().trim().toLowerCase();
    return (g != null && g.isNotEmpty) ? g : null;
  }

  String? get size {
    final s = attributes['size']?.toString().trim().toUpperCase();
    return (s != null && s.isNotEmpty) ? s : null;
  }

  String? get campus {
    final c = attributes['campus']?.toString().trim();
    return (c != null && c.isNotEmpty) ? c : null;
  }

  String? get localizedGender {
    final g = gender;
    if (g == null) return null;
    final isAr = ArabicContentHelper.isArabic;
    switch (g) {
      case 'femme':
        return isAr ? 'نساء' : 'Femme';
      case 'homme':
        return isAr ? 'رجال' : 'Homme';
      case 'enfant':
        return isAr ? 'أطفال' : 'Enfant';
      case 'unisexe':
        return isAr ? 'للجنسين' : 'Unisexe';
      default:
        return g;
    }
  }

  String? get fashionBadge {
    final parts = <String>[
      if (localizedGender != null) localizedGender!,
      if (size != null) size!,
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  double? get lat {
    final v = attributes['lat'];
    return v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '');
  }

  double? get lng {
    final v = attributes['lng'];
    return v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '');
  }

  String get localizedTitle {
    if (ArabicContentHelper.isArabic &&
        titleAr != null &&
        titleAr!.trim().isNotEmpty) {
      return titleAr!.trim();
    }
    return title;
  }

  String get localizedDescription {
    if (ArabicContentHelper.isArabic &&
        descriptionAr != null &&
        descriptionAr!.trim().isNotEmpty) {
      return descriptionAr!.trim();
    }
    return description;
  }

  List<String> get localizedWishes {
    if (ArabicContentHelper.isArabic && wishesAr.isNotEmpty) {
      return wishesAr;
    }
    return wishes;
  }

  String get wishSummary => wishes.isNotEmpty ? wishes.join(', ') : 'Ouvert aux propositions';

  String get localizedWishSummary {
    final list = localizedWishes;
    if (list.isNotEmpty) return list.join('، ');
    return ArabicContentHelper.isArabic ? 'مفتوح للمقايضة' : 'Ouvert aux propositions';
  }

  String get localizedCity => ArabicContentHelper.translateCity(city);
  String get localizedCategory => ArabicContentHelper.translateCategory(category);
  String get localizedCondition => ArabicContentHelper.translateCondition(condition);

  factory ListingModel.fromJson(Map<String, dynamic> json) {
    final rawPhotos = List<String>.from(json['photos'] ?? []);
    final fullPhotos = rawPhotos.map((url) {
      if (url.startsWith('http://') || url.startsWith('https://')) {
        return url;
      }
      return '$apiUrl$url';
    }).toList();

    final rawAttrs = json['attributes'];
    final parsedAttrs = rawAttrs is Map
        ? Map<String, dynamic>.from(rawAttrs)
        : <String, dynamic>{};

    final rawWishesAr = json['wishesAr'] ?? json['wishes_ar'];
    final parsedWishesAr = rawWishesAr is List
        ? rawWishesAr.map((e) => e.toString()).where((s) => s.trim().isNotEmpty).toList()
        : <String>[];

    return ListingModel(
      id: json['id']?.toString() ?? '',
      title: json['title'] ?? '',
      titleAr: (json['titleAr'] ?? json['title_ar'])?.toString(),
      description: json['description'] ?? '',
      descriptionAr: (json['descriptionAr'] ?? json['description_ar'])?.toString(),
      wishesAr: parsedWishesAr,
      category: json['category'] ?? '',
      condition: json['condition'] ?? '',
      estimatedValue: json['estimatedValue'] != null
          ? double.tryParse(json['estimatedValue'].toString()) ?? 0.0
          : 0.0,
      city: json['city'] is Map
          ? (json['city']['name']?.toString() ?? 'Inconnue')
          : (json['city']?.toString() ?? 'Inconnue'),
      cityId: json['city'] is Map && json['city']['id'] is int
          ? json['city']['id'] as int
          : (json['cityId'] is int ? json['cityId'] as int : null),
      photos: fullPhotos,
      status: json['status'] ?? 'active',
      rejectionReason: (json['rejectionReason'] ?? json['rejection_reason'])?.toString(),
      userId: json['user']?['id']?.toString() ?? '',
      userName: json['user']?['displayName'],
      attributes: parsedAttrs,
      matchScore: json['matchScore'] is int ? json['matchScore'] : null,
      matchReason: json['matchReason']?.toString(),
    );
  }
}

class ListingsController extends GetxController {
  var listings = <ListingModel>[].obs;
  var myListings = <ListingModel>[].obs;
  var smartMatches = <ListingModel>[].obs;
  var isLoading = false.obs;
  var isLoadingMore = false.obs;
  var isMyListingsLoading = false.obs;
  var currentPage = 1.obs;
  var hasMore = true.obs;

  var selectedCity = 'Meknès'.obs;
  var selectedCityId = Rxn<int>(1);
  var selectedCategory = ''.obs;
  var selectedGenderFilter = ''.obs;
  var selectedSizeFilter = ''.obs;
  var campusOnlyFilter = false.obs;
  var recent24hOnlyFilter = false.obs;

  List<ListingModel> get visibleFeedListings {
    final gFilter = selectedGenderFilter.value.trim().toLowerCase();
    final sFilter = selectedSizeFilter.value.trim().toUpperCase();
    final campusOnly = campusOnlyFilter.value;

    if (gFilter.isEmpty && sFilter.isEmpty && !campusOnly) {
      return listings;
    }

    return listings.where((item) {
      if (gFilter.isNotEmpty) {
        final itemG = item.gender ?? '';
        final titleLow = item.title.toLowerCase();
        final matchesG = itemG == gFilter ||
            itemG == 'unisexe' ||
            (itemG.isEmpty && titleLow.contains(gFilter));
        if (!matchesG) return false;
      }
      if (sFilter.isNotEmpty) {
        final itemS = item.size ?? '';
        if (itemS != sFilter) return false;
      }
      if (campusOnly) {
        final hasCampus = (item.campus != null && item.campus!.isNotEmpty) ||
            (item.neighborhood != null &&
                RegExp(r'ensam|umi|usmba|um5|uh2|uca|encg|ensa|fst|campus|fac',
                        caseSensitive: false)
                    .hasMatch(item.neighborhood!));
        if (!hasCampus) return false;
      }
      return true;
    }).toList();
  }

  void clearSubFilters() {
    selectedGenderFilter.value = '';
    selectedSizeFilter.value = '';
    campusOnlyFilter.value = false;
    recent24hOnlyFilter.value = false;
  }
  var categories = <String>[].obs;
  var conditions = <String>[].obs;
  var cities = <CityModel>[].obs;
  var errorMessage = ''.obs;
  final isShowingCachedFeed = false.obs;

  final client = http.Client();

  Map<String, String> _getAuthHeaders() {
    final authController = Get.find<AuthController>();
    final token = authController.authToken.value;
    final headers = <String, String>{
      'Content-Type': 'application/json',
    };
    if (token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  @override
  void onInit() {
    super.onInit();
    _restoreCachedFeed();
    fetchCities();
    fetchCategories();
    fetchConditions();
    fetchListings();
  }

  /// Upload une photo sélectionnée sur le backend
  Future<String?> uploadImage(XFile file) async {
    try {
      final authController = Get.find<AuthController>();
      final uri = Uri.parse('$apiUrl/upload/image');
      final request = http.MultipartRequest('POST', uri);

      if (authController.authToken.value.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer ${authController.authToken.value}';
      }

      final bytes = await file.readAsBytes();
      final name = file.name.isNotEmpty ? file.name : 'photo.jpg';

      // Détecter le MediaType approprié
      MediaType contentType = MediaType('image', 'jpeg');
      if (name.toLowerCase().endsWith('.png')) {
        contentType = MediaType('image', 'png');
      } else if (name.toLowerCase().endsWith('.webp')) {
        contentType = MediaType('image', 'webp');
      }

      final multipartFile = http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: name,
        contentType: contentType,
      );
      request.files.add(multipartFile);

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final relativeUrl = data['data']?['url'];
        if (relativeUrl != null) {
          return relativeUrl.toString();
        }
      } else {
        debugPrint('Upload failed with status: ${response.statusCode}, body: ${response.body}');
        String readable = 'Erreur serveur (${response.statusCode})';
        try {
          final err = jsonDecode(response.body);
          if (err is Map) {
            final isAr = ArabicContentHelper.isArabic;
            readable = (isAr && err['messageAr'] != null && err['messageAr'].toString().isNotEmpty)
                ? err['messageAr'].toString()
                : (err['message']?.toString() ?? readable);
          }
        } catch (_) {}
        errorMessage.value = readable;
        Get.snackbar(
          ArabicContentHelper.isArabic ? 'تم رفض الصورة' : 'Image refusée (Modération IA)',
          readable,
          backgroundColor: Colors.red.shade700,
          colorText: Colors.white,
          duration: const Duration(seconds: 5),
        );
      }
    } catch (e) {
      debugPrint('Error uploadImage: $e');
      errorMessage.value = 'Erreur réseau: $e';
    }
    return null;
  }

  /// Récupération dynamique des villes (Story B5)
  Future<void> fetchCities() async {
    try {
      final response = await client.get(Uri.parse('$apiUrl/cities'));
      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        cities.value = data.map((c) => CityModel.fromJson(c)).toList();
        if (cities.isNotEmpty) {
          final found = cities.firstWhereOrNull((c) => c.name == selectedCity.value);
          if (found != null) {
            selectedCityId.value = found.id;
          } else {
            selectedCity.value = cities.first.name;
            selectedCityId.value = cities.first.id;
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching cities: $e');
    }
  }

  /// Récupération des catégories
  Future<void> fetchCategories() async {
    try {
      final response = await client.get(Uri.parse('$apiUrl/listings/meta/categories'));
      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        categories.value = List<String>.from(data);
      }
    } catch (e) {
      debugPrint('Error fetching categories: $e');
    }
  }

  /// Récupération des conditions
  Future<void> fetchConditions() async {
    try {
      final response = await client.get(Uri.parse('$apiUrl/listings/meta/conditions'));
      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        conditions.value = List<String>.from(data);
      }
    } catch (e) {
      debugPrint('Error fetching conditions: $e');
    }
  }

  /// Story A1 / B4 - Récupération filtrée du feed
  Future<void> fetchListings({
    int? cityId,
    bool allCities = false,
    String? category,
    String? condition,
    double? minValue,
    double? maxValue,
    String? search,
    int page = 1,
    int limit = 20,
  }) async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      final queryParams = <String, String>{
        'page': page.toString(),
        'limit': limit.toString(),
      };

      if (!allCities) {
        final effectiveCityId = cityId ?? selectedCityId.value;
        if (effectiveCityId != null) {
          queryParams['cityId'] = effectiveCityId.toString();
        }
      }

      final effectiveCategory = category ?? (selectedCategory.value.isNotEmpty ? selectedCategory.value : null);
      if (effectiveCategory != null && effectiveCategory.isNotEmpty && effectiveCategory != 'Tous') {
        queryParams['category'] = effectiveCategory;
      }

      if (condition != null && condition.isNotEmpty) queryParams['condition'] = condition;
      if (minValue != null) queryParams['minValue'] = minValue.toString();
      if (maxValue != null) queryParams['maxValue'] = maxValue.toString();
      if (search != null && search.isNotEmpty) queryParams['search'] = search;

      final uri = Uri.parse('$apiUrl/listings').replace(queryParameters: queryParams);
      final response = await client.get(uri);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final listingsData = (data['listings'] as List?) ?? [];
        final parsed = listingsData
            .map((l) => ListingModel.fromJson(l))
            .where((l) => !blockedUserIds.contains(l.userId))
            .toList();
        if (page == 1) {
          listings.value = parsed;
          isShowingCachedFeed.value = false;
          if (search == null && condition == null && (category == null || category == 'Tous')) {
            try {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('trocly_cached_feed', jsonEncode(listingsData.take(20).toList()));
            } catch (_) {}
          }
        } else {
          final existingIds = listings.map((e) => e.id).toSet();
          listings.addAll(parsed.where((p) => !existingIds.contains(p.id)));
        }
        currentPage.value = page;
        hasMore.value = parsed.length >= limit;
      } else {
        errorMessage.value = 'Échec du chargement des annonces';
      }
    } catch (e) {
      errorMessage.value = 'Erreur réseau: $e';
      if (page == 1 && listings.isEmpty) {
        await _restoreCachedFeed();
      }
    } finally {
      isLoading.value = false;
    }
  }

  final blockedUserIds = <String>{}.obs;
  final blockedUsers = <Map<String, dynamic>>[].obs;

  Future<void> _restoreCachedFeed() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('trocly_cached_feed');
      if (raw != null && raw.isNotEmpty) {
        final List decoded = jsonDecode(raw);
        final restored = decoded
            .whereType<Map>()
            .map((e) => ListingModel.fromJson(Map<String, dynamic>.from(e)))
            .where((l) => !blockedUserIds.contains(l.userId))
            .toList();
        if (restored.isNotEmpty) {
          listings.value = restored;
          isShowingCachedFeed.value = true;
        }
      }
    } catch (_) {}
  }

  Future<Map<String, dynamic>?> aiSuggestFromTitle(
    String title, {
    String? category,
  }) async {
    try {
      final resp = await client.post(
        Uri.parse('$apiUrl/listings/ai-suggest'),
        headers: _getAuthHeaders(),
        body: jsonEncode({
          'title': title.trim(),
          if (category != null && category.isNotEmpty) 'category': category,
        }),
      );
      if (resp.statusCode == 200 || resp.statusCode == 201) {
        return Map<String, dynamic>.from(jsonDecode(resp.body));
      }
    } catch (e) {
      debugPrint('aiSuggestFromTitle error: $e');
    }
    return null;
  }

  Future<List<ListingModel>> fetchSimilarListings(String listingId) async {
    try {
      final resp = await client.get(
        Uri.parse('$apiUrl/listings/$listingId/similar?limit=6'),
      );
      if (resp.statusCode == 200) {
        final List data = jsonDecode(resp.body);
        return data
            .whereType<Map>()
            .map((e) => ListingModel.fromJson(Map<String, dynamic>.from(e)))
            .where((l) => !blockedUserIds.contains(l.userId))
            .toList();
      }
    } catch (e) {
      debugPrint('fetchSimilarListings error: $e');
    }
    return const [];
  }

  Future<void> fetchBlockedUsers() async {
    final auth = Get.find<AuthController>();
    if (auth.authToken.value.isEmpty) {
      blockedUserIds.clear();
      blockedUsers.clear();
      return;
    }
    try {
      final resp = await client.get(
        Uri.parse('$apiUrl/users/me/blocked'),
        headers: _getAuthHeaders(),
      );
      if (resp.statusCode == 200) {
        final List data = jsonDecode(resp.body);
        final list = data
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        blockedUsers.value = list;
        blockedUserIds.assignAll(
          list.map((e) => (e['id'] ?? '').toString()).where((id) => id.isNotEmpty),
        );
        listings.removeWhere((l) => blockedUserIds.contains(l.userId));
      }
    } catch (e) {
      debugPrint('fetchBlockedUsers error: $e');
    }
  }

  Future<bool> blockUser(String targetUserId, {String? displayName}) async {
    try {
      final resp = await client.post(
        Uri.parse('$apiUrl/users/$targetUserId/block'),
        headers: _getAuthHeaders(),
      );
      if (resp.statusCode == 200 || resp.statusCode == 201) {
        blockedUserIds.add(targetUserId);
        listings.removeWhere((l) => l.userId == targetUserId);
        await fetchBlockedUsers();
        return true;
      }
    } catch (e) {
      debugPrint('blockUser error: $e');
    }
    return false;
  }

  Future<bool> unblockUser(String targetUserId) async {
    try {
      final resp = await client.delete(
        Uri.parse('$apiUrl/users/$targetUserId/block'),
        headers: _getAuthHeaders(),
      );
      if (resp.statusCode == 200 || resp.statusCode == 204) {
        blockedUserIds.remove(targetUserId);
        blockedUsers.removeWhere((u) => u['id']?.toString() == targetUserId);
        return true;
      }
    } catch (e) {
      debugPrint('unblockUser error: $e');
    }
    return false;
  }

  /// Phase 3.2 - Pagination infinie
  Future<void> fetchMoreListings() async {
    if (isLoading.value || isLoadingMore.value || !hasMore.value) return;
    isLoadingMore.value = true;
    try {
      await fetchListings(page: currentPage.value + 1, limit: 20);
    } finally {
      isLoadingMore.value = false;
    }
  }

  /// Phase 2.1 - Smart Matching (« Double Coïncidence des Besoins »)
  Future<void> fetchSmartMatches() async {
    final auth = Get.find<AuthController>();
    if (auth.authToken.value.isEmpty) {
      smartMatches.clear();
      return;
    }
    try {
      final resp = await client.get(
        Uri.parse('$apiUrl/listings/matches?limit=8'),
        headers: _getAuthHeaders(),
      );
      if (resp.statusCode == 200) {
        final List data = jsonDecode(resp.body);
        smartMatches.value = data.map((e) => ListingModel.fromJson(e)).toList();
      }
    } catch (e) {
      debugPrint('fetchSmartMatches warning: $e');
    }
  }

  /// Story B5 - Changer de ville
  void changeCity(String cityName) {
    if (cityName == 'Toutes les villes' ||
        cityName == 'كل المدن' ||
        cityName == 'all') {
      selectedCity.value = 'Toutes les villes';
      selectedCityId.value = null;
      fetchListings(cityId: null);
      return;
    }
    selectedCity.value = cityName;
    final found = cities.firstWhereOrNull((c) => c.name == cityName);
    if (found != null) {
      selectedCityId.value = found.id;
    }
    fetchListings(cityId: selectedCityId.value);
  }

  void filterByCity(String cityName) => changeCity(cityName);

  /// Filtrer par catégorie
  void filterByCategory(String cat) {
    selectedCategory.value = cat;
    fetchListings(
      cityId: selectedCityId.value,
      category: (cat.isEmpty || cat == 'Tous') ? null : cat,
    );
  }

  /// Recherche par mot clé
  Future<void> searchListings(String keyword) async {
    await fetchListings(
      cityId: selectedCityId.value,
      search: keyword.trim().isEmpty ? null : keyword.trim(),
    );
  }

  /// Story B1 & B2 - Publier une annonce
  Future<bool> createListing({
    required String title,
    required String description,
    required String category,
    required String condition,
    required double estimatedValue,
    required int cityId,
    List<String> photos = const [],
    Map<String, dynamic> attributes = const {},
  }) async {
    isLoading.value = true;

    try {
      final headers = _getAuthHeaders();
      final response = await client.post(
        Uri.parse('$apiUrl/listings'),
        headers: headers,
        body: jsonEncode({
          'title': title,
          'description': description,
          'category': category,
          'condition': condition,
          'estimatedValue': estimatedValue,
          'cityId': cityId,
          'photos': photos,
          'attributes': attributes,
        }),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        errorMessage.value = '';
        await fetchListings();
        await fetchMyListings(status: 'active');
        return true;
      } else if (response.statusCode == 409) {
        final err = jsonDecode(response.body);
        errorMessage.value = err['message']?.toString() ??
            'Annonce similaire détectée : vous possédez déjà une annonce active identique.';
        return false;
      } else {
        String readable = ArabicContentHelper.isArabic
            ? 'تعذّر نشر الإعلان'
            : 'Impossible de publier l\'annonce';
        try {
          final err = jsonDecode(response.body);
          if (err is Map) {
            final isAr = ArabicContentHelper.isArabic;
            readable = (isAr && err['messageAr'] != null && err['messageAr'].toString().isNotEmpty)
                ? err['messageAr'].toString()
                : (err['message']?.toString() ?? readable);
          }
        } catch (_) {}
        errorMessage.value = readable;
        Get.snackbar(
          ArabicContentHelper.isArabic ? 'تم حظر الإعلان' : 'Publication bloquée',
          errorMessage.value,
          backgroundColor: Colors.red.shade700,
          colorText: Colors.white,
          duration: const Duration(seconds: 5),
        );
        return false;
      }
    } catch (e) {
      Get.snackbar(
        ArabicContentHelper.msg('Erreur réseau', 'خطأ في الشبكة'),
        e.toString(),
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  /// Story B3 - Récupérer mes propres annonces avec filtre de statut
  Future<void> fetchMyListings({String? status}) async {
    isMyListingsLoading.value = true;
    try {
      final headers = _getAuthHeaders();
      var url = '$apiUrl/listings/user/my-listings';
      if (status != null && status.isNotEmpty) {
        url += '?status=$status';
      }
      final response = await client.get(Uri.parse(url), headers: headers);
      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        myListings.value = data.map((l) => ListingModel.fromJson(l)).toList();
      } else {
        myListings.clear();
      }
    } catch (e) {
      debugPrint('Error fetchMyListings: $e');
    } finally {
      isMyListingsLoading.value = false;
    }
  }

  /// Story B3 - Changer le statut d'une annonce (archiver / réactiver)
  Future<bool> changeListingStatus(String listingId, String newStatus) async {
    try {
      final headers = _getAuthHeaders();
      final response = await client.patch(
        Uri.parse('$apiUrl/listings/$listingId/status'),
        headers: headers,
        body: jsonEncode({'status': newStatus}),
      );

      if (response.statusCode == 200) {
        Get.snackbar(
          ArabicContentHelper.msg('Succès', 'تم بنجاح'),
          ArabicContentHelper.msg(
            'Statut de l\'annonce mis à jour ($newStatus)',
            'تم تحديث حالة الإعلان ($newStatus)',
          ),
        );
        await fetchMyListings();
        await fetchListings();
        return true;
      } else {
        final err = jsonDecode(response.body);
        Get.snackbar(
          'error'.tr,
          err['message']?.toString() ??
              ArabicContentHelper.msg('Action impossible', 'تعذر تنفيذ العملية'),
        );
        return false;
      }
    } catch (e) {
      Get.snackbar(
        ArabicContentHelper.msg('Erreur réseau', 'خطأ في الشبكة'),
        e.toString(),
      );
      return false;
    }
  }

  /// Story B3 - Modifier une annonce (titre, description, photos, catégorie, état, ville, souhaits)
  Future<bool> updateListing({
    required String listingId,
    required String title,
    required String description,
    required String category,
    required String condition,
    required String city,
    required List<String> photos,
    required Map<String, dynamic> attributes,
    required List<String> wishes,
  }) async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      int cityId = 1;
      final found = cities.firstWhereOrNull((c) => c.name == city);
      if (found != null) {
        cityId = found.id;
      }

      final combinedAttributes = Map<String, dynamic>.from(attributes);
      if (wishes.isNotEmpty) {
        combinedAttributes['wishes'] = wishes;
      }

      final headers = _getAuthHeaders();
      final response = await client.patch(
        Uri.parse('$apiUrl/listings/$listingId'),
        headers: headers,
        body: jsonEncode({
          'title': title,
          'description': description,
          'category': category,
          'condition': condition,
          'cityId': cityId,
          'photos': photos,
          'attributes': combinedAttributes,
        }),
      );

      if (response.statusCode == 200) {
        await fetchListings();
        await fetchMyListings();
        return true;
      } else {
        final err = jsonDecode(response.body);
        errorMessage.value = err['message']?.toString() ??
            ArabicContentHelper.msg(
              'Modification impossible',
              'تعذر التعديل',
            );
        Get.snackbar('error'.tr, errorMessage.value);
        return false;
      }
    } catch (e) {
      errorMessage.value = e.toString();
      Get.snackbar(
        ArabicContentHelper.msg('Erreur réseau', 'خطأ في الشبكة'),
        e.toString(),
      );
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  /// Récupérer une annonce par son ID (deep link / retour après connexion)
  Future<ListingModel?> fetchListingById(String listingId) async {
    try {
      final response = await client.get(
        Uri.parse('$apiUrl/listings/$listingId'),
        headers: _getAuthHeaders(),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is Map<String, dynamic>) {
          return ListingModel.fromJson(data);
        }
      }
    } catch (e) {
      debugPrint('Error fetchListingById: $e');
    }
    return null;
  }

  /// AI Photo Autofill (Gemini Vision): returns suggested title/category/condition/description or null
  Future<Map<String, dynamic>?> aiAutofillFromPhoto(
    List<int> bytes, {
    String mimeType = 'image/jpeg',
  }) async {
    errorMessage.value = '';
    try {
      final resp = await client.post(
        Uri.parse('$apiUrl/listings/ai-autofill'),
        headers: _getAuthHeaders(),
        body: jsonEncode({
          'imageBase64': base64Encode(bytes),
          'mimeType': mimeType,
        }),
      );
      final data = resp.body.isNotEmpty ? jsonDecode(resp.body) : {};
      if (resp.statusCode == 200 || resp.statusCode == 201) {
        return Map<String, dynamic>.from(data);
      }
      final isAr = ArabicContentHelper.isArabic;
      errorMessage.value = (isAr && data['messageAr'] != null)
          ? data['messageAr'].toString()
          : (data['message']?.toString() ?? 'Analyse IA impossible');
    } catch (e) {
      errorMessage.value = 'Erreur réseau: $e';
    }
    return null;
  }

  /// Story B3 - Supprimer une annonce
  Future<bool> deleteListing(String listingId) async {
    try {
      final headers = _getAuthHeaders();
      final response = await client.delete(
        Uri.parse('$apiUrl/listings/$listingId'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        Get.snackbar(
          ArabicContentHelper.msg('Succès', 'تم بنجاح'),
          ArabicContentHelper.msg(
            'Annonce supprimée avec succès',
            'تم حذف الإعلان بنجاح',
          ),
        );
        await fetchMyListings();
        await fetchListings();
        return true;
      } else {
        final err = jsonDecode(response.body);
        Get.snackbar(
          'error'.tr,
          err['message']?.toString() ??
              ArabicContentHelper.msg('Suppression impossible', 'تعذر الحذف'),
        );
        return false;
      }
    } catch (e) {
      Get.snackbar(
        ArabicContentHelper.msg('Erreur réseau', 'خطأ في الشبكة'),
        e.toString(),
      );
      return false;
    }
  }

  /// Méthode helper appelée depuis create_listing_screen.dart
  Future<bool> publishListingEnhanced({
    required String title,
    required String description,
    required String category,
    required String condition,
    required double estimatedValue,
    required String city,
    required List<String> photos,
    required Map<String, dynamic> attributes,
    required List<String> wishes,
  }) async {
    int cityId = 1;
    final found = cities.firstWhereOrNull((c) => c.name == city);
    if (found != null) {
      cityId = found.id;
    }

    final combinedAttributes = Map<String, dynamic>.from(attributes);
    if (wishes.isNotEmpty) {
      combinedAttributes['wishes'] = wishes;
    }

    return await createListing(
      title: title,
      description: description,
      category: category,
      condition: condition,
      estimatedValue: estimatedValue,
      cityId: cityId,
      photos: photos,
      attributes: combinedAttributes,
    );
  }
}

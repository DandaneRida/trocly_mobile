import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../controllers/auth_controller.dart';
import '../../../../controllers/listings_controller.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/trocly_bottom_nav.dart';
import '../../../../core/widgets/trocly_brand_header.dart';
import '../../../../core/widgets/trocly_image.dart';

class CreateListingScreen extends StatefulWidget {
  const CreateListingScreen({Key? key}) : super(key: key);

  @override
  State<CreateListingScreen> createState() => _CreateListingScreenState();
}

class _CreateListingScreenState extends State<CreateListingScreen> {
  final ListingsController _listingsController = Get.find<ListingsController>();
  final AuthController _authController = Get.find<AuthController>();
  final ImagePicker _picker = ImagePicker();

  int _step = 1;
  final int _totalSteps = 4;
  bool _isPublishing = false;
  bool _isRestoringDraft = false;
  bool _draftCleared = false;
  String? _duplicateError;
  ListingModel? _editingListing;
  Timer? _draftSaveTimer;
  Future<void> _draftSaveInProgress = Future<void>.value();
  late String _draftStorageKey;

  bool get _isEditing => _editingListing != null;

  // Photos (parallel lists: _uploadedPhotoUrls has URL for every photo; _previewBytes has bytes or null for network photos)
  final List<String> _uploadedPhotoUrls = [];
  final List<Uint8List?> _previewBytes = [];
  bool _isUploadingPhoto = false;
  bool _isAnalyzing = false;

  Future<void> _runAiAutofill() async {
    Uint8List? bytes;
    for (final b in _previewBytes) {
      if (b != null) {
        bytes = b;
        break;
      }
    }
    if (bytes == null) {
      Get.snackbar(
        'listing_create_photo_required_title'.tr,
        'listing_create_photo_required_body'.tr,
      );
      return;
    }
    setState(() => _isAnalyzing = true);
    final res = await _listingsController.aiAutofillFromPhoto(bytes);
    if (!mounted) return;
    setState(() => _isAnalyzing = false);
    if (res == null) {
      Get.snackbar(
        'listing_create_ai_title'.tr,
        _listingsController.errorMessage.value,
        backgroundColor: Colors.red.shade700,
        colorText: Colors.white,
      );
      return;
    }
    setState(() {
      final title = (res['title'] ?? '').toString();
      if (title.isNotEmpty) _titleController.text = title;
      final desc = (res['description'] ?? '').toString();
      if (desc.isNotEmpty) _descController.text = desc;
      final cat = (res['category'] ?? '').toString();
      if (_categories.contains(cat)) _selectedCategory = cat;
      final cond = (res['condition'] ?? '').toString();
      if (_conditionOptions.any((c) => c['key'] == cond))
        _selectedCondition = cond;
      final brand = (res['brand'] ?? '').toString();
      if (brand.isNotEmpty) _brandController.text = brand;
      if (_wishController.text.trim().isEmpty &&
          res['suggestedWishes'] is List) {
        _wishController.text = (res['suggestedWishes'] as List)
            .map((e) => e.toString())
            .join(', ');
      }
    });
    _scheduleDraftSave();
    Get.snackbar(
      'listing_create_ai_photo_success_title'.tr,
      'listing_create_ai_photo_success_body'.tr,
      backgroundColor: Colors.green.shade700,
      colorText: Colors.white,
    );
  }

  // Form controllers
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _wishController = TextEditingController();
  final _brandController = TextEditingController();
  final _neighborhoodController = TextEditingController();
  bool _isSuggestingText = false;

  Future<void> _runAiSuggestFromTitle() async {
    final title = _titleController.text.trim();
    if (title.length < 2) {
      Get.snackbar(
        'listing_create_title_required_title'.tr,
        'listing_create_title_required_body'.tr,
      );
      return;
    }
    setState(() => _isSuggestingText = true);
    final res = await _listingsController.aiSuggestFromTitle(title);
    if (!mounted) return;
    setState(() => _isSuggestingText = false);
    if (res == null) {
      Get.snackbar(
        'listing_create_ai_title'.tr,
        'listing_create_ai_unavailable'.tr,
      );
      return;
    }
    setState(() {
      final cat = (res['category'] ?? '').toString();
      if (_categories.contains(cat)) _selectedCategory = cat;
      final cond = (res['condition'] ?? '').toString();
      if (_conditionOptions.any((c) => c['key'] == cond))
        _selectedCondition = cond;
      final desc = (res['descriptionFr'] ?? '').toString();
      if (desc.isNotEmpty) _descController.text = desc;
      if (res['suggestedWishesFr'] is List) {
        _wishController.text = (res['suggestedWishesFr'] as List)
            .map((e) => e.toString())
            .join(', ');
      }
    });
    _scheduleDraftSave();
    Get.snackbar(
      'listing_create_ai_suggest_success_title'.tr,
      'listing_create_ai_suggest_success_body'.tr,
      backgroundColor: AppColors.success,
      colorText: Colors.white,
    );
  }

  String _selectedCategory = 'Vêtements';
  String _selectedCondition = 'tres_bon';
  String _selectedCity = 'Meknès';
  String _selectedGender = '';
  String _selectedSize = '';
  String _selectedCampus = '';

  static const List<Map<String, String>> _genderOptions = [
    {'key': 'femme', 'fr': '👗 Femme', 'ar': '👗 نساء'},
    {'key': 'homme', 'fr': '👔 Homme', 'ar': '👔 رجال'},
    {'key': 'enfant', 'fr': '🧸 Enfant', 'ar': '🧸 أطفال'},
    {'key': 'unisexe', 'fr': '✨ Unisexe', 'ar': '✨ للجنسين'},
  ];

  static const List<String> _sizeOptions = [
    'XS', 'S', 'M', 'L', 'XL', 'XXL',
    '36', '37', '38', '39', '40', '41', '42', '43', '44', '45',
  ];

  static const Map<String, List<String>> _exhaustiveWishesByCategory = {
    'Vêtements': [
      'Baskets / Sneakers',
      'Casquette',
      'Veste / Manteau',
      'Sac à dos / Sac à main',
      'Montre',
      'Jean / Pantalon',
      'Robe',
      'Sweat / Hoodie',
      'Lunettes de soleil',
      'Parfum',
      'Écouteurs Bluetooth',
    ],
    'Électronique': [
      'Smartphone / iPhone',
      'Tablette / iPad',
      'Casque audio / AirPods',
      'Montre connectée',
      'Enceinte Bluetooth',
      'PC Portable / MacBook',
      'Console PS4 / PS5 / Switch',
      'Manette / Accessoire gaming',
      'Appareil photo / Caméra',
      'Écran PC',
      'Disque dur SSD / Clé USB',
    ],
    'Maison': [
      'Machine à café / Espresso',
      'Petit électroménager',
      'Lampe / Luminaire',
      'Décoration / Tableau',
      'Tapis / Coussins',
      'Vaisselle / Cuisine',
      'Bureau / Chaise',
      'Plantes d’intérieur',
      'Miroir',
      'Linge de maison',
    ],
    'Véhicules': [
      'Trottinette électrique',
      'Vélo VTT / Ville',
      'Casque moto',
      'Accessoires auto / moto',
      'Support téléphone voiture',
      'Compresseur / Outillage auto',
      'Smartphone',
      'Montre connectée',
    ],
    'Sport': [
      'Vélo VTT',
      'Haltères / Musculation',
      'Tapis de sport / Yoga',
      'Raquette Tennis / Padel',
      'Ballon Football / Basket',
      'Montre sport / GPS',
      'Sac de sport / Randonnée',
      'Baskets de running',
      'Gants de boxe',
    ],
    'Livres': [
      'Romans / Littérature',
      'Mangas / Bandes dessinées',
      'Manuels universitaires / ENSAM',
      'Livres Développement personnel',
      'Livres Informatique / IA',
      'Dictionnaires / Langues',
      'Jeux de société',
      'Lampe de lecture',
    ],
    'Bricolage': [
      'Perceuse / Visseuse',
      'Coffret d’outillage',
      'Meuleuse / Ponceuse',
      'Échelle / Escabeau',
      'Matériel jardinage',
      'Multimètre / Électricité',
      'Peinture / Accessoires',
      'Petit électroménager',
    ],
  };

  void _toggleWishSuggestion(String wish) {
    final current = _wishController.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final existsIdx =
        current.indexWhere((w) => w.toLowerCase() == wish.toLowerCase());
    if (existsIdx != -1) {
      current.removeAt(existsIdx);
    } else {
      current.add(wish);
    }
    setState(() {
      _wishController.text = current.join(', ');
    });
    _scheduleDraftSave();
  }

  List<String> _campusSuggestionsForCity(String city) {
    final c = city.toLowerCase();
    if (c.contains('mekn')) {
      return const ['🎓 ENSAM Meknès', '🎓 UMI Faculté', 'Hamria', 'Marjane'];
    }
    if (c.contains('fès') || c.contains('fes')) {
      return const ['🎓 USMBA Fès', '🎓 ENSA Fès', 'Saïss', 'Agdal Fès'];
    }
    if (c.contains('rabat')) {
      return const ['🎓 UM5 Agdal', '🎓 ENSIAS', 'Agdal', 'Hay Riad'];
    }
    if (c.contains('casa')) {
      return const ['🎓 UH2 Casa', '🎓 ENSEM', 'Maârif', 'Sidi Maarouf'];
    }
    if (c.contains('marrakech')) {
      return const ['🎓 UCA Marrakech', 'Guéliz', 'Daoudiate'];
    }
    if (c.contains('tanger')) {
      return const ['🎓 UAE Tanger', '🎓 FST Tanger', 'Malabata'];
    }
    return const ['🎓 Campus Universitaire', 'Centre-ville'];
  }

  final List<String> _categories = const [
    'Vêtements',
    'Électronique',
    'Maison',
    'Véhicules',
    'Sport',
    'Livres',
    'Bricolage',
  ];

  final List<Map<String, String>> _conditionOptions = const [
    {
      'key': 'neuf',
      'labelKey': 'listing_create_condition_new',
      'descKey': 'listing_create_condition_new_desc',
    },
    {
      'key': 'comme_neuf',
      'labelKey': 'listing_create_condition_like_new',
      'descKey': 'listing_create_condition_like_new_desc',
    },
    {
      'key': 'tres_bon',
      'labelKey': 'listing_create_condition_very_good',
      'descKey': 'listing_create_condition_very_good_desc',
    },
    {
      'key': 'bon',
      'labelKey': 'listing_create_condition_good',
      'descKey': 'listing_create_condition_good_desc',
    },
    {
      'key': 'use',
      'labelKey': 'listing_create_condition_worn',
      'descKey': 'listing_create_condition_worn_desc',
    },
  ];

  @override
  void initState() {
    super.initState();
    _selectedCity = _authController.selectedCity.value.isNotEmpty
        ? _authController.selectedCity.value
        : _listingsController.selectedCity.value;

    if (Get.arguments is ListingModel) {
      final item = Get.arguments as ListingModel;
      _editingListing = item;
      _titleController.text = item.title;
      _descController.text = item.description;
      if (_categories.contains(item.category)) {
        _selectedCategory = item.category;
      }
      if (_conditionOptions.any((c) => c['key'] == item.condition)) {
        _selectedCondition = item.condition;
      }
      if (item.city.isNotEmpty) {
        _selectedCity = item.city;
      }
      final brand = item.attributes['marque']?.toString() ?? '';
      _brandController.text = brand;
      _neighborhoodController.text = item.neighborhood ?? '';
      _selectedGender = item.gender ?? '';
      _selectedSize = item.size ?? '';
      _selectedCampus = item.campus ?? '';
      if (item.wishes.isNotEmpty &&
          item.wishSummary.toLowerCase() != 'échange ouvert' &&
          item.wishSummary.toLowerCase() != 'ouvert aux propositions') {
        _wishController.text = item.wishes.join(', ');
      }
      for (final url in item.photos) {
        _uploadedPhotoUrls.add(url);
        _previewBytes.add(null);
      }
    }

    final userId = _authController.userId.value;
    _draftStorageKey =
        'trocly_listing_draft_${userId.isEmpty ? 'guest' : userId}';
    _titleController.addListener(_scheduleDraftSave);
    _descController.addListener(_scheduleDraftSave);
    _wishController.addListener(_scheduleDraftSave);
    _brandController.addListener(_scheduleDraftSave);
    _neighborhoodController.addListener(_scheduleDraftSave);

    if (!_isEditing) {
      _isRestoringDraft = true;
      unawaited(_restoreDraft());
    }

    if (_listingsController.cities.isEmpty) {
      _listingsController.fetchCities();
    }
  }

  Future<void> _restoreDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      final savedDraft = prefs.getString(_draftStorageKey);
      if (savedDraft != null) {
        final decoded = jsonDecode(savedDraft);
        if (decoded is! Map<String, dynamic>) {
          throw const FormatException('Listing draft must be a JSON object.');
        }

        _titleController.text = decoded['title'] is String
            ? decoded['title'] as String
            : '';
        _descController.text = decoded['description'] is String
            ? decoded['description'] as String
            : '';
        _wishController.text = decoded['wishes'] is String
            ? decoded['wishes'] as String
            : '';
        _brandController.text = decoded['brand'] is String
            ? decoded['brand'] as String
            : '';
        _neighborhoodController.text = decoded['neighborhood'] is String
            ? decoded['neighborhood'] as String
            : '';

        final category = decoded['category'];
        if (category is String && _categories.contains(category)) {
          _selectedCategory = category;
        }
        final condition = decoded['condition'];
        if (condition is String &&
            _conditionOptions.any((option) => option['key'] == condition)) {
          _selectedCondition = condition;
        }
        final city = decoded['city'];
        if (city is String && city.isNotEmpty) _selectedCity = city;
        if (decoded['gender'] is String) _selectedGender = decoded['gender'] as String;
        if (decoded['size'] is String) _selectedSize = decoded['size'] as String;
        if (decoded['campus'] is String) _selectedCampus = decoded['campus'] as String;

        final step = decoded['step'];
        if (step is int) _step = step.clamp(1, _totalSteps).toInt();

        final photos = decoded['photos'];
        if (photos is List) {
          for (final photo in photos.whereType<String>()) {
            if (photo.isNotEmpty && _uploadedPhotoUrls.length < 5) {
              _uploadedPhotoUrls.add(photo);
              _previewBytes.add(null);
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Could not restore listing draft: $e');
    } finally {
      if (mounted) setState(() => _isRestoringDraft = false);
    }
  }

  void _scheduleDraftSave() {
    if (_isEditing || _isRestoringDraft || _draftCleared) return;
    _draftSaveTimer?.cancel();
    _draftSaveTimer = Timer(const Duration(milliseconds: 600), () {
      _draftSaveInProgress = _saveDraft();
    });
  }

  Future<void> _saveDraft() async {
    if (_isEditing || _isRestoringDraft || _draftCleared) return;
    final draft = <String, dynamic>{
      'title': _titleController.text,
      'description': _descController.text,
      'wishes': _wishController.text,
      'brand': _brandController.text,
      'neighborhood': _neighborhoodController.text,
      'category': _selectedCategory,
      'condition': _selectedCondition,
      'city': _selectedCity,
      'gender': _selectedGender,
      'size': _selectedSize,
      'campus': _selectedCampus,
      'step': _step,
      'photos': _uploadedPhotoUrls,
    };

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_draftStorageKey, jsonEncode(draft));
    } catch (e) {
      debugPrint('Could not save listing draft: $e');
    }
  }

  Future<void> _clearDraft() async {
    _draftCleared = true;
    _draftSaveTimer?.cancel();
    try {
      await _draftSaveInProgress;
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_draftStorageKey);
    } catch (e) {
      debugPrint('Could not clear listing draft: $e');
      Get.snackbar(
        'listing_create_draft_error_title'.tr,
        'listing_create_draft_error_body'.tr,
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    }
  }

  @override
  void dispose() {
    _draftSaveTimer?.cancel();
    if (!_isEditing && !_draftCleared) {
      unawaited(_saveDraft());
    }
    _titleController.dispose();
    _descController.dispose();
    _wishController.dispose();
    _brandController.dispose();
    _neighborhoodController.dispose();
    super.dispose();
  }

  String _conditionLabel(String key) {
    final found = _conditionOptions.firstWhere(
      (c) => c['key'] == key,
      orElse: () => {'labelKey': key},
    );
    return found['labelKey']?.tr ?? key;
  }

  String _categoryLabel(String category) {
    const translationKeys = {
      'Vêtements': 'cat_vetements',
      'Électronique': 'cat_electronique',
      'Maison': 'cat_maison',
      'Véhicules': 'cat_vehicules',
      'Sport': 'cat_sport',
      'Livres': 'cat_livres',
      'Bricolage': 'cat_bricolage',
    };
    return (translationKeys[category] ?? category).tr;
  }

  Future<void> _pickAndUploadImage({
    ImageSource source = ImageSource.gallery,
  }) async {
    if (_uploadedPhotoUrls.length >= 5) {
      Get.snackbar(
        'listing_create_photo_limit_title'.tr,
        'listing_create_photo_limit_body'.tr,
      );
      return;
    }

    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (picked != null) {
        setState(() => _isUploadingPhoto = true);
        final bytes = await picked.readAsBytes();
        final url = await _listingsController.uploadImage(picked);
        if (url != null) {
          setState(() {
            _uploadedPhotoUrls.add(url);
            _previewBytes.add(bytes);
          });
          _scheduleDraftSave();
        } else {
          Get.snackbar(
            'listing_create_upload_error_title'.tr,
            _listingsController.errorMessage.value.isNotEmpty
                ? _listingsController.errorMessage.value
                : 'listing_create_upload_error_body'.tr,
          );
        }
      }
    } catch (e) {
      Get.snackbar(
        'error'.tr,
        'listing_create_photo_select_error'.trParams({'error': e.toString()}),
      );
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  void _removePhoto(int index) {
    setState(() {
      _uploadedPhotoUrls.removeAt(index);
      if (index < _previewBytes.length) _previewBytes.removeAt(index);
    });
    _scheduleDraftSave();
  }

  void _nextStep() {
    if (_step == 2 && _titleController.text.trim().length < 3) {
      setState(
        () => _duplicateError = 'listing_create_title_too_short'.tr,
      );
      return;
    }
    setState(() => _duplicateError = null);
    if (_step < _totalSteps) {
      setState(() => _step++);
      _scheduleDraftSave();
    } else {
      _publish();
    }
  }

  void _prevStep() {
    if (_step > 1) {
      setState(() => _step--);
      _scheduleDraftSave();
    } else {
      Get.back();
    }
  }

  Future<void> _publish() async {
    if (_isPublishing) return;

    final token = _authController.authToken.value;
    if (token.isEmpty) {
      Get.snackbar(
        'listing_create_login_required_title'.tr,
        'listing_create_login_required_body'.tr,
      );
      Get.toNamed('/login');
      return;
    }

    setState(() => _isPublishing = true);
    try {
      final attrs = <String, dynamic>{};
      if (_brandController.text.trim().isNotEmpty) {
        attrs['marque'] = _brandController.text.trim();
      }
      if (_neighborhoodController.text.trim().isNotEmpty) {
        attrs['neighborhood'] = _neighborhoodController.text.trim();
      }
      if (_selectedCategory == 'Vêtements') {
        if (_selectedGender.isNotEmpty) attrs['gender'] = _selectedGender;
        if (_selectedSize.isNotEmpty) attrs['size'] = _selectedSize;
      }
      if (_selectedCampus.isNotEmpty) {
        attrs['campus'] = _selectedCampus;
      }

      final success = _isEditing
          ? await _listingsController.updateListing(
              listingId: _editingListing!.id,
              title: _titleController.text.trim(),
              description: _descController.text.trim(),
              category: _selectedCategory,
              condition: _selectedCondition,
              city: _selectedCity,
              photos: _uploadedPhotoUrls,
              attributes: attrs,
              wishes: _wishController.text.trim().isNotEmpty
                  ? _wishController.text
                        .split(',')
                        .map((s) => s.trim())
                        .where((s) => s.isNotEmpty)
                        .toList()
                  : ['Ouvert aux propositions'],
            )
          : await _listingsController.publishListingEnhanced(
              title: _titleController.text.trim(),
              description: _descController.text.trim(),
              category: _selectedCategory,
              condition: _selectedCondition,
              estimatedValue: 0.0,
              city: _selectedCity,
              photos: _uploadedPhotoUrls,
              attributes: attrs,
              wishes: _wishController.text.trim().isNotEmpty
                  ? _wishController.text
                        .split(',')
                        .map((s) => s.trim())
                        .where((s) => s.isNotEmpty)
                        .toList()
                  : ['Ouvert aux propositions'],
            );
      if (success && mounted) {
        if (!_isEditing) await _clearDraft();
        Get.offNamed(
          '/my-listings',
          arguments: {
            'justPublished': true,
            'isEdited': _isEditing,
            'city': _selectedCity,
            'title': _titleController.text.trim(),
          },
        );
        Get.snackbar(
          _isEditing ? 'updated_banner'.tr : 'tab_pending_review'.tr,
          _isEditing ? 'updated_banner'.tr : 'pending_review_banner'.tr,
          backgroundColor: AppColors.success,
          colorText: Colors.white,
          duration: const Duration(seconds: 4),
        );
      } else if (mounted && _listingsController.errorMessage.value.isNotEmpty) {
        setState(
          () => _duplicateError = _listingsController.errorMessage.value,
        );
      }
    } finally {
      if (mounted) setState(() => _isPublishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isRestoringDraft) {
      return Scaffold(
        backgroundColor: AppColors.bgOf(context),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bgOf(context),
      bottomNavigationBar: const TroclyBottomNav(currentIndex: 2),
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(
            _step == 1 ? Icons.close_rounded : Icons.arrow_back_ios_new_rounded,
            size: 20,
          ),
          onPressed: _prevStep,
        ),
        title: TroclyAppBarTitle(
          pageTitle: 'listing_create_step'.trParams({
            'step': '$_step',
            'total': '$_totalSteps',
          }),
        ),
        centerTitle: false,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: _step / _totalSteps,
                minHeight: 4,
                backgroundColor: AppColors.lineOf(context),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.accent,
                ),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
              child: _buildStep(context),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceOf(context),
              border: Border(top: BorderSide(color: AppColors.lineOf(context))),
            ),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: SafeArea(
              top: false,
              child: PrimaryButton(
                label: _step == _totalSteps
                    ? (_isEditing
                          ? 'listing_create_save_changes'.tr
                          : 'listing_create_publish'.tr)
                    : 'listing_create_continue'.tr,
                isLoading: _isPublishing,
                onPressed: _isPublishing ? null : _nextStep,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep(BuildContext context) {
    switch (_step) {
      case 1:
        return _step1Photos(context);
      case 2:
        return _step2CoreInfo(context);
      case 3:
        return _step3DetailsAndWish(context);
      default:
        return _step4Review(context);
    }
  }

  Widget _step1Photos(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'listing_create_photos_title'.tr,
          style: AppTypography.serif(size: 26),
        ),
        const SizedBox(height: 6),
        Text(
          'listing_create_photos_subtitle'.tr,
          style: AppTypography.sans(
            size: 13,
            color: AppColors.subTextOf(context),
            height: 1.45,
          ),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            ...List.generate(_uploadedPhotoUrls.length, (i) {
              final bytes = i < _previewBytes.length ? _previewBytes[i] : null;
              return Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: bytes != null
                        ? Image.memory(
                            bytes,
                            width: 98,
                            height: 98,
                            fit: BoxFit.cover,
                          )
                        : TroclyImage(
                            url: _uploadedPhotoUrls[i],
                            width: 98,
                            height: 98,
                            fit: BoxFit.cover,
                          ),
                  ),
                  if (i == 0)
                    Positioned(
                      bottom: 5,
                      left: 5,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.inkOf(context)
                              .withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'listing_create_photo_cover'.tr,
                          style: AppTypography.sans(
                            size: 9.5,
                            weight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: InkWell(
                      onTap: () => _removePhoto(i),
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: AppColors.inkOf(context),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.close_rounded,
                          size: 13,
                          color: AppColors.surfaceOf(context),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }),
            if (_uploadedPhotoUrls.length < 5)
              InkWell(
                onTap: _isUploadingPhoto ? null : () => _pickAndUploadImage(),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 98,
                  height: 98,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceOf(context),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.borderStrongOf(context),
                      width: 1.2,
                    ),
                  ),
                  child: _isUploadingPhoto
                      ? Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.inkOf(context),
                            ),
                          ),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_a_photo_outlined,
                              size: 23,
                              color: AppColors.subTextOf(context),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'listing_create_photo_add'.tr,
                              style: AppTypography.sans(
                                size: 11.5,
                                weight: FontWeight.w600,
                                color: AppColors.inkOf(context),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: Text(
                                '${_uploadedPhotoUrls.length} / 5',
                                style: AppTypography.sans(
                                  size: 10.5,
                                  color: AppColors.subTextOf(context),
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 18),
        if (_previewBytes.any((b) => b != null))
          SizedBox(
            width: double.infinity,
            height: 46,
            child: OutlinedButton.icon(
              onPressed: _isAnalyzing ? null : _runAiAutofill,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.accent, width: 1.3),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(23),
                ),
              ),
              icon: _isAnalyzing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.accent,
                      ),
                    )
                  : const Icon(
                      Icons.auto_awesome_rounded,
                      size: 18,
                      color: AppColors.accent,
                    ),
              label: Text(
                _isAnalyzing
                    ? 'listing_create_photo_analyzing'.tr
                    : 'listing_create_photo_ai_fill'.tr,
                style: AppTypography.sans(
                  size: 13.5,
                  weight: FontWeight.w700,
                  color: AppColors.accent,
                ),
              ),
            ),
          ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.isDark(context)
                ? AppColors.surfaceOf(context)
                : AppColors.accentLight,
            borderRadius: BorderRadius.circular(10),
            border: AppColors.isDark(context)
                ? Border.all(color: AppColors.lineOf(context))
                : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 18,
                color: AppColors.accentTextOf(context),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'listing_create_photo_price_note'.tr,
                  style: AppTypography.sans(
                    size: 12.5,
                    color: AppColors.inkOf(context),
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _step2CoreInfo(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'listing_create_item_title'.tr,
          style: AppTypography.serif(size: 26),
        ),
        const SizedBox(height: 6),
        Text(
          'listing_create_item_subtitle'.tr,
          style: AppTypography.sans(
            size: 13,
            color: AppColors.subTextOf(context),
            height: 1.45,
          ),
        ),
        const SizedBox(height: 22),
        _fieldLabel(context, 'listing_create_title_label'.tr),
        TextField(
          controller: _titleController,
          maxLength: 60,
          onChanged: (_) {
            if (_duplicateError != null) setState(() => _duplicateError = null);
          },
          decoration: InputDecoration(
            hintText: 'listing_create_title_hint'.tr,
            errorText: _duplicateError,
          ),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _isSuggestingText ? null : _runAiSuggestFromTitle,
            icon: _isSuggestingText
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.accent,
                    ),
                  )
                : const Icon(
                    Icons.auto_awesome_rounded,
                    size: 16,
                    color: AppColors.accent,
                  ),
            label: Text(
              _isSuggestingText
                  ? 'listing_create_ai_suggest_loading'.tr
                  : 'listing_create_ai_suggest'.tr,
              style: AppTypography.sans(
                size: 12.5,
                weight: FontWeight.w700,
                color: AppColors.accent,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _fieldLabel(context, 'listing_create_category_label'.tr),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppColors.surfaceOf(context),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.lineOf(context)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedCategory,
              isExpanded: true,
              dropdownColor: AppColors.surfaceOf(context),
              items: _categories
                  .map(
                    (c) => DropdownMenuItem(
                      value: c,
                      child: Text(_categoryLabel(c)),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) {
                  setState(() => _selectedCategory = v);
                  _scheduleDraftSave();
                }
              },
            ),
          ),
        ),
        if (_selectedCategory == 'Vêtements') ...[
          const SizedBox(height: 16),
          _fieldLabel(
            context,
            Get.locale?.languageCode == 'ar'
                ? 'الفئة (نساء / رجال / أطفال)'
                : 'Genre (Femme / Homme / Enfant)',
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _genderOptions.map((g) {
              final key = g['key']!;
              final isAr = Get.locale?.languageCode == 'ar';
              final selected = _selectedGender == key;
              return ChoiceChip(
                label: Text(isAr ? g['ar']! : g['fr']!),
                selected: selected,
                selectedColor: AppColors.accent,
                backgroundColor: AppColors.surfaceOf(context),
                labelStyle: AppTypography.sans(
                  size: 12.5,
                  weight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.inkOf(context),
                ),
                onSelected: (val) {
                  setState(() => _selectedGender = val ? key : '');
                  _scheduleDraftSave();
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          _fieldLabel(
            context,
            Get.locale?.languageCode == 'ar'
                ? 'المقاس / النمرة (اختياري)'
                : 'Taille / Pointure (optionnel)',
          ),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _sizeOptions.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (ctx, idx) {
                final sz = _sizeOptions[idx];
                final selected = _selectedSize == sz;
                return ChoiceChip(
                  label: Text(sz),
                  selected: selected,
                  selectedColor: AppColors.accent,
                  backgroundColor: AppColors.surfaceOf(context),
                  labelStyle: AppTypography.sans(
                    size: 12,
                    weight: FontWeight.w700,
                    color: selected ? Colors.white : AppColors.inkOf(context),
                  ),
                  onSelected: (val) {
                    setState(() => _selectedSize = val ? sz : '');
                    _scheduleDraftSave();
                  },
                );
              },
            ),
          ),
        ],
        const SizedBox(height: 18),
        _fieldLabel(context, 'listing_create_condition_label'.tr),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceOf(context),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.lineOf(context)),
          ),
          child: Column(
            children: List.generate(_conditionOptions.length, (i) {
              final opt = _conditionOptions[i];
              final selected = opt['key'] == _selectedCondition;
              return Column(
                children: [
                  InkWell(
                    onTap: () {
                      setState(() => _selectedCondition = opt['key']!);
                      _scheduleDraftSave();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            margin: const EdgeInsets.only(top: 2),
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: selected
                                    ? AppColors.inkOf(context)
                                    : AppColors.borderStrongOf(context),
                                width: selected ? 5.5 : 1.4,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  opt['labelKey']!.tr,
                                  style: AppTypography.sans(
                                    size: 13.5,
                                    weight: selected
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  opt['descKey']!.tr,
                                  style: AppTypography.sans(
                                    size: 11.5,
                                    color: AppColors.subTextOf(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (i < _conditionOptions.length - 1) const Divider(),
                ],
              );
            }),
          ),
        ),
      ],
    );
  }

  Widget _step3DetailsAndWish(BuildContext context) {
    final cityNames = _listingsController.cities.isNotEmpty
        ? _listingsController.cities.map((c) => c.name).toList()
        : const [
            'Meknès',
            'Fès',
            'Rabat',
            'Casablanca',
            'Marrakech',
            'Tanger',
            'Agadir',
          ];
    if (!cityNames.contains(_selectedCity)) {
      _selectedCity = cityNames.first;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'listing_create_details_title'.tr,
          style: AppTypography.serif(size: 26),
        ),
        const SizedBox(height: 20),
        _fieldLabel(context, 'listing_create_description_label'.tr),
        TextField(
          controller: _descController,
          maxLines: 4,
          decoration: InputDecoration(
            hintText: 'listing_create_description_hint'.tr,
          ),
        ),
        const SizedBox(height: 16),
        _fieldLabel(context, 'listing_create_brand_label'.tr),
        TextField(
          controller: _brandController,
          decoration: InputDecoration(
            hintText: 'listing_create_brand_hint'.tr,
          ),
        ),
        const SizedBox(height: 16),
        _fieldLabel(context, 'listing_create_wish_label'.tr),
        TextField(
          controller: _wishController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'listing_create_wish_hint'.tr,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          Get.locale?.languageCode == 'ar'
              ? 'اختر من القائمة الشاملة لفئة ${_categoryLabel(_selectedCategory)} :'
              : 'Wishlist rapide (${_categoryLabel(_selectedCategory)}) — sélection multiple :',
          style: AppTypography.sans(
            size: 11.5,
            weight: FontWeight.w700,
            color: AppColors.subTextOf(context),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: (_exhaustiveWishesByCategory[_selectedCategory] ??
                  _exhaustiveWishesByCategory['Vêtements']!)
              .map((wish) {
            final selectedList = _wishController.text
                .split(',')
                .map((s) => s.trim().toLowerCase())
                .where((s) => s.isNotEmpty)
                .toList();
            final isSelected = selectedList.contains(wish.toLowerCase());
            return FilterChip(
              label: Text(wish),
              selected: isSelected,
              selectedColor: AppColors.accent,
              checkmarkColor: Colors.white,
              backgroundColor: AppColors.surfaceOf(context),
              side: BorderSide(
                color: isSelected
                    ? AppColors.accent
                    : AppColors.lineOf(context),
              ),
              labelStyle: AppTypography.sans(
                size: 11.5,
                weight: FontWeight.w700,
                color: isSelected ? Colors.white : AppColors.inkOf(context),
              ),
              onSelected: (_) => _toggleWishSuggestion(wish),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        _fieldLabel(context, 'listing_create_city_label'.tr),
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
              dropdownColor: AppColors.surfaceOf(context),
              items: cityNames
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) {
                if (v != null) {
                  setState(() => _selectedCity = v);
                  _scheduleDraftSave();
                }
              },
            ),
          ),
        ),
        const SizedBox(height: 16),
        _fieldLabel(context, 'listing_create_neighborhood_label'.tr),
        TextField(
          controller: _neighborhoodController,
          decoration: InputDecoration(
            hintText: 'listing_create_neighborhood_hint'.tr,
            prefixIcon: Icon(Icons.location_on_outlined, size: 18),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _campusSuggestionsForCity(_selectedCity).map((spot) {
            final cleanSpot = spot.replaceFirst('🎓 ', '').trim();
            final isCampusSpot = spot.startsWith('🎓');
            final isSelected = _selectedCampus == cleanSpot ||
                _neighborhoodController.text.trim() == cleanSpot;
            return ActionChip(
              backgroundColor: isSelected
                  ? AppColors.accent
                  : AppColors.surfaceOf(context),
              side: BorderSide(
                color: isSelected ? AppColors.accent : AppColors.lineOf(context),
              ),
              label: Text(
                spot,
                style: AppTypography.sans(
                  size: 11.5,
                  weight: FontWeight.w700,
                  color: isSelected ? Colors.white : AppColors.inkOf(context),
                ),
              ),
              onPressed: () {
                setState(() {
                  _neighborhoodController.text = cleanSpot;
                  _selectedCampus = isCampusSpot ? cleanSpot : '';
                });
                _scheduleDraftSave();
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _step4Review(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final errorText = isDark ? const Color(0xFFFFB4AB) : AppColors.error;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'listing_create_review_title'.tr,
          style: AppTypography.serif(size: 26),
        ),
        const SizedBox(height: 6),
        Text(
          'listing_create_review_subtitle'.trParams({
            'city': _selectedCity,
          }),
          style: AppTypography.sans(
            size: 13,
            color: AppColors.subTextOf(context),
          ),
        ),
        const SizedBox(height: 20),
        if (_uploadedPhotoUrls.isNotEmpty) ...[
          SizedBox(
            height: 84,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _uploadedPhotoUrls.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final bytes = i < _previewBytes.length
                    ? _previewBytes[i]
                    : null;
                return ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: bytes != null
                      ? Image.memory(
                          bytes,
                          width: 84,
                          height: 84,
                          fit: BoxFit.cover,
                        )
                      : TroclyImage(
                          url: _uploadedPhotoUrls[i],
                          width: 84,
                          height: 84,
                          fit: BoxFit.cover,
                        ),
                );
              },
            ),
          ),
          const SizedBox(height: 18),
        ],
        const Divider(),
        _reviewRow(
          context,
          'listing_create_review_title_label'.tr,
          _titleController.text.trim(),
        ),
        const Divider(),
        _reviewRow(
          context,
          'listing_create_review_category_label'.tr,
          _categoryLabel(_selectedCategory),
        ),
        const Divider(),
        _reviewRow(
          context,
          'listing_create_review_condition_label'.tr,
          _conditionLabel(_selectedCondition),
        ),
        const Divider(),
        _reviewRow(
          context,
          'listing_create_review_city_label'.tr,
          _selectedCity,
        ),
        const Divider(),
        _reviewRow(
          context,
          'listing_create_review_wish_label'.tr,
          _wishController.text.trim().isNotEmpty
              ? _wishController.text.trim()
              : 'listing_create_review_open_wishes'.tr,
        ),
        const Divider(),
        _reviewRow(
          context,
          'listing_create_review_photos_label'.tr,
          'listing_create_review_photos_added'.trParams({
            'count': '${_uploadedPhotoUrls.length}',
          }),
        ),
        const Divider(),
        if (_duplicateError != null) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF3A2220) : AppColors.errorLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isDark ? const Color(0xFF6E3932) : AppColors.error,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'listing_create_duplicate_title'.tr,
                  style: AppTypography.sans(
                    size: 13,
                    weight: FontWeight.w700,
                    color: errorText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _duplicateError!,
                  style: AppTypography.sans(size: 12.5, color: errorText),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _fieldLabel(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: AppTypography.sans(
          size: 12.5,
          weight: FontWeight.w500,
          color: AppColors.subTextOf(context),
        ),
      ),
    );
  }

  Widget _reviewRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 135,
            child: Text(
              label,
              style: AppTypography.sans(
                size: 13,
                color: AppColors.subTextOf(context),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTypography.sans(size: 13.5, weight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

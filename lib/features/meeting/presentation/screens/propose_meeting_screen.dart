import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';
import '../../../../controllers/meeting_controller.dart';
import '../../../../core/i18n/app_translations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/trocly_brand_header.dart';

class _SafeZoneSpot {
  final String name;
  final String nameAr;
  final String city;
  final LatLng coords;
  final double? distA;
  final double? distB;
  final int? equidistance;

  const _SafeZoneSpot({
    required this.name,
    this.nameAr = '',
    required this.city,
    required this.coords,
    this.distA,
    this.distB,
    this.equidistance,
  });

  String get displayName =>
      ArabicContentHelper.isArabic && nameAr.isNotEmpty ? nameAr : name;
}

class ProposeMeetingScreen extends StatefulWidget {
  const ProposeMeetingScreen({Key? key}) : super(key: key);

  @override
  State<ProposeMeetingScreen> createState() => _ProposeMeetingScreenState();
}

class _ProposeMeetingScreenState extends State<ProposeMeetingScreen> {
  final MeetingController _meetingController = Get.find<MeetingController>();
  final _customPlaceController = TextEditingController();
  final MapController _mapController = MapController();

  String? _offerId;
  String? _responderId;
  String _selectedPlace = 'Place El Hedim, Meknès';
  LatLng _selectedCoords = const LatLng(33.8935, -5.5656);
  LatLng? _userACoords;
  LatLng? _userBCoords;
  String _userACity = '';
  String _userBCity = '';
  bool _loadingOptimal = false;

  int _selectedHour = 15;
  int _selectedMinute = 0;
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));

  List<_SafeZoneSpot> _safeZones = const [
    _SafeZoneSpot(
      name: 'Place El Hedim, Meknès',
      nameAr: 'ساحة الهديم، مكناس',
      city: 'Meknès',
      coords: LatLng(33.8935, -5.5656),
    ),
    _SafeZoneSpot(
      name: 'Gare Al Amir Abdelkader, Meknès',
      nameAr: 'محطة الأمير عبد القادر، مكناس',
      city: 'Meknès',
      coords: LatLng(33.8979, -5.5319),
    ),
    _SafeZoneSpot(
      name: 'Campus ENSAM Meknès (Marjane)',
      nameAr: 'مرجان وقرب ENSAM مكناس',
      city: 'Meknès',
      coords: LatLng(33.8581, -5.5702),
    ),
    _SafeZoneSpot(
      name: 'Bab Boujloud, Fès',
      nameAr: 'باب بوجلود، فاس',
      city: 'Fès',
      coords: LatLng(34.0617, -4.9846),
    ),
    _SafeZoneSpot(
      name: 'Gare Rabat Agdal',
      nameAr: 'محطة الرباط أكدال',
      city: 'Rabat',
      coords: LatLng(34.0018, -6.8562),
    ),
    _SafeZoneSpot(
      name: 'Gare Casa Voyageurs',
      nameAr: 'محطة الدار البيضاء المسافرين',
      city: 'Casablanca',
      coords: LatLng(33.5898, -7.5908),
    ),
  ];

  final List<List<int>> _slots = const [
    [10, 0],
    [11, 30],
    [14, 30],
    [15, 0],
    [17, 0],
    [18, 30],
  ];

  @override
  void initState() {
    super.initState();
    _offerId = Get.parameters['id'];
    if (Get.arguments is Map) {
      final args = Map<String, dynamic>.from(Get.arguments);
      _offerId ??= args['offerId']?.toString();
      _responderId = args['responderId']?.toString();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadOptimalSuggestions();
    });
  }

  Future<void> _loadOptimalSuggestions() async {
    setState(() => _loadingOptimal = true);
    final res = await _meetingController.fetchOptimalMeetingPoint(
      offerId: _offerId,
      partnerId: _responderId,
    );
    if (!mounted) return;
    setState(() => _loadingOptimal = false);
    if (res == null) return;

    final uA = res['userA'];
    final uB = res['userB'];
    final recs = res['recommendations'];

    if (recs is List && recs.isNotEmpty) {
      final parsed = recs.map((r) {
        return _SafeZoneSpot(
          name: r['name']?.toString() ?? '',
          nameAr: r['nameAr']?.toString() ?? '',
          city: r['city']?.toString() ?? '',
          coords: LatLng(
            (r['lat'] as num?)?.toDouble() ?? 33.8935,
            (r['lng'] as num?)?.toDouble() ?? -5.5656,
          ),
          distA: (r['distanceUserAKm'] as num?)?.toDouble(),
          distB: (r['distanceUserBKm'] as num?)?.toDouble(),
          equidistance: (r['equidistancePercent'] as num?)?.toInt(),
        );
      }).toList();

      setState(() {
        _safeZones = parsed;
        _selectedPlace = parsed.first.name;
        _selectedCoords = parsed.first.coords;
        if (uA is Map && uA['lat'] != null) {
          _userACoords = LatLng(
            (uA['lat'] as num).toDouble(),
            (uA['lng'] as num).toDouble(),
          );
          _userACity = uA['city']?.toString() ?? '';
        }
        if (uB is Map && uB['lat'] != null) {
          _userBCoords = LatLng(
            (uB['lat'] as num).toDouble(),
            (uB['lng'] as num).toDouble(),
          );
          _userBCity = uB['city']?.toString() ?? '';
        }
      });

      try {
        final zoom = (_userACity.isNotEmpty &&
                _userBCity.isNotEmpty &&
                _userACity.toLowerCase() != _userBCity.toLowerCase())
            ? 9.2
            : 13.6;
        _mapController.move(parsed.first.coords, zoom);
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _customPlaceController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  bool _isSlotInPast(int h, int m) {
    final now = DateTime.now();
    final candidate = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      h,
      m,
    );
    return candidate.isBefore(now.add(const Duration(minutes: 15)));
  }

  void _ensureFutureSlotSelected() {
    if (!_isSlotInPast(_selectedHour, _selectedMinute)) return;
    final nextSlot = _slots.firstWhereOrNull((s) => !_isSlotInPast(s[0], s[1]));
    if (nextSlot != null) {
      _selectedHour = nextSlot[0];
      _selectedMinute = nextSlot[1];
    } else {
      // No remaining slots today: advance to tomorrow at first slot
      _selectedDate = DateTime.now().add(const Duration(days: 1));
      _selectedHour = _slots.first[0];
      _selectedMinute = _slots.first[1];
    }
  }

  String _formatSlot(int h, int m) =>
      '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';

  DateTime get _scheduledDateTime => DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _selectedHour,
        _selectedMinute,
      );

  void _selectSafeZone(_SafeZoneSpot spot) {
    setState(() {
      _selectedPlace = spot.name;
      _selectedCoords = spot.coords;
      _customPlaceController.clear();
    });
    try {
      _mapController.move(spot.coords, 13.8);
    } catch (_) {}
  }

  Future<void> _submit() async {
    if (_offerId == null || _offerId!.isEmpty) {
      Get.snackbar('error'.tr, 'Identifiant d\'offre manquant.');
      return;
    }
    final place = _customPlaceController.text.trim().isNotEmpty
        ? _customPlaceController.text.trim()
        : _selectedPlace;

    final meeting = await _meetingController.proposeMeeting(
      offerId: _offerId!,
      place: place,
      scheduledAt: _scheduledDateTime,
      responderId: _responderId,
    );
    if (meeting != null) {
      Get.offNamed('/my-qr/${meeting.id}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ArabicContentHelper.isArabic;
    final expires = _scheduledDateTime.add(const Duration(hours: 2));
    final activeSpot =
        _safeZones.firstWhereOrNull((s) => s.name == _selectedPlace);

    return Scaffold(
      backgroundColor: AppColors.bgOf(context),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => Get.back(),
        ),
        title: TroclyAppBarTitle(
          pageTitle: isAr ? 'نقطة اللقاء المثلى' : 'Point de RDV Optimal',
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          isAr
                              ? 'نقطة التقاء متساوية المسافة وآمنة'
                              : 'Point équidistant & Safe Zone',
                          style: AppTypography.serif(size: 22),
                        ),
                      ),
                      if (_loadingOptimal)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.accent,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    isAr
                        ? 'تم حساب أفضل مكان عام آمن في منتصف المسافة بينكما لتقليل التنقل.'
                        : 'Calculé automatiquement à mi-chemin entre vous et votre partenaire dans un lieu public sécurisé.',
                    style: AppTypography.sans(
                      size: 12.5,
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Optimal Equidistant Telemetry Banner
                  if (activeSpot != null && activeSpot.distA != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: AppColors.accent.withValues(alpha: 0.35)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: const BoxDecoration(
                              color: AppColors.accent,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.my_location_rounded,
                                size: 17, color: Colors.white),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  activeSpot.displayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.sans(
                                    size: 12.5,
                                    weight: FontWeight.w700,
                                    color: AppColors.inkOf(context),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isAr
                                      ? 'مسافتك: ${activeSpot.distA} كلم · الطرف الآخر: ${activeSpot.distB} كلم · توازن ${activeSpot.equidistance ?? 95}%'
                                      : 'Vous : ${activeSpot.distA} km · Partenaire : ${activeSpot.distB} km · Équité ${activeSpot.equidistance ?? 95}%',
                                  style: AppTypography.sans(
                                    size: 11.5,
                                    weight: FontWeight.w600,
                                    color: AppColors.accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Interactive OpenStreetMap with Geodesic Polyline + Safe Zone Markers
                  Container(
                    height: 195,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: AppColors.cardShadow,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: FlutterMap(
                        mapController: _mapController,
                        options: MapOptions(
                          initialCenter: _selectedCoords,
                          initialZoom: 13.5,
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.ensam.trocly',
                          ),
                          if (_userACoords != null && _userBCoords != null)
                            PolylineLayer(
                              polylines: [
                                Polyline(
                                  points: [
                                    _userACoords!,
                                    _selectedCoords,
                                    _userBCoords!,
                                  ],
                                  strokeWidth: 3,
                                  color: AppColors.accent.withValues(alpha: 0.75),
                                ),
                              ],
                            ),
                          MarkerLayer(
                            markers: [
                              if (_userACoords != null)
                                Marker(
                                  point: _userACoords!,
                                  width: 30,
                                  height: 30,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: AppColors.inkOf(context),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: Colors.white, width: 2),
                                    ),
                                    child: const Icon(Icons.person_rounded,
                                        size: 15, color: Colors.white),
                                  ),
                                ),
                              if (_userBCoords != null)
                                Marker(
                                  point: _userBCoords!,
                                  width: 30,
                                  height: 30,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.indigo,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: Colors.white, width: 2),
                                    ),
                                    child: const Icon(Icons.person_outline_rounded,
                                        size: 15, color: Colors.white),
                                  ),
                                ),
                              ..._safeZones.map((spot) {
                                final selected = spot.name == _selectedPlace;
                                return Marker(
                                  point: spot.coords,
                                  width: selected ? 44 : 35,
                                  height: selected ? 44 : 35,
                                  child: GestureDetector(
                                    onTap: () => _selectSafeZone(spot),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? AppColors.accent
                                            : AppColors.surfaceOf(context),
                                        shape: BoxShape.circle,
                                        boxShadow: AppColors.pillShadow,
                                        border: Border.all(
                                          color: AppColors.accent,
                                          width: 2,
                                        ),
                                      ),
                                      child: Icon(
                                        selected
                                            ? Icons.star_rounded
                                            : Icons.shield_outlined,
                                        size: selected ? 22 : 17,
                                        color: selected
                                            ? Colors.white
                                            : AppColors.accent,
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  Text(
                    isAr
                        ? 'نقاط آمنة مقترحة (مرتبة حسب تساوي المسافة)'
                        : 'SAFE ZONES ÉQUIDISTANTES RECOMMANDÉES',
                    style: AppTypography.eyebrow(),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _safeZones.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final spot = entry.value;
                      final active = _selectedPlace == spot.name &&
                          _customPlaceController.text.trim().isEmpty;
                      return GestureDetector(
                        onTap: () => _selectSafeZone(spot),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 13, vertical: 8),
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.accent
                                : AppColors.surfaceOf(context),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: active
                                ? AppColors.coralShadow
                                : AppColors.pillShadow,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                idx == 0
                                    ? Icons.auto_awesome_rounded
                                    : Icons.verified_user_outlined,
                                size: 14,
                                color: active ? Colors.white : AppColors.accent,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  spot.displayName,
                                  style: AppTypography.sans(
                                    size: 12,
                                    weight: FontWeight.w600,
                                    color: active
                                        ? Colors.white
                                        : AppColors.inkOf(context),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _customPlaceController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: isAr
                          ? 'أو حدد مكاناً عاماً آخر (مقهى، محطة...)'
                          : 'Ou précisez un autre lieu public (café, gare…)',
                      prefixIcon: const Icon(Icons.edit_location_alt_outlined,
                          size: 19, color: AppColors.textSecondary),
                    ),
                  ),
                  const SizedBox(height: 22),

                  Text(
                    isAr ? 'تاريخ الموعد' : 'DATE DU RENDEZ-VOUS',
                    style: AppTypography.eyebrow(),
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _selectedDate,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 30)),
                      );
                      if (picked != null) {
                        setState(() {
                          _selectedDate = picked;
                          _ensureFutureSlotSelected();
                        });
                      }
                    },
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceOf(context),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: AppColors.cardShadow,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.calendar_today_rounded,
                                  size: 18, color: AppColors.accent),
                              const SizedBox(width: 10),
                              Text(
                                '${_selectedDate.day.toString().padLeft(2, '0')}/${_selectedDate.month.toString().padLeft(2, '0')}/${_selectedDate.year}',
                                style: AppTypography.sans(
                                    size: 14.5, weight: FontWeight.w700),
                              ),
                            ],
                          ),
                          Text(
                            'edit'.tr,
                            style: AppTypography.sans(
                              size: 12.5,
                              weight: FontWeight.w700,
                              color: AppColors.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  Text(
                    isAr ? 'التوقيت' : 'CRÉNEAU HORAIRE',
                    style: AppTypography.eyebrow(),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _slots.map((s) {
                      final disabled = _isSlotInPast(s[0], s[1]);
                      final active = !disabled &&
                          _selectedHour == s[0] &&
                          _selectedMinute == s[1];
                      return GestureDetector(
                        onTap: disabled
                            ? null
                            : () {
                                setState(() {
                                  _selectedHour = s[0];
                                  _selectedMinute = s[1];
                                });
                              },
                        child: Opacity(
                          opacity: disabled ? 0.38 : 1.0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 10),
                            decoration: BoxDecoration(
                              color: active
                                  ? AppColors.accent
                                  : AppColors.surfaceOf(context),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: active
                                  ? AppColors.coralShadow
                                  : AppColors.pillShadow,
                            ),
                            child: Text(
                              _formatSlot(s[0], s[1]),
                              style: AppTypography.sans(
                                size: 13,
                                weight: FontWeight.w700,
                                color: active
                                    ? Colors.white
                                    : AppColors.inkOf(context),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),

                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.timer_outlined,
                            size: 18, color: AppColors.accent),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            isAr
                                ? 'تنتهي صلاحية الموعد تلقائياً على الساعة ${_formatSlot(expires.hour, expires.minute)} (+ ساعتان).'
                                : 'Expiration automatique à ${_formatSlot(expires.hour, expires.minute)} (+2h après le créneau).',
                            style: AppTypography.sans(
                              size: 12.5,
                              weight: FontWeight.w600,
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceOf(context),
              border: const Border(top: BorderSide(color: AppColors.line)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Obx(
              () => PrimaryButton(
                label: isAr
                    ? 'إرسال دعوة اللقاء الآمن'
                    : 'Envoyer l\'invitation de RDV',
                icon: Icons.send_rounded,
                isLoading: _meetingController.isLoading.value,
                onPressed: _submit,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

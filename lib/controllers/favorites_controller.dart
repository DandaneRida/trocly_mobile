import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_controller.dart';
import 'listings_controller.dart';
import '../core/network/trocly_http.dart';

/// Phase 1.3 — Contrôleur des Favoris (synchronisé PostgreSQL + cache local hors-ligne)
class FavoritesController extends GetxController {
  final favoriteIds = <String>{}.obs;
  final favoriteListings = <ListingModel>[].obs;
  final isLoading = false.obs;

  AuthController get _auth => Get.find<AuthController>();

  bool isFavorite(String listingId) => favoriteIds.contains(listingId);

  Future<void> loadFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getStringList('cached_fav_ids') ?? [];
      favoriteIds.addAll(cached);
    } catch (_) {}

    if (_auth.authToken.value.isEmpty) return;
    isLoading.value = true;
    try {
      final resp = await TroclyHttp.get('/favorites');
      if (resp.statusCode == 200) {
        final List data = jsonDecode(resp.body);
        final parsed = data.map((e) => ListingModel.fromJson(e)).toList();
        favoriteListings.value = parsed;
        favoriteIds
          ..clear()
          ..addAll(parsed.map((e) => e.id));
        final prefs = await SharedPreferences.getInstance();
        await prefs.setStringList('cached_fav_ids', favoriteIds.toList());
      }
    } catch (e) {
      debugPrint('loadFavorites error: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> toggleFavorite(ListingModel item) async {
    final exists = favoriteIds.contains(item.id);
    if (exists) {
      favoriteIds.remove(item.id);
      favoriteListings.removeWhere((l) => l.id == item.id);
    } else {
      favoriteIds.add(item.id);
      if (!favoriteListings.any((l) => l.id == item.id)) {
        favoriteListings.insert(0, item);
      }
    }
    favoriteIds.refresh();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('cached_fav_ids', favoriteIds.toList());
    } catch (_) {}

    if (_auth.authToken.value.isEmpty) return;

    try {
      if (exists) {
        await TroclyHttp.delete('/favorites/${item.id}');
      } else {
        await TroclyHttp.post('/favorites/${item.id}');
      }
    } catch (e) {
      debugPrint('toggleFavorite sync error: $e');
    }
  }
}

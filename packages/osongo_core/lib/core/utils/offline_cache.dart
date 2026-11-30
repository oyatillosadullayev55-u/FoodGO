import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../errors/error_mapper.dart';

/// Katalogdagi oxirgi muvaffaqiyatli javoblar telefonda saqlanadi.
///
/// Internet bo'lsa har doim serverdan yangisi olinadi va xotira yangilanadi.
/// Internet bo'lmasa (yoki server javob bermasa) oxirgi saqlangan ro'yxat
/// ko'rsatiladi: ilova bo'sh ekran o'rniga do'kon va mahsulotlarni ko'rsatadi.
///
/// Faqat hammaga ochiq ma'lumot saqlanadi (do'kon, mahsulot, kategoriya,
/// usta). Buyurtma, telefon va manzil bu yerga yozilmaydi.
class OfflineCache {
  OfflineCache._();

  static const _prefix = 'offline_cache.v1.';

  /// Bitta yozuv uchun chegara: juda katta javob xotirani to'ldirmasin.
  static const maxBytes = 512 * 1024;

  static Future<List<Map<String, dynamic>>> rows(
    String key,
    Future<List<Map<String, dynamic>>> Function() load,
  ) async {
    try {
      final data = await load();
      unawaited(_write(key, data));
      return data;
    } catch (e) {
      if (!isNetworkError(e)) rethrow;
      final saved = await _read(key);
      if (saved is! List) rethrow;
      return [for (final r in saved) Map<String, dynamic>.from(r as Map)];
    }
  }

  static Future<Map<String, dynamic>> row(
    String key,
    Future<Map<String, dynamic>> Function() load,
  ) async {
    try {
      final data = await load();
      unawaited(_write(key, data));
      return data;
    } catch (e) {
      if (!isNetworkError(e)) rethrow;
      final saved = await _read(key);
      if (saved is! Map) rethrow;
      return Map<String, dynamic>.from(saved);
    }
  }

  /// Hisobdan chiqilganda yoki "Keshni tozalash"da.
  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    for (final k in prefs.getKeys().where((k) => k.startsWith(_prefix))) {
      await prefs.remove(k);
    }
  }

  static Future<void> _write(String key, Object data) async {
    try {
      final text = jsonEncode(data);
      if (text.length > maxBytes) return;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_prefix$key', text);
    } catch (e) {
      // Saqlab bo'lmasa ham ilova ishlayveradi.
      debugPrint('Kesh yozilmadi ($key): $e');
    }
  }

  static Future<Object?> _read(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final text = prefs.getString('$_prefix$key');
      return text == null ? null : jsonDecode(text);
    } catch (_) {
      return null;
    }
  }
}

extension CacheFor on Ref {
  /// Sahifadan chiqilgandan keyin ham natija [duration] davomida xotirada
  /// turadi: orqaga qaytganda qayta yuklanmaydi.
  void cacheFor(Duration duration) {
    final link = keepAlive();
    Timer? timer;
    onCancel(() => timer = Timer(duration, link.close));
    onResume(() => timer?.cancel());
    onDispose(() => timer?.cancel());
  }
}

import 'package:latlong2/latlong.dart';

class Restaurant {
  const Restaurant({
    required this.id,
    required this.name,
    required this.rating,
    this.description,
    this.imageUrl,
    this.address,
    this.openTime,
    this.closeTime,
    this.lat,
    this.lng,
    this.isActive = true,
    this.ownerEmail,
    this.kind = 'restaurant',
    this.deliveryTime,
    this.ratingCount = 0,
    this.verificationStatus = 'approved',
  });

  final String id;
  final String name;
  final double rating;
  final String? description;
  final String? imageUrl;
  final String? address;
  final String? openTime;
  final String? closeTime;
  final double? lat;
  final double? lng;
  final bool isActive;
  final String? ownerEmail;

  /// 'restaurant' yoki 'shop'.
  final String kind;
  final String? deliveryTime;
  final int ratingCount;

  /// 'pending', 'approved' yoki 'rejected'.
  final String verificationStatus;

  bool get isShop => kind == 'shop';

  LatLng? get location =>
      (lat != null && lng != null) ? LatLng(lat!, lng!) : null;

  /// "09:00 - 23:00"
  String? get workingHours {
    if (openTime == null || closeTime == null) return null;
    return '${_hm(openTime!)} - ${_hm(closeTime!)}';
  }

  static String _hm(String t) => t.length >= 5 ? t.substring(0, 5) : t;

  /// Ish vaqti bo'yicha hozir ochiqmi. Vaqt kiritilmagan bo'lsa null.
  /// Tundan o'tadigan jadval (masalan 18:00 - 02:00) ham hisobga olinadi.
  bool? isOpenAt(DateTime now) {
    final open = _minutes(openTime);
    final close = _minutes(closeTime);
    if (open == null || close == null) return null;
    final t = now.hour * 60 + now.minute;
    if (open == close) return true;
    return open < close ? t >= open && t < close : t >= open || t < close;
  }

  /// Yopilish vaqti "23:00" ko'rinishida.
  String? get closesAt => closeTime == null ? null : _hm(closeTime!);

  static int? _minutes(String? hm) {
    if (hm == null) return null;
    final parts = hm.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  /// Mehmon (anon) ham o'qiy oladigan ustunlar: katalog so'rovlarida `*`
  /// o'rniga. owner_id, owner_email va commission_percent bu yerda yo'q:
  /// ular anon uchun yopiq (06-migratsiya), faqat hamkor/admin so'raydi.
  static const selectColumns =
      'id, name, rating, description, image_url, address, open_time, '
      'close_time, lat, lng, is_active, kind, delivery_time, rating_count, '
      'verification_status';

  factory Restaurant.fromMap(Map<String, dynamic> map) {
    return Restaurant(
      id: map['id'] as String,
      name: map['name'] as String,
      rating: (map['rating'] as num?)?.toDouble() ?? 0,
      description: map['description'] as String?,
      imageUrl: map['image_url'] as String?,
      address: map['address'] as String?,
      openTime: map['open_time'] as String?,
      closeTime: map['close_time'] as String?,
      lat: (map['lat'] as num?)?.toDouble(),
      lng: (map['lng'] as num?)?.toDouble(),
      isActive: map['is_active'] as bool? ?? true,
      ownerEmail: map['owner_email'] as String?,
      kind: map['kind'] as String? ?? 'restaurant',
      deliveryTime: map['delivery_time'] as String?,
      ratingCount: (map['rating_count'] as num?)?.toInt() ?? 0,
      verificationStatus: map['verification_status'] as String? ?? 'approved',
    );
  }
}

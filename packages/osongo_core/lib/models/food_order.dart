import 'package:latlong2/latlong.dart';

enum OrderStatus {
  pending('pending', 'Yangi'),
  accepted('accepted', 'Tasdiqlandi'),
  preparing('preparing', 'Tayyorlanmoqda'),
  readyForPickup('ready_for_pickup', 'Tayyor, kuryer kutilmoqda'),
  courierAssigned('courier_assigned', 'Kuryer tayinlandi'),
  pickedUp('picked_up', 'Kuryer olib ketdi'),
  onTheWay('on_the_way', "Kuryer yo'lda"),
  delivered('delivered', 'Yetkazildi'),
  cancelled('cancelled', 'Bekor qilindi'),
  rejected('rejected', 'Rad etildi');

  const OrderStatus(this.value, this.label);

  final String value;
  final String label;

  static OrderStatus fromString(String? v) => OrderStatus.values.firstWhere(
    (s) => s.value == v,
    orElse: () => OrderStatus.pending,
  );

  bool get isCancellable =>
      this == OrderStatus.pending || this == OrderStatus.accepted;

  bool get isFailed =>
      this == OrderStatus.cancelled || this == OrderStatus.rejected;

  bool get isActive => this != OrderStatus.delivered && !isFailed;

  /// Kuzatuv chizig'idagi bosqich: Buyurtma, Tayyor, Yo'lda, Yetkazildi.
  int get trackingStep => switch (this) {
    OrderStatus.readyForPickup || OrderStatus.courierAssigned => 1,
    OrderStatus.pickedUp || OrderStatus.onTheWay => 2,
    OrderStatus.delivered => 3,
    _ => 0,
  };

  /// Mijozga ko'rsatiladigan sarlavha.
  String get headline => switch (this) {
    OrderStatus.pending => 'Buyurtma yuborildi',
    OrderStatus.accepted => 'Buyurtma qabul qilindi',
    OrderStatus.preparing => 'Buyurtmangiz tayyorlanmoqda',
    OrderStatus.readyForPickup => 'Buyurtma tayyor!',
    OrderStatus.courierAssigned => 'Kuryer olib ketishga bormoqda',
    OrderStatus.pickedUp || OrderStatus.onTheWay => "Buyurtmangiz yo'lda!",
    OrderStatus.delivered => 'Buyurtma yetkazildi',
    OrderStatus.cancelled || OrderStatus.rejected => label,
  };
}

class FoodOrder {
  const FoodOrder({
    required this.id,
    required this.status,
    required this.addressText,
    required this.phone,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    required this.createdAt,
    this.restaurantId,
    this.restaurantName,
    this.restaurantAddress,
    this.restaurantLat,
    this.restaurantLng,
    this.note,
    this.courierId,
    this.lat,
    this.lng,
    this.commission = 0,
  });

  final String id;
  final OrderStatus status;
  final String addressText;
  final String phone;
  final int subtotal;
  final int deliveryFee;
  final int total;
  final DateTime createdAt;
  final String? restaurantId;
  final String? restaurantName;
  final String? restaurantAddress;
  final double? restaurantLat;
  final double? restaurantLng;
  final String? note;
  final String? courierId;
  final double? lat;
  final double? lng;

  /// Platforma komissiyasi (yetkazilgach server hisoblaydi).
  final int commission;

  LatLng? get restaurantLocation =>
      (restaurantLat != null && restaurantLng != null)
      ? LatLng(restaurantLat!, restaurantLng!)
      : null;

  LatLng? get destination =>
      (lat != null && lng != null) ? LatLng(lat!, lng!) : null;

  /// [FoodOrder.fromMap] o'qiydigan ustunlar: ro'yxat so'rovlarida `*` o'rniga.
  static const selectColumns =
      'id, status, address_text, phone, note, subtotal, delivery_fee, total, '
      'created_at, restaurant_id, courier_id, lat, lng, commission_amount, '
      'restaurants(name,address,lat,lng)';

  /// Kuryer olmagan buyurtmada mijoz manzili o'rniga ko'rsatiladigan matn.
  static const hiddenAddress = "Buyurtmani olgach ko'rinadi";

  /// `available_orders()` RPC qatori: mijoz telefoni, manzili va koordinatasi
  /// server tomonidan qaytarilmaydi, ular kuryer buyurtmani olgach ochiladi.
  factory FoodOrder.fromAvailableMap(Map<String, dynamic> map) {
    final total = (map['total'] as num).toInt();
    final fee = (map['delivery_fee'] as num?)?.toInt() ?? 0;
    return FoodOrder(
      id: map['id'] as String,
      status: OrderStatus.readyForPickup,
      addressText: hiddenAddress,
      phone: '',
      subtotal: total - fee,
      deliveryFee: fee,
      total: total,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
      restaurantId: map['restaurant_id'] as String?,
      restaurantName: map['restaurant_name'] as String?,
      restaurantAddress: map['restaurant_address'] as String?,
      restaurantLat: (map['restaurant_lat'] as num?)?.toDouble(),
      restaurantLng: (map['restaurant_lng'] as num?)?.toDouble(),
    );
  }

  factory FoodOrder.fromMap(Map<String, dynamic> map) {
    final restaurant = map['restaurants'];
    final r = restaurant is Map<String, dynamic> ? restaurant : null;
    return FoodOrder(
      id: map['id'] as String,
      status: OrderStatus.fromString(map['status'] as String?),
      addressText: map['address_text'] as String,
      phone: map['phone'] as String,
      note: map['note'] as String?,
      subtotal: (map['subtotal'] as num).toInt(),
      deliveryFee: (map['delivery_fee'] as num).toInt(),
      total: (map['total'] as num).toInt(),
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
      restaurantId: map['restaurant_id'] as String?,
      restaurantName: r?['name'] as String?,
      restaurantAddress: r?['address'] as String?,
      restaurantLat: (r?['lat'] as num?)?.toDouble(),
      restaurantLng: (r?['lng'] as num?)?.toDouble(),
      courierId: map['courier_id'] as String?,
      lat: (map['lat'] as num?)?.toDouble(),
      lng: (map['lng'] as num?)?.toDouble(),
      commission: (map['commission_amount'] as num?)?.toInt() ?? 0,
    );
  }
}

class OrderLine {
  const OrderLine({
    required this.name,
    required this.price,
    required this.quantity,
  });

  final String name;
  final int price;
  final int quantity;

  int get total => price * quantity;

  factory OrderLine.fromMap(Map<String, dynamic> map) {
    return OrderLine(
      name: map['name_snapshot'] as String,
      price: (map['price_snapshot'] as num).toInt(),
      quantity: (map['quantity'] as num).toInt(),
    );
  }
}

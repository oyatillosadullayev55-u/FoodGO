import '../../features/auth/data/user_profile.dart';
import '../router/app_router.dart';

/// OsonGo oltita alohida ilovadan iborat (`apps/` papkasi). Hammasi bitta
/// Supabase bazasi orqali bir-biri bilan ishlaydi. Qaysi ilova ishlayotgani
/// ilova ishga tushganda bir marta belgilanadi.
enum AppFlavor {
  /// Mijozlar: katalog, savat, buyurtma. Ro'yxatdan o'tish faqat shu yerda.
  customer('OsonGo', 'OSONGO'),

  /// Restoran egalari: buyurtmalar, menyu, daromad.
  restaurant('OsonGo Restoran', 'OSONGO RESTORAN'),

  /// Magazin egalari: buyurtmalar, mahsulot va ombor, savdo.
  shop('OsonGo Magazin', 'OSONGO MAGAZIN'),

  /// Ustalar: xizmat so'rovlari, ish holati, daromad, baholar.
  master('OsonGo Usta', 'OSONGO USTA'),

  /// Kuryerlar: yetkazish vazifalari, xarita, daromad.
  courier('OsonGo Kuryer', 'OSONGO KURYER'),

  /// Super Admin boshqaruv paneli.
  admin('OsonGo Admin', 'OSONGO ADMIN');

  const AppFlavor(this.appName, this.badge);

  /// Telefon ekranidagi ilova nomi.
  final String appName;

  /// Splash sahifasidagi qisqa yozuv.
  final String badge;

  static AppFlavor current = AppFlavor.customer;

  /// Shu rol qaysi ilovadan foydalanadi.
  static AppFlavor forRole(UserRole role) => switch (role) {
    UserRole.customer => AppFlavor.customer,
    UserRole.restaurant => AppFlavor.restaurant,
    UserRole.shop => AppFlavor.shop,
    UserRole.master => AppFlavor.master,
    UserRole.courier => AppFlavor.courier,
    UserRole.admin => AppFlavor.admin,
  };

  /// Shu ilovaning bosh sahifasi. Har ilovada faqat o'z sahifalari bor,
  /// shuning uchun boshqa ilovaning paneliga yo'naltirilmaydi.
  String get homeRoute => switch (this) {
    AppFlavor.customer => AppRoutes.customerHome,
    AppFlavor.restaurant || AppFlavor.shop => AppRoutes.restaurantHome,
    AppFlavor.master => AppRoutes.masterHome,
    AppFlavor.courier => AppRoutes.courierHome,
    AppFlavor.admin => AppRoutes.adminHome,
  };

  /// MaterialApp sarlavhasi (brauzer oynasida ko'rinadi).
  String get appTitle =>
      this == AppFlavor.customer ? 'OsonGo — barchasi bir ilovada' : appName;

  String get loginSubtitle => switch (this) {
    AppFlavor.customer => 'Hisobingizga kiring',
    AppFlavor.admin => 'Administrator hisobi bilan kiring',
    _ => 'Hamkor hisobingiz bilan kiring',
  };

  /// Faqat mijoz ilovasida o'zi ro'yxatdan o'tish mumkin.
  bool get allowsRegistration => this == AppFlavor.customer;

  /// Faqat mijoz ilovasida kirmasdan katalogni ko'rish mumkin.
  bool get allowsGuest => this == AppFlavor.customer;

  /// Faqat mijoz ilovasida birinchi ochilganda tanishtiruv ko'rsatiladi.
  bool get showsOnboarding => this == AppFlavor.customer;

  /// Bu ilova shu foydalanuvchi uchunmi?
  bool accepts(UserProfile p) {
    if (forRole(p.role) == this) return true;
    // Restoranga egasi sifatida biriktirilgan, lekin roli hali yangilanmagan
    // hisob restoran ilovasiga kira oladi (eski o'rnatishlar uchun).
    return this == AppFlavor.restaurant &&
        p.role == UserRole.customer &&
        p.ownsRestaurant;
  }

  /// Noto'g'ri ilovaga kirgan foydalanuvchiga qaysi ilova kerakligini aytadi.
  String wrongAppMessage(UserRole role) {
    final target = forRole(role).appName;
    if (role == UserRole.customer) {
      return 'Bu ilova hamkorlar uchun. Buyurtma berish uchun "$target" '
          'ilovasidan foydalaning.';
    }
    return 'Bu hisob ${role.label.toLowerCase()} uchun. "$target" '
        'ilovasidan foydalaning.';
  }
}

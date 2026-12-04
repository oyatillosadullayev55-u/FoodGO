/// Dizayn tizimi o'lchamlari. Figma'dagi "Layout" o'zgaruvchilari bilan
/// bir xil nomlangan (spacing/*, radius/*): Figma faylida har tokenning
/// kod sintaksisi shu yerdagi nomni ko'rsatadi.
///
/// Figma: https://www.figma.com/design/doP5ImwkCqzK6Q0YoCvEE2
library;

/// Oraliqlar (4/8 px setkasi).
abstract final class AppSpace {
  /// Belgi va matn orasidagi kichik oraliq.
  static const double xs = 4;

  /// Yaqin elementlar, tugma ichidagi ikonka.
  static const double sm = 8;

  /// Karta ichki chegarasi, maydonlar orasi, ekran chetlari.
  static const double md = 16;

  /// Bo'limlar orasi.
  static const double lg = 24;

  /// Katta ajratuvchi (tanishtiruv, sarlavha bloklari).
  static const double xl = 32;
}

/// Burchak radiuslari.
abstract final class AppRadius {
  /// Kichik belgi va ichki rasm.
  static const double sm = 8;

  /// Kiritish maydoni, ro'yxat qatori, mahsulot rasmi.
  static const double md = 12;

  /// Karta, katalog katakchasi.
  static const double lg = 16;

  /// Banner, pastdan chiqadigan oyna, profil sarlavhasi.
  static const double xl = 24;

  /// Chip, holat belgisi, asosiy tugma.
  static const double full = 999;
}

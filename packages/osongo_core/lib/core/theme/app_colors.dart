import 'package:flutter/material.dart';

/// OsonGo dizayn tizimi ("Hyper-Commerce Modern", Google Stitch).
class AppColors {
  // Brend binafsha
  static const primary = Color(0xFF5B21B6); // Asosiy tugmalar, faol holat
  static const primaryDark = Color(0xFF420093); // Bosilgan holat, gradient
  static const primaryLight = Color(0xFF7C3AED); // Gradient oxiri
  static const primarySoft = Color(0xFFF5F3FF); // Mayin fon / chip
  /// Ikkinchi darajali tugma chegarasi.
  static const primaryBorder = Color(0xFFDDD6FE);

  /// Tungi fonda brend urg'usi (matn, ikonka): [primary] u yerda past kontrastli.
  static const primaryOnDark = primaryBorder;

  /// Indigo: faol tab, kategoriya belgilari, kichik urg'ular.
  static const secondary = Color(0xFF4F46E5);
  static const secondarySoft = Color(0xFFEEF2FF);

  /// To'q binafsha kartalar (bugungi daromad va boshqalar).
  static const ink = Color(0xFF2E1065);

  /// [primary] va gradient ustidagi matn va ikonkalar.
  static const onPrimary = Colors.white;

  // Matn va fonlar
  static const dark = Color(0xFF0F172A); // Asosiy matn
  static const grey = Color(0xFF64748B); // Ikkinchi darajali matn
  static const greyMuted = Color(0xFF94A3B8); // Faol bo'lmagan ikonka
  static const greyLight = Color(0xFFF1F5F9); // Mayin fon
  static const chipText = Color(0xFF475569); // Chip matni (yorug' rejim)
  static const borderLight = Color(0xFFE2E8F0); // Chegaralar
  static const cardBorder = Color(0xFFF1F5F9); // Karta chegarasi
  static const field = Color(0xFFF8FAFC); // Kiritish maydoni foni
  static const scaffold = Color(0xFFFAF8FF);

  // Urg'u ranglari
  static const accentRed = Color(0xFFEF4444);
  static const accentPurple = Color(0xFF7C3AED);
  static const accentGold = Color(0xFFF59E0B); // Yulduzcha
  static const accentBlue = Color(0xFF4F46E5);

  static const success = Color(0xFF10B981);
  static const successSoft = Color(0xFFDCFCE7);
  static const successText = Color(0xFF15803D);
  static const warning = Color(0xFFF59E0B);
  static const warningSoft = Color(0xFFFEF3C7);
  static const warningText = Color(0xFFB45309);
  static const error = Color(0xFFEF4444);
  static const errorSoft = Color(0xFFFEF2F2);
  static const errorBorder = Color(0xFFFECACA);

  /// Yalpiz: "bepul yetkazish", reyting kabi ijobiy belgilar.
  static const mint = Color(0xFF6FFBBE);
  static const mintText = Color(0xFF005236);

  // Tungi rejim
  static const darkBg = Color(0xFF0F0C1D);
  static const darkSurface = Color(0xFF1A1630);
  static const darkSurfaceElevated = Color(0xFF262041);

  static const brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, primaryLight],
  );

  /// 2-daraja: mahsulot, usta va do'kon kartalari.
  static const cardShadow = [
    BoxShadow(
      color: Color(0x0F5B21B6),
      blurRadius: 16,
      spreadRadius: -2,
      offset: Offset(0, 4),
    ),
    BoxShadow(
      color: Color(0x0A0F172A),
      blurRadius: 6,
      spreadRadius: -1,
      offset: Offset(0, 2),
    ),
  ];

  /// 3-daraja: pastki menyu, modal oynalar.
  static const overlayShadow = [
    BoxShadow(
      color: Color(0x1F5B21B6),
      blurRadius: 32,
      spreadRadius: -4,
      offset: Offset(0, 12),
    ),
    BoxShadow(
      color: Color(0x0F0F172A),
      blurRadius: 12,
      spreadRadius: -2,
      offset: Offset(0, 4),
    ),
  ];

  /// Asosiy tugma atrofidagi binafsha nur.
  static const primaryGlow = [
    BoxShadow(
      color: Color(0x595B21B6),
      blurRadius: 20,
      spreadRadius: -4,
      offset: Offset(0, 8),
    ),
  ];
}

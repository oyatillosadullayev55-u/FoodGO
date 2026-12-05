import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'ui.dart' show MinTapTarget;

/// Savatdagi miqdorni o'zgartiruvchi binafsha "pill".
///
/// Ko'rinishi 40 px balandlikda, har bir tugmaning bosish maydoni esa
/// 48x48: [MinTapTarget] yuqori va pastdagi 4 px ni ham tugmaga uzatadi.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.quantity,
    required this.onMinus,
    required this.onPlus,
  });

  final int quantity;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  /// Stepperning to'liq kengligi: joy ajratuvchi widgetlar uchun.
  static const double width = _buttonWidth * 2 + _valueWidth;

  /// Bosish maydoni balandligi (ko'rinishi [visualHeight]).
  static const double height = kMinInteractiveDimension;
  static const double visualHeight = 40;
  static const double _buttonWidth = kMinInteractiveDimension;
  static const double _valueWidth = 24;

  @override
  Widget build(BuildContext context) {
    // Material: InkWell to'lqini binafsha fon ustida ko'rinsin.
    return MinTapTarget(
      minSize: const Size(width, height),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.35),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: AppColors.primary,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _button(Icons.remove, 'Kamaytirish', onMinus),
              SizedBox(
                width: _valueWidth,
                child: Text(
                  '$quantity',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  semanticsLabel: 'Miqdor: $quantity',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: AppColors.onPrimary,
                  ),
                ),
              ),
              _button(Icons.add, "Ko'paytirish", onPlus),
            ],
          ),
        ),
      ),
    );
  }

  Widget _button(IconData icon, String label, VoidCallback onTap) {
    // excludeSemantics InkWell amalini yashiradi, shuning uchun onTap
    // shu yerda ham beriladi: TalkBack/VoiceOver ikki marta bosish ishlaydi.
    return Semantics(
      button: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          width: _buttonWidth,
          height: visualHeight,
          child: Icon(icon, size: 18, color: AppColors.onPrimary),
        ),
      ),
    );
  }
}

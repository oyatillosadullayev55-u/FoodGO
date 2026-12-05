import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Savatdagi miqdorni o'zgartiruvchi binafsha "pill".
///
/// Har bir tugma kamida 44x40: barmoq bilan bosish oson bo'lsin.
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
  static const double height = 40;
  static const double _buttonWidth = 44;
  static const double _valueWidth = 24;

  @override
  Widget build(BuildContext context) {
    // Material: InkWell to'lqini binafsha fon ustida ko'rinsin.
    return DecoratedBox(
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
    );
  }

  Widget _button(IconData icon, String label, VoidCallback onTap) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          width: _buttonWidth,
          height: height,
          child: Icon(icon, size: 18, color: AppColors.onPrimary),
        ),
      ),
    );
  }
}

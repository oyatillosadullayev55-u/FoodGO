import 'package:flutter/material.dart';

/// Katta ekranlarda kontentni markazga moslash uchun cheklovchi ramka.
class ContentFrame extends StatelessWidget {
  const ContentFrame({super.key, required this.child, this.maxWidth = 760})
    : _bar = false;

  /// Pastki panel (bottomNavigationBar) uchun: faqat o'z balandligicha joy
  /// oladi. Oddiy [ContentFrame] u yerda butun ekranni egallab, sahifa
  /// mazmunini yopib qo'yadi.
  const ContentFrame.bar({super.key, required this.child, this.maxWidth = 760})
    : _bar = true;

  final Widget child;
  final double maxWidth;
  final bool _bar;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: _bar ? 1 : null,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

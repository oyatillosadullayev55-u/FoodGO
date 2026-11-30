import 'package:flutter/material.dart';

import '../../core/errors/error_mapper.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/money.dart';
import '../../models/food_order.dart';

/// Kuryer mijozdan olgan 4 xonali kodni kiritadi.
///
/// [onSubmit] null qaytarsa buyurtma yetkazilgan, son qaytarsa kod noto'g'ri
/// va shuncha urinish qolgan. Natija: true — topshirildi.
Future<bool?> showPinHandoverDialog(
  BuildContext context, {
  required FoodOrder order,
  required Future<int?> Function(String code) onSubmit,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => PinHandoverSheet(order: order, onSubmit: onSubmit),
  );
}

class PinHandoverSheet extends StatefulWidget {
  const PinHandoverSheet({
    super.key,
    required this.order,
    required this.onSubmit,
  });

  final FoodOrder order;
  final Future<int?> Function(String code) onSubmit;

  @override
  State<PinHandoverSheet> createState() => _PinHandoverSheetState();
}

class _PinHandoverSheetState extends State<PinHandoverSheet> {
  static const _length = 4;
  String _code = '';
  bool _busy = false;
  String? _error;

  void _press(String digit) {
    if (_busy || _code.length >= _length) return;
    setState(() {
      _code += digit;
      _error = null;
    });
    if (_code.length == _length) _submit();
  }

  void _erase() {
    if (_busy || _code.isEmpty) return;
    setState(() => _code = _code.substring(0, _code.length - 1));
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    try {
      final left = await widget.onSubmit(_code);
      if (!mounted) return;
      if (left == null) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Buyurtma topshirildi')));
        return;
      }
      setState(() {
        _busy = false;
        _code = '';
        _error = left > 0
            ? "PIN kod noto'g'ri. Yana $left marta urinish mumkin."
            : "PIN kod noto'g'ri. Urinishlar tugadi: dispetcherga murojaat qiling.";
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _code = '';
        _error = friendlyError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final o = widget.order;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Buyurtmani topshirish',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'Mijozdan ilovasidagi 4 xonali PIN kodni so\'rang va kiriting. '
              'Naqd: ${formatSom(o.total)}.',
              style: const TextStyle(color: AppColors.grey, height: 1.4),
            ),
            const SizedBox(height: 18),
            Semantics(
              label: 'Kiritilgan raqamlar: ${_code.length} dan $_length',
              child: Row(
                children: [
                  for (var i = 0; i < _length; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        height: 64,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkSurfaceElevated
                              : AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            width: 2,
                            color: _error != null
                                ? AppColors.error
                                : i == _code.length
                                ? AppColors.primary
                                : Colors.transparent,
                          ),
                        ),
                        child: Text(
                          i < _code.length ? _code[i] : '',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 40,
              child: _busy
                  ? const Center(child: CircularProgressIndicator())
                  : Text(
                      _error ?? '${_code.length}/$_length raqam kiritildi',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: _error != null
                            ? AppColors.error
                            : AppColors.grey,
                        fontWeight: _error != null
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
            ),
            const SizedBox(height: 6),
            _Keypad(onDigit: _press, onErase: _erase),
          ],
        ),
      ),
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({required this.onDigit, required this.onErase});

  final ValueChanged<String> onDigit;
  final VoidCallback onErase;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Widget key(Widget child, VoidCallback onTap, {String? label}) => Expanded(
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: Material(
          color: isDark ? AppColors.darkSurface : AppColors.greyLight,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Semantics(
              button: true,
              label: label,
              child: SizedBox(height: 54, child: Center(child: child)),
            ),
          ),
        ),
      ),
    );
    Widget digit(String d) => key(
      Text(
        d,
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
      ),
      () => onDigit(d),
    );

    return Column(
      children: [
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(children: [for (final d in row) digit(d)]),
        Row(
          children: [
            const Expanded(child: SizedBox()),
            digit('0'),
            key(
              const Icon(Icons.backspace_outlined),
              onErase,
              label: "O'chirish",
            ),
          ],
        ),
      ],
    );
  }
}

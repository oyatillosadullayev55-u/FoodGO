import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import 'orders_providers.dart';

/// Mijozga ko'rinadigan 4 xonali topshirish kodi.
/// Kuryer buyurtmani faqat shu kod bilan "Yetkazildi" qila oladi.
class DeliveryPinCard extends ConsumerWidget {
  const DeliveryPinCard({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = ref.watch(deliveryCodeProvider(orderId)).asData?.value;
    if (code == null) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.primaryOnDark : AppColors.primary;

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.primarySoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? AppColors.darkSurfaceElevated
              : AppColors.primaryBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lock_outline_rounded, color: accent, size: 20),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Topshirish kodi',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Semantics(
            label: 'Topshirish kodi ${code.split('').join(' ')}',
            excludeSemantics: true,
            child: Row(
              children: [
                for (var i = 0; i < code.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      height: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurfaceElevated
                            : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: isDark ? null : AppColors.cardShadow,
                      ),
                      child: Text(
                        code[i],
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: accent,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            "Buyurtmani qo'lingizga olganingizdan keyingina kodni kuryerga "
            "ayting. Uni hech kimga oldindan bermang.",
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/ui.dart';
import '../../../models/restaurant.dart';
import '../../marketplace/marketplace_providers.dart';
import 'restaurants_page.dart' show storeImage;

/// Katalogdagi katta do'kon kartasi (Figma: "01 Restoranlar katalogi").
///
/// Rasm ustida yetkazish vaqti va sevimlilar tugmasi, pastda nom, reyting,
/// tavsif hamda "Ochiq · 23:00 gacha" holati.
class StoreListCard extends ConsumerWidget {
  const StoreListCard({super.key, required this.store, this.now});

  final Restaurant store;

  /// Testlar uchun: ochiq/yopiqni shu vaqt bo'yicha hisoblaydi.
  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorite = ref.watch(
      favoritesProvider.select((f) => f.contains(store.id)),
    );
    final open = store.isOpenAt(now ?? DateTime.now());
    final subtitle = [
      if (store.description?.trim().isNotEmpty ?? false) store.description!,
      if (store.address?.trim().isNotEmpty ?? false) store.address!,
    ].join(' · ');

    return SoftCard(
      padding: EdgeInsets.zero,
      onTap: () => context.push(AppRoutes.restaurantPath(store.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 2,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AppImage(
                  storeImage(store),
                  fallbackIcon: Icons.storefront_rounded,
                ),
                if (store.deliveryTime != null)
                  Positioned(
                    left: AppSpace.md - 4,
                    top: AppSpace.md - 4,
                    child: ImagePill(
                      icon: Icons.timer_outlined,
                      label: store.deliveryTime!,
                    ),
                  ),
                // Ko'rinishi 40x40 oq doira, bosish maydoni 48x48 (padded).
                Positioned(
                  right: AppSpace.xs,
                  top: AppSpace.xs,
                  child: IconButton(
                    tooltip: favorite
                        ? 'Sevimlidan olish'
                        : "Sevimliga qo'shish",
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      minimumSize: const Size.square(40),
                      fixedSize: const Size.square(40),
                      tapTargetSize: MaterialTapTargetSize.padded,
                    ),
                    onPressed: () =>
                        ref.read(favoritesProvider.notifier).toggle(store.id),
                    icon: Icon(
                      favorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      size: 20,
                      color: favorite ? AppColors.accentRed : AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpace.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        store.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpace.sm),
                    RatingPill(store.rating, count: store.ratingCount),
                  ],
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.grey,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpace.sm),
                Wrap(
                  spacing: AppSpace.sm,
                  runSpacing: AppSpace.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (open != null)
                      OpenStatePill(open: open, closesAt: store.closesAt),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.delivery_dining_outlined,
                          size: 15,
                          color: AppColors.grey,
                        ),
                        const SizedBox(width: AppSpace.xs),
                        Text(
                          'Yetkazish ${formatSom(kDeliveryFee)}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.grey,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "● Ochiq · 23:00 gacha" yoki "● Yopiq".
class OpenStatePill extends StatelessWidget {
  const OpenStatePill({super.key, required this.open, this.closesAt});

  final bool open;
  final String? closesAt;

  @override
  Widget build(BuildContext context) {
    final label = open
        ? (closesAt == null ? 'Ochiq' : 'Ochiq · $closesAt gacha')
        : 'Hozir yopiq';
    final color = open ? AppColors.successText : AppColors.error;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: open ? AppColors.successSoft : AppColors.errorSoft,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 7, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

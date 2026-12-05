import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/food_images.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/quantity_stepper.dart';
import '../../../core/widgets/ui.dart';
import '../../../models/product.dart';
import '../../../models/restaurant.dart';
import '../cart/cart_actions.dart';
import '../cart/cart_provider.dart';

/// Mahsulot rasmi: magazinda faqat o'z rasmi, restoranda nomiga qarab
/// taom rasmi tanlanadi.
String? productImage(Restaurant? store, Product product) =>
    store?.isShop ?? false
    ? product.imageUrl
    : FoodImages.getProductImage(
        product.name,
        product.categoryName,
        product.imageUrl,
      );

/// Menyudagi taom yoki mahsulot (Figma: "02 Restoran sahifasi").
///
/// Chapda nom, tavsif va narx; o'ngda rasm, uning burchagida "+" tugmasi.
/// Savatda bo'lsa "+" o'rniga − 2 + hisoblagich chiqadi.
class ProductTile extends ConsumerWidget {
  const ProductTile({
    super.key,
    required this.restaurant,
    required this.product,
  });

  final Restaurant restaurant;
  final Product product;

  static const _imageSize = 96.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qty = ref.watch(cartProvider.select((c) => c.quantityOf(product.id)));
    final cart = ref.read(cartProvider.notifier);
    final unavailable = !product.isAvailable || product.isSoldOut;

    final Widget action;
    if (unavailable) {
      action = const ImagePill(
        label: 'Tugagan',
        color: AppColors.greyLight,
        textColor: AppColors.grey,
      );
    } else if (qty == 0) {
      // Ko'rinishi 40x40 doira, bosish maydoni 48x48 (padded).
      action = IconButton(
        tooltip: "Savatga qo'shish",
        style: IconButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          elevation: 3,
          shadowColor: AppColors.primary.withValues(alpha: 0.5),
          minimumSize: const Size.square(40),
          fixedSize: const Size.square(40),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
        onPressed: () => addProductToCart(context, ref, restaurant, product),
        icon: const Icon(Icons.add_rounded),
      );
    } else {
      action = QuantityStepper(
        quantity: qty,
        onMinus: () => cart.decrement(product.id),
        onPlus: () => cart.add(restaurant, product),
      );
    }

    return Opacity(
      opacity: unavailable ? 0.5 : 1,
      child: SoftCard(
        margin: const EdgeInsets.only(bottom: AppSpace.md - 4),
        padding: const EdgeInsets.all(AppSpace.md - 2),
        onTap: unavailable || qty > 0
            ? null
            : () => addProductToCart(context, ref, restaurant, product),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15.5,
                      height: 1.25,
                    ),
                  ),
                  if (product.description?.isNotEmpty ?? false) ...[
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      product.description!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpace.sm),
                  Text(
                    formatSom(product.price),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15.5,
                    ),
                  ),
                  if (restaurant.isShop && product.stock != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      unavailable
                          ? 'Omborda qolmagan'
                          : 'Omborda: ${product.stock}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.grey,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpace.md - 4),
            SizedBox(
              // Stepper (48x48 bosish maydoni) rasm kengligidan biroz
              // chiqadi; ko'rinadigan pill rasm ostidan 24 px pastda tugaydi,
              // qolgan 4 px faqat bosish maydoni.
              width: qty > 0 ? QuantityStepper.width : _imageSize + 6,
              height:
                  _imageSize +
                  (qty > 0
                      ? 24 +
                            (QuantityStepper.height -
                                    QuantityStepper.visualHeight) /
                                2
                      : 8),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // O'ngdan doimiy masofada: stepper paydo bo'lganda ham
                  // rasmlar qatorlar bo'ylab bir chiziqda qoladi.
                  Positioned(
                    top: 0,
                    right: 6,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: SizedBox.square(
                        dimension: _imageSize,
                        child: AppImage(
                          productImage(restaurant, product),
                          fallbackIcon: restaurant.isShop
                              ? Icons.inventory_2_rounded
                              : Icons.fastfood_rounded,
                        ),
                      ),
                    ),
                  ),
                  Positioned(right: 0, bottom: 0, child: action),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

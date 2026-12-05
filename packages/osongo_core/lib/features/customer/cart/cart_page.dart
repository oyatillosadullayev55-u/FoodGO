import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/content_frame.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/quantity_stepper.dart';
import '../../../core/widgets/ui.dart';
import '../../../models/cart_item.dart';
import '../../../models/restaurant.dart';
import '../products/product_tile.dart' show productImage;
import '../../auth/providers/auth_providers.dart';
import 'cart_provider.dart';

class CartPage extends ConsumerWidget {
  const CartPage({super.key});

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Savatni tozalaysizmi?'),
        content: const Text("Barcha taomlar savatdan o'chiriladi."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Yo'q"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Tozalash'),
          ),
        ],
      ),
    );
    if (ok == true) ref.read(cartProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final notifier = ref.read(cartProvider.notifier);

    if (cart.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Savat')),
        body: EmptyView(
          icon: Icons.shopping_basket_outlined,
          title: "Savatingiz bo'sh",
          message:
              "Restoran yoki magazindan mahsulot tanlang va buyurtma bering.",
          actionLabel: "Restoranlarga o'tish",
          onAction: () => context.go(AppRoutes.restaurants),
        ),
      );
    }

    final total = cart.subtotal + kDeliveryFee;
    final store = cart.restaurant;

    void checkout() {
      final session = ref.read(supabaseProvider).auth.currentSession;
      if (session == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "Buyurtma berish uchun tizimga kiring yoki ro'yxatdan o'ting.",
            ),
          ),
        );
        context.push(AppRoutes.login);
        return;
      }
      context.push(AppRoutes.customerCheckout);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Savat'),
        actions: [
          TextButton(
            onPressed: () => _confirmClear(context, ref),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Tozalash'),
          ),
        ],
      ),
      body: ContentFrame(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.md,
            AppSpace.xs,
            AppSpace.md,
            AppSpace.lg,
          ),
          children: [
            // Do'kon
            SoftCard(
              onTap: store == null
                  ? null
                  : () => context.push(AppRoutes.restaurantPath(store.id)),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Icon(
                      store?.isShop ?? false
                          ? Icons.shopping_bag_rounded
                          : Icons.storefront_rounded,
                      color: AppColors.onPrimary,
                    ),
                  ),
                  const SizedBox(width: AppSpace.md - 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          store?.name ?? "Do'kon",
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          '${store?.deliveryTime ?? '30–40 daqiqa'}da yetkaziladi',
                          style: const TextStyle(
                            color: AppColors.grey,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    'Menyu',
                    style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.primaryOnDark
                          : AppColors.secondary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.md),

            // Mahsulotlar
            SoftCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < cart.items.length; i++) ...[
                    if (i > 0)
                      const Divider(
                        height: 1,
                        indent: AppSpace.md,
                        endIndent: AppSpace.md,
                      ),
                    _CartLine(
                      item: cart.items[i],
                      store: store,
                      onRemove: () => notifier.remove(cart.items[i].product.id),
                      onMinus: () =>
                          notifier.decrement(cart.items[i].product.id),
                      onPlus: () => notifier.add(store!, cart.items[i].product),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            const Text(
              "O'chirish uchun mahsulotni chapga suring",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, color: AppColors.greyMuted),
            ),
            const SizedBox(height: AppSpace.md - 4),

            // Yetkazish va to'lov
            const SoftCard(
              child: Column(
                children: [
                  _InfoRow(
                    icon: Icons.location_on_outlined,
                    caption: 'Yetkazish manzili',
                    value: 'Keyingi qadamda xaritada belgilanadi',
                  ),
                  SizedBox(height: AppSpace.md - 4),
                  _InfoRow(
                    icon: Icons.payments_outlined,
                    caption: "To'lov",
                    value: 'Naqd — kuryerga',
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.md),

            // Hisob
            SoftCard(
              child: Column(
                children: [
                  SummaryRow(
                    label: 'Mahsulotlar (${cart.count} ta)',
                    value: formatSom(cart.subtotal),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  SummaryRow(
                    label: 'Yetkazib berish',
                    value: formatSom(kDeliveryFee),
                  ),
                  const Divider(height: AppSpace.lg),
                  SummaryRow(
                    label: 'Jami',
                    value: formatSom(total),
                    emphasized: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: checkout,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Rasmiylashtirish · ${formatSom(total)}'),
                const SizedBox(width: AppSpace.sm),
                const Icon(Icons.arrow_forward_rounded, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CartLine extends StatelessWidget {
  const _CartLine({
    required this.item,
    required this.store,
    required this.onRemove,
    required this.onMinus,
    required this.onPlus,
  });

  final CartItem item;
  final Restaurant? store;
  final VoidCallback onRemove;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(item.product.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onRemove(),
      background: Container(
        color: AppColors.error,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpace.lg - 4),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.md - 2),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: SizedBox.square(
                dimension: 56,
                child: AppImage(
                  productImage(store, item.product),
                  fallbackIcon: Icons.fastfood_rounded,
                ),
              ),
            ),
            const SizedBox(width: AppSpace.md - 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    formatSom(item.total),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            QuantityStepper(
              quantity: item.quantity,
              onMinus: onMinus,
              onPlus: onPlus,
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.caption,
    required this.value,
  });

  final IconData icon;
  final String caption;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Icon(icon, color: AppColors.primary, size: 20),
        ),
        const SizedBox(width: AppSpace.md - 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CapsLabel(caption),
              Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

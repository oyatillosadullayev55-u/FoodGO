import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_map.dart';
import '../../../core/widgets/content_frame.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/ui.dart';
import '../../../models/product.dart';
import '../../../models/restaurant.dart';
import '../../marketplace/marketplace_providers.dart';
import '../cart/cart_provider.dart';
import '../catalog/restaurants_page.dart' show storeImage;
import '../catalog/store_list_card.dart' show OpenStatePill;
import '../products/product_tile.dart';
import 'restaurant_providers.dart';

/// Do'kon sahifasi (Figma: "02 Restoran sahifasi").
///
/// Tepada to'liq kenglikdagi rasm, ustida orqaga/ulashish/sevimli tugmalari;
/// rasmga chiqib turgan ma'lumot kartasi; kategoriya chiplari bosilganda
/// shu bo'limga aylantiradi; pastda savat paneli.
class RestaurantPage extends ConsumerStatefulWidget {
  const RestaurantPage({super.key, required this.restaurantId});

  final String restaurantId;

  @override
  ConsumerState<RestaurantPage> createState() => _RestaurantPageState();
}

class _RestaurantPageState extends ConsumerState<RestaurantPage> {
  static const _heroHeight = 250.0;
  static const _cardOverlap = 44.0;

  final _sectionKeys = <String, GlobalKey>{};
  String? _activeSection;

  String get _id => widget.restaurantId;

  Future<void> _refresh() async {
    ref.invalidate(restaurantProvider(_id));
    ref.invalidate(productsProvider(_id));
    try {
      await ref.read(productsProvider(_id).future);
    } catch (_) {
      // Xato ekranda ErrorView orqali ko'rsatiladi.
    }
  }

  void _jumpTo(String section) {
    setState(() => _activeSection = section);
    final target = _sectionKeys[section]?.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        alignment: 0.02,
      );
    }
  }

  Future<void> _share(Restaurant r) async {
    final text = [
      r.name,
      if (r.address != null) r.address!,
      'OsonGo ilovasida',
    ].join(' — ');
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Do'kon ma'lumoti nusxalandi")),
    );
  }

  @override
  Widget build(BuildContext context) {
    final restaurant = ref.watch(restaurantProvider(_id));
    final products = ref.watch(productsProvider(_id));
    final top = MediaQuery.paddingOf(context).top;

    return Scaffold(
      body: restaurant.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: BackButton(onPressed: () => _back(context)),
              ),
              Expanded(
                child: ErrorView(message: friendlyError(e), onRetry: _refresh),
              ),
            ],
          ),
        ),
        data: (r) {
          final groups = _group(products.asData?.value ?? const []);
          for (final name in groups.keys) {
            _sectionKeys.putIfAbsent(name, GlobalKey.new);
          }
          return RefreshIndicator(
            edgeOffset: top,
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.only(bottom: 120),
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    SizedBox(
                      height: _heroHeight,
                      width: double.infinity,
                      child: AppImage(
                        storeImage(r),
                        fallbackIcon: Icons.storefront_rounded,
                      ),
                    ),
                    const Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x730F172A), Colors.transparent],
                            stops: [0, 0.45],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: AppSpace.md - 4,
                      right: AppSpace.md - 4,
                      top: top + AppSpace.sm,
                      child: _HeroActions(
                        storeId: r.id,
                        onBack: () => _back(context),
                        onShare: () => _share(r),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(
                        top: _heroHeight - _cardOverlap,
                      ),
                      child: ContentFrame(
                        maxWidth: 860,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.md,
                          ),
                          child: _InfoCard(restaurant: r),
                        ),
                      ),
                    ),
                  ],
                ),
                ContentFrame(
                  maxWidth: 860,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.md,
                    ),
                    child: products.when(
                      loading: () => const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (e, _) => ErrorView(
                        message: friendlyError(e),
                        onRetry: () => ref.invalidate(productsProvider(_id)),
                      ),
                      data: (list) => list.isEmpty
                          ? EmptyView(
                              icon: Icons.restaurant_menu_rounded,
                              title: "Menyu hali bo'sh",
                              message: r.isShop
                                  ? "Bu do'kon hali mahsulot qo'shmagan."
                                  : "Bu restoran hali taom qo'shmagan.",
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: AppSpace.md),
                                if (groups.length > 1)
                                  ChipsBar<String>(
                                    padding: EdgeInsets.zero,
                                    selected:
                                        _activeSection ?? groups.keys.first,
                                    onSelected: _jumpTo,
                                    items: [
                                      for (final e in groups.entries)
                                        (e.key, '${e.key} · ${e.value.length}'),
                                    ],
                                  ),
                                for (final e in groups.entries) ...[
                                  Padding(
                                    key: _sectionKeys[e.key],
                                    padding: const EdgeInsets.only(
                                      top: AppSpace.lg - 4,
                                      bottom: AppSpace.md - 4,
                                    ),
                                    child: Text(
                                      e.key,
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  for (final p in e.value)
                                    ProductTile(restaurant: r, product: p),
                                ],
                                if (r.location != null) ...[
                                  const SizedBox(height: AppSpace.md),
                                  const Text(
                                    'Manzil',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpace.md - 4),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.lg,
                                    ),
                                    child: AppMap(
                                      points: [
                                        MapPoint(
                                          point: r.location!,
                                          icon: Icons.storefront_rounded,
                                          color: AppColors.primary,
                                          label: r.name,
                                        ),
                                      ],
                                      zoom: 15,
                                      height: 170,
                                      interactive: false,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: _CartBar(restaurantId: _id),
    );
  }

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.customerHome);
    }
  }

  /// Kategoriya bo'yicha guruhlash; tartib menyudagidek saqlanadi.
  static Map<String, List<Product>> _group(List<Product> products) {
    final groups = <String, List<Product>>{};
    for (final p in products) {
      groups.putIfAbsent(p.categoryName ?? 'Boshqa', () => []).add(p);
    }
    return groups;
  }
}

class _HeroActions extends ConsumerWidget {
  const _HeroActions({
    required this.storeId,
    required this.onBack,
    required this.onShare,
  });

  final String storeId;
  final VoidCallback onBack;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(
      favoritesProvider.select((f) => f.contains(storeId)),
    );
    Widget round(
      IconData icon,
      String tip,
      VoidCallback onTap, {
      Color? color,
    }) => Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 2,
      shadowColor: Colors.black26,
      child: IconButton(
        tooltip: tip,
        onPressed: onTap,
        icon: Icon(icon, color: color ?? AppColors.dark, size: 21),
      ),
    );

    return Row(
      children: [
        round(Icons.arrow_back_rounded, 'Orqaga', onBack),
        const Spacer(),
        round(Icons.ios_share_rounded, 'Ulashish', onShare),
        const SizedBox(width: AppSpace.sm),
        round(
          saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          saved ? 'Sevimlidan olish' : "Sevimliga qo'shish",
          () => ref.read(favoritesProvider.notifier).toggle(storeId),
          color: saved ? AppColors.accentRed : AppColors.primary,
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.restaurant});

  final Restaurant restaurant;

  @override
  Widget build(BuildContext context) {
    final r = restaurant;
    final open = r.isOpenAt(DateTime.now());
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppColors.overlayShadow,
      ),
      child: SoftCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.name,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      if (r.description?.isNotEmpty ?? false)
                        Text(
                          r.description!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.grey,
                            fontSize: 13,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                RatingPill(r.rating, count: r.ratingCount),
              ],
            ),
            const SizedBox(height: AppSpace.md - 4),
            Wrap(
              spacing: AppSpace.sm - 2,
              runSpacing: AppSpace.sm - 2,
              children: [
                if (r.deliveryTime != null)
                  ImagePill(
                    icon: Icons.timer_outlined,
                    label: r.deliveryTime!,
                    color: AppColors.primarySoft,
                    textColor: AppColors.primary,
                  ),
                ImagePill(
                  icon: Icons.delivery_dining_outlined,
                  label: formatSom(kDeliveryFee),
                  color: AppColors.primarySoft,
                  textColor: AppColors.primary,
                ),
                if (open != null)
                  OpenStatePill(open: open, closesAt: r.closesAt)
                else if (r.workingHours != null)
                  ImagePill(
                    icon: Icons.schedule_rounded,
                    label: r.workingHours!,
                    color: AppColors.primarySoft,
                    textColor: AppColors.primary,
                  ),
              ],
            ),
            if (r.address != null) ...[
              const SizedBox(height: AppSpace.md - 4),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: AppColors.grey,
                  ),
                  const SizedBox(width: AppSpace.xs),
                  Expanded(
                    child: Text(
                      r.address!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CartBar extends ConsumerWidget {
  const _CartBar({required this.restaurantId});

  final String restaurantId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    if (cart.isEmpty || cart.restaurant?.id != restaurantId) {
      return const SizedBox.shrink();
    }
    return BottomActionBar(
      child: FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        onPressed: () => context.go(AppRoutes.customerCart),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
              child: Text('${cart.count}'),
            ),
            const SizedBox(width: AppSpace.md - 4),
            const Expanded(
              child: Text(
                "Savatga o'tish",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(formatSom(cart.subtotal)),
            const SizedBox(width: AppSpace.xs),
            const Icon(Icons.arrow_forward_rounded, size: 20),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/error_mapper.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/content_frame.dart';
import '../../../core/widgets/ui.dart';
import '../../../models/food_category.dart';
import '../../../models/marketplace.dart';
import '../../../repositories/marketplace_repository.dart';
import '../../marketplace/marketplace_providers.dart';
import '../catalog/restaurants_page.dart';
import 'service_tiles.dart';

const _fallbackCities = ["Farg'ona", "Marg'ilon", "Qo'qon", 'Toshkent'];

/// Bosh sahifadagi "Nimani izlayapsiz?" katakchalari soni.
const _exploreTiles = 8;

/// Aksiya qaysi bo'limga olib borishi.
String promoRoute(String? serviceCode) => switch (serviceCode) {
  'master' => AppRoutes.masters,
  'shop' => AppRoutes.shops,
  'product' => AppRoutes.products,
  'delivery' => AppRoutes.delivery,
  _ => AppRoutes.restaurants,
};

/// Super-ilovaning bosh sahifasi: barcha xizmatlar bir joyda.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(servicesProvider);
    ref.invalidate(categoriesByKindProvider('shop'));
    ref.invalidate(categoriesByKindProvider('master'));
    ref.invalidate(shopProductsProvider(null));
    try {
      await ref.read(servicesProvider.future);
    } catch (_) {
      // Pastdagi bo'limlar standart ko'rinishda qoladi
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: SafeArea(
        child: ContentFrame(
          child: RefreshIndicator(
            onRefresh: () => _refresh(ref),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: const [
                _TopBar(),
                SizedBox(height: 12),
                _SearchBox(),
                SizedBox(height: 14),
                _Hero(),
                SizedBox(height: 20),
                _Heading('Nimani izlayapsiz?'),
                SizedBox(height: 10),
                _ExploreGrid(),
                SizedBox(height: 20),
                _Heading('Ommabop mahsulotlar'),
                SizedBox(height: 10),
                _PopularProducts(),
                SizedBox(height: 20),
                _Heading('Yaqin atrofdagi xizmatlar'),
                SizedBox(height: 10),
                _NearbyServices(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
    );
  }
}

class _TopBar extends ConsumerWidget {
  const _TopBar();

  Future<void> _pickRegion(BuildContext context, WidgetRef ref) async {
    List<String> names;
    try {
      final regions = await ref.read(regionsProvider.future);
      names = [
        for (final r in regions)
          if (r.kind != 'viloyat') r.name,
      ];
    } catch (_) {
      names = const [];
    }
    if (names.isEmpty) names = _fallbackCities;
    if (!context.mounted) return;

    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        children: [
          for (final name in names)
            ListTile(
              leading: const Icon(
                Icons.location_on_outlined,
                color: AppColors.primary,
              ),
              title: Text(name),
              onTap: () => Navigator.pop(ctx, name),
            ),
        ],
      ),
    );
    if (picked != null) {
      await ref.read(selectedRegionProvider.notifier).set(picked);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final region = ref.watch(selectedRegionProvider) ?? _fallbackCities.first;
    final saved = ref.watch(favoritesProvider).length;

    return Row(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => _pickRegion(context, ref),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CapsLabel('Yetkazib berish'),
                    const SizedBox(height: 2),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            "$region, O'zbekiston",
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        const Icon(Icons.arrow_drop_down_rounded, size: 22),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const _RoundChip(child: Text('UZ')),
        const SizedBox(width: 8),
        _RoundChip(
          tooltip: 'Saqlangan',
          onTap: () => _showFavorites(context),
          child: Badge(
            isLabelVisible: saved > 0,
            smallSize: 7,
            backgroundColor: AppColors.accentRed,
            child: const Icon(Icons.favorite_border_rounded, size: 17),
          ),
        ),
      ],
    );
  }
}

class _RoundChip extends StatelessWidget {
  const _RoundChip({required this.child, this.onTap, this.tooltip});

  final Widget child;
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final chip = Material(
      color: isDark ? AppColors.darkSurfaceElevated : AppColors.primarySoft,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 40,
          height: 32,
          child: Center(
            child: DefaultTextStyle.merge(
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
              child: IconTheme.merge(
                data: const IconThemeData(color: AppColors.primary),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
    return tooltip == null ? chip : Tooltip(message: tooltip, child: chip);
  }
}

/// Sevimli do'kon va restoranlar ro'yxati.
void _showFavorites(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => const _FavoritesSheet(),
  );
}

class _FavoritesSheet extends ConsumerWidget {
  const _FavoritesSheet();

  static const _restaurants = (kind: 'restaurant', categoryId: null);
  static const _shops = (kind: 'shop', categoryId: null);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = ref.watch(favoritesProvider);
    final stores = [
      ...?ref.watch(storesProvider(_restaurants)).asData?.value,
      ...?ref.watch(storesProvider(_shops)).asData?.value,
    ].where((s) => ids.contains(s.id)).toList();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Heading('Saqlangan'),
            const SizedBox(height: 8),
            if (stores.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  "Hali hech narsa saqlanmagan. Do'kon sahifasidagi yurakcha "
                  "belgisini bosing.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.grey),
                ),
              ),
            for (final s in stores)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: AppImage(
                    storeImage(s),
                    width: 44,
                    height: 44,
                    fallbackIcon: Icons.storefront_rounded,
                  ),
                ),
                title: Text(
                  s.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(s.isShop ? "Do'kon" : 'Restoran'),
                onTap: () {
                  Navigator.pop(context);
                  context.push(AppRoutes.restaurantPath(s.id));
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _SearchBox extends StatelessWidget {
  const _SearchBox();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? AppColors.darkSurface : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isDark ? AppColors.darkSurfaceElevated : AppColors.borderLight,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => context.push(AppRoutes.customerSearch),
        child: const SizedBox(
          height: 46,
          child: Row(
            children: [
              SizedBox(width: 14),
              Icon(Icons.search_rounded, color: AppColors.grey, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Taom, mahsulot yoki xizmat qidiring...',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.grey, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    return InkCard(
      onTap: () => context.push(AppRoutes.services),
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Barchasi bir joyda',
            style: TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 6),
          Text(
            "Taomlar, do'konlar va xizmatlar — OsonGo bilan",
            style: TextStyle(color: Colors.white70, fontSize: 12.5),
          ),
          SizedBox(height: 14),
          PillButton('Kashf qilish', small: true),
        ],
      ),
    );
  }
}

/// Xizmatlar (admin boshqaradi) va magazin kategoriyalari bitta to'rda.
class _ExploreGrid extends ConsumerWidget {
  const _ExploreGrid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final services =
        ref.watch(servicesProvider).asData?.value ?? kDefaultServices;
    final categories =
        ref.watch(categoriesByKindProvider('shop')).asData?.value ??
        const <FoodCategory>[];

    final tiles = <Widget>[
      for (final s in services) _ServiceTile(service: s),
      for (final c in categories) _CategoryTile(category: c),
    ].take(services.length > _exploreTiles ? services.length : _exploreTiles);

    return LayoutBuilder(
      builder: (context, c) {
        final columns = c.maxWidth >= 600 ? 8 : 4;
        const gap = 8.0;
        final width = (c.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final t in tiles) SizedBox(width: width, child: t),
          ],
        );
      },
    );
  }
}

class _ExploreTile extends StatelessWidget {
  const _ExploreTile({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final Widget icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SoftCard(
      radius: 14,
      padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkSurfaceElevated
                  : AppColors.primarySoft,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: icon,
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _ServiceTile extends StatelessWidget {
  const _ServiceTile({required this.service});

  final ServiceModule service;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = serviceIcons[service.icon] ?? serviceIcons['apps']!;
    final route = service.route;
    return _ExploreTile(
      label: service.title,
      icon: Icon(icon, size: 18, color: color),
      onTap: () {
        if (route == null || !route.startsWith('/')) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${service.title} tez orada ishga tushadi')),
          );
        } else {
          context.push(route);
        }
      },
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category});

  final FoodCategory category;

  @override
  Widget build(BuildContext context) {
    final emoji = category.icon?.trim();
    return _ExploreTile(
      label: category.name,
      icon: emoji == null || emoji.isEmpty
          ? const Icon(
              Icons.sell_outlined,
              size: 17,
              color: AppColors.primary,
            )
          : Text(emoji, style: const TextStyle(fontSize: 16)),
      onTap: () => context.push(AppRoutes.productsIn(category.id)),
    );
  }
}

/// Magazinlardagi mahsulotlar: gorizontal qator.
class _PopularProducts extends ConsumerWidget {
  const _PopularProducts();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(shopProductsProvider(null));
    final items = value.asData?.value ?? const <StoreProduct>[];
    if (items.isEmpty) {
      final failed = value.hasError && !value.isLoading;
      return SoftCard(
        onTap: failed
            ? () => ref.invalidate(shopProductsProvider(null))
            : () => context.push(AppRoutes.products),
        child: Text(
          failed
              ? "${friendlyError(value.error!)}. Qayta urinish uchun bosing."
              : value.isLoading
              ? 'Yuklanmoqda...'
              : "Mahsulotlar tez orada shu yerda ko'rinadi",
          style: const TextStyle(color: AppColors.grey, fontSize: 13),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, c) {
        const gap = 10.0;
        final perRow = c.maxWidth >= 600 ? 4 : 2;
        final width = (c.maxWidth - gap * (perRow - 1)) / perRow;
        return SizedBox(
          height: width * 0.62 + 92,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length.clamp(0, 10),
            separatorBuilder: (_, _) => const SizedBox(width: gap),
            itemBuilder: (_, i) =>
                SizedBox(width: width, child: _ProductCard(item: items[i])),
          ),
        );
      },
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.item});

  final StoreProduct item;

  @override
  Widget build(BuildContext context) {
    final (:product, :store) = item;
    final rating = store.rating == 0 ? 'Yangi' : store.rating.toStringAsFixed(1);
    final eta = store.deliveryTime;
    return SoftCard(
      radius: 14,
      padding: const EdgeInsets.all(8),
      onTap: () => context.push(AppRoutes.restaurantPath(store.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: AppImage(
                product.imageUrl,
                width: double.infinity,
                fallbackIcon: Icons.shopping_bag_outlined,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            product.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
          Text(
            formatSom(product.price),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
          Row(
            children: [
              const Icon(
                Icons.star_rounded,
                size: 13,
                color: AppColors.accentGold,
              ),
              const SizedBox(width: 2),
              Expanded(
                child: Text(
                  eta == null ? rating : '$rating · Yetkazish $eta',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.grey,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Usta yo'nalishlari: bosilsa ustalar ro'yxati ochiladi.
class _NearbyServices extends ConsumerWidget {
  const _NearbyServices();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list =
        ref.watch(categoriesByKindProvider('master')).asData?.value ??
        const <FoodCategory>[];
    final labels = list.isEmpty ? const ['Usta'] : [for (final c in list) c.name];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final label in labels)
          SoftTag(label, onTap: () => context.push(AppRoutes.masters)),
      ],
    );
  }
}

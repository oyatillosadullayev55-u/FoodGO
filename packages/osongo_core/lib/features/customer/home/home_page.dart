import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/error_mapper.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/brand_wordmark.dart';
import '../../../core/widgets/content_frame.dart';
import '../../../core/widgets/ui.dart';
import '../../../models/food_category.dart';
import '../../../models/marketplace.dart';
import '../../../repositories/marketplace_repository.dart';
import '../../auth/providers/auth_providers.dart';
import '../../marketplace/marketplace_providers.dart';
import '../orders/orders_providers.dart';
import '../catalog/restaurants_page.dart';
import 'service_tiles.dart';

const _fallbackCities = ["Farg'ona", "Marg'ilon", "Qo'qon", 'Toshkent'];

/// Bosh sahifadagi "Nimani izlayapsiz?" katakchalari soni.
const _exploreTiles = 6;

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
    ref.invalidate(storesProvider(_restaurantArgs));
    ref.invalidate(mastersProvider(null));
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
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: const [
                _BrandBar(),
                SizedBox(height: 14),
                _TopBar(),
                SizedBox(height: 12),
                _SearchBox(),
                SizedBox(height: 12),
                _QuickChips(),
                SizedBox(height: 16),
                _Hero(),
                SizedBox(height: 24),
                _SectionTitle(
                  'Xizmatlar katalogi',
                  action: 'Barchasi',
                  route: AppRoutes.services,
                ),
                SizedBox(height: 12),
                _ExploreGrid(),
                _ActiveOrderStrip(),
                SizedBox(height: 24),
                _PopularHeading(),
                SizedBox(height: 12),
                _FeaturedRestaurant(),
                _FeaturedMaster(),
                _PopularFallback(),
                SizedBox(height: 12),
                _SectionTitle(
                  'Ommabop mahsulotlar',
                  action: 'Barchasi',
                  route: AppRoutes.products,
                ),
                SizedBox(height: 12),
                _PopularProducts(),
                SizedBox(height: 20),
                _SectionTitle('Yaqin atrofdagi xizmatlar'),
                SizedBox(height: 10),
                _NearbyServices(),
                SizedBox(height: 24),
                _BusinessCard(),
                SizedBox(height: 18),
                _TrustFooter(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

const _restaurantArgs = (kind: 'restaurant', categoryId: null);

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
    );
  }
}

/// Bo'lim sarlavhasi, o'ngda "Barchasi" havolasi.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, {this.subtitle, this.action, this.route});

  final String text;
  final String? subtitle;
  final String? action;
  final String? route;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Heading(text),
              if (subtitle != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    subtitle!,
                    style: const TextStyle(fontSize: 12, color: AppColors.grey),
                  ),
                ),
            ],
          ),
        ),
        if (action != null && route != null)
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: isDark
                  ? AppColors.primaryOnDark
                  : AppColors.secondary,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              textStyle: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            onPressed: () => context.push(route!),
            child: Text(action!),
          ),
      ],
    );
  }
}

/// Logotip, xabarlar va profil.
class _BrandBar extends ConsumerWidget {
  const _BrandBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadNotificationsProvider);
    final profile = ref.watch(profileProvider).asData?.value;
    final name = profile?.fullName?.trim() ?? '';
    final initial = name.isEmpty || profile?.id == 'guest_user'
        ? null
        : name.characters.first.toUpperCase();
    return Row(
      children: [
        const BrandLogo(size: 38),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              BrandWordmark(size: 20),
              Text(
                'Hammasi bir ilovada',
                style: TextStyle(fontSize: 11, color: AppColors.grey),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Xabarlar',
          onPressed: () => context.go(AppRoutes.customerMessages),
          icon: Badge(
            isLabelVisible: unread > 0,
            smallSize: 8,
            backgroundColor: AppColors.accentRed,
            child: const Icon(Icons.notifications_none_rounded, size: 26),
          ),
        ),
        const SizedBox(width: 2),
        Tooltip(
          message: 'Profil',
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => context.go(AppRoutes.customerProfile),
            // Ko'rinishi 40x40, bosish maydoni 48x48.
            child: SizedBox.square(
              dimension: 48,
              child: Center(
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppColors.brandGradient,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: AppColors.cardShadow,
                  ),
                  alignment: Alignment.center,
                  child: initial == null
                      ? const Icon(
                          Icons.person_rounded,
                          color: Colors.white,
                          size: 22,
                        )
                      : Text(
                          initial,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
      ],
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      children: [
        Expanded(
          child: Material(
            color: isDark ? AppColors.darkSurface : AppColors.primarySoft,
            borderRadius: BorderRadius.circular(999),
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => _pickRegion(context, ref),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurfaceElevated
                            : Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.location_on_outlined,
                        color: isDark
                            ? AppColors.primaryOnDark
                            : AppColors.primary,
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CapsLabel('Yetkazib berish manzili'),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  "$region, O'zbekiston",
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14.5,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 20,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        _RoundChip(
          tooltip: 'Saqlangan',
          onTap: () => showFavoritesSheet(context),
          child: Badge(
            isLabelVisible: saved > 0,
            smallSize: 7,
            backgroundColor: AppColors.accentRed,
            child: const Icon(Icons.favorite_border_rounded, size: 19),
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
      color: isDark ? AppColors.darkSurface : Colors.white,
      shape: CircleBorder(
        side: BorderSide(
          color: isDark
              ? AppColors.darkSurfaceElevated
              : AppColors.primaryBorder,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: IconTheme.merge(
              data: IconThemeData(
                color: isDark ? AppColors.primaryOnDark : AppColors.primary,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
    return tooltip == null ? chip : Tooltip(message: tooltip, child: chip);
  }
}

/// Sevimli do'kon va restoranlar ro'yxati.
void showFavoritesSheet(BuildContext context) {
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
        borderRadius: BorderRadius.circular(AppTheme.radius),
        side: BorderSide(
          color: isDark ? AppColors.darkSurfaceElevated : AppColors.borderLight,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        onTap: () => context.push(AppRoutes.customerSearch),
        child: const SizedBox(
          height: 52,
          child: Row(
            children: [
              SizedBox(width: 16),
              Icon(Icons.search_rounded, color: AppColors.grey, size: 22),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Taom, mahsulot yoki usta qidiring...',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.grey, fontSize: 14),
                ),
              ),
              Icon(Icons.tune_rounded, color: AppColors.primary, size: 21),
              SizedBox(width: 16),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tezkor yo'nalishlar: taom, market, usta, kuryer.
class _QuickChips extends StatelessWidget {
  const _QuickChips();

  static const _items = [
    (Icons.restaurant_rounded, 'Taomlar', AppRoutes.restaurants),
    (Icons.shopping_basket_outlined, 'Market', AppRoutes.shops),
    (Icons.handyman_outlined, 'Usta xizmati', AppRoutes.masters),
    (Icons.delivery_dining_outlined, 'Kuryer', AppRoutes.delivery),
    (Icons.inventory_2_outlined, 'Mahsulotlar', AppRoutes.products),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final (icon, label, route) = _items[i];
          final first = i == 0;
          final fg = first
              ? Colors.white
              : (isDark ? Colors.white : AppColors.dark);
          return Material(
            color: first
                ? AppColors.primary
                : (isDark ? AppColors.darkSurface : Colors.white),
            shape: StadiumBorder(
              side: first
                  ? BorderSide.none
                  : BorderSide(
                      color: isDark
                          ? AppColors.darkSurfaceElevated
                          : AppColors.borderLight,
                    ),
            ),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () => context.push(route),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    Icon(icon, size: 17, color: fg),
                    const SizedBox(width: 6),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: fg,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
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
      padding: EdgeInsets.zero,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 176),
        child: Stack(
          children: [
            Positioned(
              right: -4,
              bottom: 0,
              top: 30,
              width: 136,
              child: Image.asset(
                'assets/images/hero_courier.webp',
                package: kAssetPackage,
                fit: BoxFit.contain,
                alignment: Alignment.bottomRight,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            const Padding(
              padding: EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _HeroBadge(),
                  SizedBox(height: 10),
                  Text(
                    'Barchasi bir joyda!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  SizedBox(height: 4),
                  FractionallySizedBox(
                    widthFactor: 0.62,
                    child: Text(
                      'Taom, oziq-ovqat va uyingiz uchun professional '
                      'ustalar xizmati.',
                      style: TextStyle(
                        color: Color(0xE6FFFFFF),
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                  ),
                  SizedBox(height: 14),
                  PillButton('Kashf qilish'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroBadge extends StatelessWidget {
  const _HeroBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 7, color: Color(0xFF4EDEA3)),
          SizedBox(width: 6),
          Text(
            'SuperApp yangilik',
            style: TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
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
        final columns = c.maxWidth >= 600 ? 6 : 3;
        const gap = 10.0;
        final width = (c.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [for (final t in tiles) SizedBox(width: width, child: t)],
        );
      },
    );
  }
}

class _ExploreTile extends StatelessWidget {
  const _ExploreTile({
    required this.label,
    required this.icon,
    required this.tint,
    required this.onTap,
    this.subtitle,
    this.badge,
  });

  final String label;
  final String? subtitle;
  final Widget icon;
  final Color tint;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.passthrough,
      children: [
        SoftCard(
          padding: const EdgeInsets.fromLTRB(6, 14, 6, 12),
          onTap: onTap,
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkSurfaceElevated
                      : tint.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: icon,
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10.5, color: AppColors.grey),
              ),
            ],
          ),
        ),
        if (badge != null)
          Positioned(
            top: -6,
            right: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.mint,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                badge!,
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: AppColors.mintText,
                ),
              ),
            ),
          ),
      ],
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
      subtitle: service.subtitle,
      tint: color,
      badge: service.code == 'master' ? 'TOP' : null,
      icon: Icon(icon, size: 22, color: color),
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
      subtitle: 'Mahsulotlar',
      tint: AppColors.secondary,
      icon: emoji == null || emoji.isEmpty
          ? const Icon(
              Icons.sell_outlined,
              size: 21,
              color: AppColors.secondary,
            )
          : Text(emoji, style: const TextStyle(fontSize: 20)),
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
          height: width * 0.62 + 100,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length.clamp(0, 10),
            separatorBuilder: (_, _) => const SizedBox(width: gap),
            itemBuilder: (_, i) => SizedBox(
              width: width,
              child: _ProductCard(item: items[i]),
            ),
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
    final rating = store.rating == 0
        ? 'Yangi'
        : store.rating.toStringAsFixed(1);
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
                  style: const TextStyle(fontSize: 10.5, color: AppColors.grey),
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
    final labels = list.isEmpty
        ? const ['Usta']
        : [for (final c in list) c.name];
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

/// Faol buyurtma bo'lsa: "Buyurtmangiz yo'lda" qatori.
class _ActiveOrderStrip extends ConsumerWidget {
  const _ActiveOrderStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(ordersProvider).asData?.value ?? const [];
    final active = orders.where((o) => o.status.isActive).firstOrNull;
    if (active == null) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final moving = active.status.trackingStep >= 2;

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Material(
        color: isDark ? AppColors.darkSurface : AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          onTap: () => context.go(AppRoutes.orderPath(active.id)),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        moving
                            ? Icons.local_shipping_rounded
                            : Icons.receipt_long_rounded,
                        color: Colors.white,
                        size: 21,
                      ),
                    ),
                    Positioned(
                      right: -1,
                      bottom: -1,
                      child: Container(
                        width: 13,
                        height: 13,
                        decoration: BoxDecoration(
                          color: AppColors.success,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        active.status.headline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        active.restaurantName ?? active.status.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkSurfaceElevated
                        : Colors.white,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Kuzatish',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PopularHeading extends ConsumerWidget {
  const _PopularHeading();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final region = ref.watch(selectedRegionProvider) ?? _fallbackCities.first;
    return _SectionTitle(
      'Ommabop xizmat va taomlar',
      subtitle: "${region}da hozir mashhur",
      action: 'Barchasi',
      route: AppRoutes.restaurants,
    );
  }
}

/// Restoran ham, usta ham yo'q bo'lsa sarlavha ostida bo'sh joy qolmasin:
/// yuklanish, xato (qayta urinish bilan) yoki bo'sh holat ko'rsatiladi.
class _PopularFallback extends ConsumerWidget {
  const _PopularFallback();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stores = ref.watch(storesProvider(_restaurantArgs));
    final masters = ref.watch(mastersProvider(null));
    final hasAny = (stores.asData?.value.isNotEmpty ?? false) ||
        (masters.asData?.value.isNotEmpty ?? false);
    if (hasAny) return const SizedBox.shrink();

    final loading = stores.isLoading || masters.isLoading;
    final error = stores.hasError
        ? stores.error
        : (masters.hasError ? masters.error : null);
    final failed = error != null && !loading;
    return SoftCard(
      onTap: failed
          ? () {
              ref.invalidate(storesProvider(_restaurantArgs));
              ref.invalidate(mastersProvider(null));
            }
          : () => context.push(AppRoutes.restaurants),
      child: Text(
        failed
            ? "${friendlyError(error)}. Qayta urinish uchun bosing."
            : loading
            ? 'Yuklanmoqda...'
            : "Hozircha bu hududda faol do'kon yoki usta yo'q",
        style: const TextStyle(color: AppColors.grey, fontSize: 13),
      ),
    );
  }
}

/// Eng yuqori baholangan restoran: katta rasmli karta.
class _FeaturedRestaurant extends ConsumerWidget {
  const _FeaturedRestaurant();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list =
        ref.watch(storesProvider(_restaurantArgs)).asData?.value ?? const [];
    if (list.isEmpty) return const SizedBox.shrink();
    final r = [...list]..sort((a, b) => b.rating.compareTo(a.rating));
    final store = r.first;
    final saved = ref.watch(favoritesProvider).contains(store.id);
    void open() => context.push(AppRoutes.restaurantPath(store.id));

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SoftCard(
        padding: EdgeInsets.zero,
        onTap: open,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AppImage(
                    storeImage(store),
                    fallbackIcon: Icons.restaurant_rounded,
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0xB3000000)],
                        stops: [0.5, 1],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    top: 12,
                    child: Row(
                      children: [
                        if (store.deliveryTime != null)
                          ImagePill(
                            icon: Icons.timer_outlined,
                            label: store.deliveryTime!,
                          ),
                        const SizedBox(width: 6),
                        const ImagePill(
                          label: 'Tez yetkazish',
                          color: AppColors.mint,
                          textColor: AppColors.mintText,
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Material(
                      color: Colors.white,
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: saved ? 'Saqlangan' : 'Saqlash',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => ref
                            .read(favoritesProvider.notifier)
                            .toggle(store.id),
                        icon: Icon(
                          saved
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 20,
                          color: saved ? AppColors.accentRed : AppColors.dark,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    bottom: 12,
                    child: Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: AppColors.accentGold,
                          size: 20,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          store.rating == 0
                              ? 'Yangi'
                              : store.rating.toStringAsFixed(1),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        if (store.ratingCount > 0)
                          Text(
                            '  (${compactCount(store.ratingCount)})',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 12, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          store.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          store.description ?? store.address ?? 'Restoran',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(onPressed: open, child: const Text('Buyurtma')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Eng yaxshi usta: chaqirish tugmasi bilan.
class _FeaturedMaster extends ConsumerWidget {
  const _FeaturedMaster();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(mastersProvider(null)).asData?.value ?? const [];
    if (list.isEmpty) return const SizedBox.shrink();
    final m = ([...list]..sort((a, b) => b.rating.compareTo(a.rating))).first;
    void open() => context.push(AppRoutes.masterPath(m.id));
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SoftCard(
      onTap: open,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: AppImage(
                      m.photoUrl,
                      width: 60,
                      height: 60,
                      fallbackIcon: Icons.engineering_rounded,
                    ),
                  ),
                  if (m.verificationStatus == 'approved')
                    Positioned(
                      right: -4,
                      bottom: -4,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(
                          Icons.verified_rounded,
                          size: 18,
                          color: AppColors.success,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            m.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.secondarySoft,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'PRO',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.secondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      m.specialty ?? 'Usta',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.grey,
                      ),
                    ),
                    const SizedBox(height: 4),
                    RatingLine(m.rating, count: m.ratingCount),
                  ],
                ),
              ),
              if (m.eta != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkSurfaceElevated
                        : AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    m.eta!,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Xizmat narxi',
                      style: TextStyle(fontSize: 11.5, color: AppColors.grey),
                    ),
                    Text(
                      m.priceFrom == null
                          ? 'Kelishiladi'
                          : "${formatSom(m.priceFrom!)}dan",
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton(
                onPressed: open,
                child: const Text('Usta chaqirish'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Hamkor bo'lish taklifi.
class _BusinessCard extends StatelessWidget {
  const _BusinessCard();

  void _explain(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => const SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "OsonGo hamkori bo'lish",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 10),
              Text(
                "Restoran, magazin, usta yoki kuryer sifatida ishlash uchun "
                "o'zingizga mos ilovani o'rnating: OsonGo Restoran, OsonGo "
                "Magazin, OsonGo Usta yoki OsonGo Kuryer.\n\n"
                "Hisobni administrator ochib beradi: u tasdiqlagach, "
                "buyurtmalar ilovangizga kela boshlaydi.",
                style: TextStyle(height: 1.45, color: AppColors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? AppColors.darkSurface : AppColors.secondarySoft,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => _explain(context),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.storefront_outlined,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  SizedBox(width: 6),
                  CapsLabel('OsonGo biznes', color: AppColors.primary),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                "O'z do'koningiz yoki xizmatingizni OsonGo orqali soting!",
                style: TextStyle(
                  fontSize: 18,
                  height: 1.3,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                "Restoran, magazin, usta va kuryerlar uchun alohida "
                'ilovalar. Buyurtmalar darhol telefoningizga keladi.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: AppColors.grey,
                ),
              ),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Text(
                      "Hamkor bo'lish",
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.secondary,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                      color: AppColors.secondary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrustFooter extends StatelessWidget {
  const _TrustFooter();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 12, color: AppColors.grey);
    return const Wrap(
      alignment: WrapAlignment.center,
      spacing: 18,
      runSpacing: 6,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.verified_user_outlined,
              size: 15,
              color: AppColors.success,
            ),
            SizedBox(width: 4),
            Text('Naqd to\'lov kuryerga', style: style),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.support_agent_rounded,
              size: 15,
              color: AppColors.secondary,
            ),
            SizedBox(width: 4),
            Text("Qo'llab-quvvatlash", style: style),
          ],
        ),
      ],
    );
  }
}

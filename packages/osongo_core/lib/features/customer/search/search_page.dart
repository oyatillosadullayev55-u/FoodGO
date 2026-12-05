import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/error_mapper.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/content_frame.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/utils/food_images.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/ui.dart';
import '../../../models/marketplace.dart';
import '../../../models/restaurant.dart';
import '../../../repositories/marketplace_repository.dart';
import '../../marketplace/marketplace_providers.dart';
import '../home/home_providers.dart';
import '../restaurants/restaurant_card.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final _controller = TextEditingController();
  Timer? _debounce;

  final _popularQueries = [
    'Osh',
    'Burger',
    'Pitsa',
    'Lavash',
    'Telefon',
    'Meva',
    'Santexnik',
    'Elektrik',
  ];

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String val) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      ref.read(restaurantQueryProvider.notifier).set(val);
    });
  }

  void _selectQuery(String q) {
    _controller.text = q;
    ref.read(restaurantQueryProvider.notifier).set(q);
  }

  @override
  Widget build(BuildContext context) {
    final restaurants = ref.watch(restaurantsProvider);
    final query = ref.watch(restaurantQueryProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Qidiruv', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ContentFrame(
        maxWidth: 860,
        child: Column(
        children: [
          // Zamonaviy qidiruv maydoni
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Container(
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.greyLight,
                borderRadius: BorderRadius.circular(18),
              ),
              child: TextField(
                controller: _controller,
                autofocus: false,
                onChanged: _onChanged,
                textInputAction: TextInputAction.search,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                decoration: InputDecoration(
                  hintText: 'Taom, mahsulot, do\'kon yoki usta...',
                  prefixIcon: const Icon(Icons.search_rounded, color: AppColors.dark, size: 22),
                  suffixIcon: query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.grey),
                          onPressed: () {
                            _controller.clear();
                            ref.read(restaurantQueryProvider.notifier).set('');
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
              ),
            ),
          ),

          // Ommabop so'rovlar chipslari
          if (query.isEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Ommabop qidiruvlar',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.grey,
                      ),
                ),
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _popularQueries.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final item = _popularQueries[i];
                  return ActionChip(
                    label: Text(item),
                    backgroundColor: isDark ? AppColors.darkSurface : AppColors.greyLight,
                    side: BorderSide(color: isDark ? Colors.white10 : AppColors.borderLight),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: isDark ? Colors.white : AppColors.dark,
                    ),
                    onPressed: () => _selectQuery(item),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Natijalar: mahsulotlar, ustalar va do'konlar
          Expanded(
            child: _Results(query: query, stores: restaurants),
          ),
        ],
        ),
      ),
    );
  }
}

class _Results extends ConsumerWidget {
  const _Results({required this.query, required this.stores});

  final String query;
  final AsyncValue<List<Restaurant>> stores;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = query.trim();
    final extras = text.isEmpty
        ? null
        : ref.watch(searchExtrasProvider(text)).asData?.value;
    final products = extras?.products ?? const <StoreProduct>[];
    final masters = extras?.masters ?? const <Master>[];

    return stores.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErrorView(
        message: friendlyError(e),
        onRetry: () => ref.invalidate(restaurantsProvider),
      ),
      data: (list) {
        if (list.isEmpty && products.isEmpty && masters.isEmpty) {
          return const EmptyView(
            icon: Icons.search_off_rounded,
            title: 'Hech narsa topilmadi',
            message: "Boshqa so'z bilan izlab ko'ring: masalan taom, "
                "mahsulot yoki usta yo'nalishi.",
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            if (products.isNotEmpty) ...[
              _Heading('Mahsulot va taomlar', products.length),
              for (final p in products) _ProductRow(item: p),
              const SizedBox(height: 14),
            ],
            if (masters.isNotEmpty) ...[
              _Heading('Ustalar', masters.length),
              for (final m in masters) _MasterRow(master: m),
              const SizedBox(height: 14),
            ],
            if (list.isNotEmpty) ...[
              if (text.isNotEmpty) _Heading("Do'konlar", list.length),
              for (final r in list)
                RestaurantCard(
                  restaurant: r,
                  onTap: () => context.push(AppRoutes.restaurantPath(r.id)),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.title, this.count);

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        '$title · $count',
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
      ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({required this.item});

  final StoreProduct item;

  @override
  Widget build(BuildContext context) {
    final (:product, :store) = item;
    return SoftCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      onTap: () => context.push(AppRoutes.restaurantPath(store.id)),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AppImage(
              store.isShop
                  ? product.imageUrl
                  : FoodImages.getProductImage(
                      product.name,
                      product.categoryName,
                      product.imageUrl,
                    ),
              width: 52,
              height: 52,
              fallbackIcon: Icons.shopping_bag_outlined,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(
                  store.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.grey),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            formatSom(product.price),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _MasterRow extends StatelessWidget {
  const _MasterRow({required this.master});

  final Master master;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      onTap: () => context.push(AppRoutes.masterPath(master.id)),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AppImage(
              master.photoUrl,
              width: 52,
              height: 52,
              fallbackIcon: Icons.engineering_rounded,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  master.fullName,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(
                  master.specialty ?? 'Usta',
                  style: const TextStyle(fontSize: 12, color: AppColors.grey),
                ),
              ],
            ),
          ),
          RatingLine(master.rating, count: master.ratingCount),
        ],
      ),
    );
  }
}

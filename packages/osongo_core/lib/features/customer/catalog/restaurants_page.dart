import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/food_images.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/ui.dart';
import '../../../models/restaurant.dart';
import '../../marketplace/marketplace_providers.dart';
import '../../../core/theme/app_tokens.dart';
import 'catalog_scaffold.dart';
import 'store_list_card.dart';

/// Do'kon rasmi; restoranda rasm bo'lmasa nomiga qarab tanlanadi.
String? storeImage(Restaurant r) =>
    r.isShop ? r.imageUrl : FoodImages.getRestaurantImage(r.name, r.imageUrl);

class RestaurantsPage extends ConsumerStatefulWidget {
  const RestaurantsPage({super.key});

  @override
  ConsumerState<RestaurantsPage> createState() => _RestaurantsPageState();
}

class _RestaurantsPageState extends ConsumerState<RestaurantsPage> {
  String? _category;

  @override
  Widget build(BuildContext context) {
    final args = (kind: 'restaurant', categoryId: _category);
    final stores = ref.watch(storesProvider(args));

    return CatalogScaffold(
      title: 'Restoranlar',
      onRefresh: () async {
        ref.invalidate(categoriesByKindProvider('food'));
        ref.invalidate(storesProvider(args));
      },
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpace.md,
            AppSpace.xs,
            AppSpace.md,
            AppSpace.md - 4,
          ),
          child: CatalogSearchField(hint: 'Restoran yoki taom qidiring...'),
        ),
        CategoryChipsBar(
          kind: 'food',
          selected: _category,
          onSelected: (id) => setState(() => _category = id),
        ),
        CatalogSection(
          value: stores,
          onRetry: () => ref.invalidate(storesProvider(args)),
          builder: (list) => list.isEmpty
              ? EmptyView(
                  icon: Icons.storefront_outlined,
                  title: 'Restoran topilmadi',
                  message: "Boshqa kategoriyani tanlang yoki qidiruvdan foydalaning.",
                  actionLabel: _category == null
                      ? null
                      : "Barchasini ko'rsatish",
                  onAction: _category == null
                      ? null
                      : () => setState(() => _category = null),
                )
              : StoreList(stores: list, title: 'Tavsiya etilgan'),
        ),
      ],
    );
  }
}

/// Do'konlar ro'yxati: telefonda bitta ustun, keng ekranda katakcha.
class StoreList extends StatelessWidget {
  const StoreList({super.key, required this.stores, required this.title});

  final List<Restaurant> stores;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        Text(
          "${stores.length} ta · reyting bo'yicha",
          style: const TextStyle(fontSize: 12, color: AppColors.grey),
        ),
        const SizedBox(height: AppSpace.md - 4),
        AdaptiveGrid(
          minItemWidth: 330,
          children: [for (final r in stores) StoreListCard(store: r)],
        ),
      ],
    );
  }
}

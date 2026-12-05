import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/error_mapper.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/content_frame.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/ui.dart';
import '../../../models/food_order.dart';
import '../../auth/providers/auth_providers.dart';
import 'orders_providers.dart';
import 'service_requests_tab.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;

    if (status == OrderStatus.delivered) {
      bg = AppColors.success.withValues(alpha: 0.12);
      fg = AppColors.success;
    } else if (status.isFailed) {
      bg = AppColors.error.withValues(alpha: 0.12);
      fg = AppColors.error;
    } else {
      bg = AppColors.primary.withValues(alpha: 0.12);
      fg = AppColors.primary;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.label,
        style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 12),
      ),
    );
  }
}

/// Mahsulot buyurtmalari va usta xizmatlari tarixi.
class OrdersPage extends ConsumerWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isGuest = ref.watch(
      profileProvider.select((p) => p.asData?.value.id == 'guest_user'),
    );
    if (isGuest) {
      return Scaffold(
        appBar: AppBar(title: const Text('Buyurtmalar')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const EmptyView(
                icon: Icons.receipt_long_rounded,
                title: "Buyurtmalaringiz shu yerda ko'rinadi",
                message:
                    'Buyurtma berish va kuzatish uchun hisobingizga kiring.',
              ),
              FilledButton(
                onPressed: () => context.push(AppRoutes.login),
                child: const Text('Kirish'),
              ),
            ],
          ),
        ),
      );
    }
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Buyurtmalar'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Mahsulotlar'),
              Tab(text: 'Xizmatlar'),
            ],
          ),
        ),
        body: const ContentFrame(
          maxWidth: 860,
          child: TabBarView(
            children: [_ProductOrdersTab(), ServiceRequestsTab()],
          ),
        ),
      ),
    );
  }
}

enum _OrderFilter {
  all('Barchasi'),
  active('Faol'),
  delivered('Yetkazilgan'),
  failed('Bekor qilingan');

  const _OrderFilter(this.label);
  final String label;

  bool test(FoodOrder o) => switch (this) {
    all => true,
    active => o.status.isActive,
    delivered => o.status == OrderStatus.delivered,
    failed => o.status.isFailed,
  };
}

class _ProductOrdersTab extends ConsumerStatefulWidget {
  const _ProductOrdersTab();

  @override
  ConsumerState<_ProductOrdersTab> createState() => _ProductOrdersTabState();
}

class _ProductOrdersTabState extends ConsumerState<_ProductOrdersTab> {
  var _filter = _OrderFilter.all;
  var _query = '';
  // Ro'yxat dangasa quriladi: qidiruv maydoni ekrandan chiqib qaytsa ham
  // matn saqlanib qolishi uchun controller holatda turadi.
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(FoodOrder o) {
    // Kartadagi "#1000003B" ko'rinishini nusxalab qidirsa ham topilsin.
    final q = _query.trim().toLowerCase().replaceFirst(RegExp(r'^#'), '');
    if (q.isEmpty) return true;
    return o.id.toLowerCase().contains(q) ||
        (o.restaurantName ?? '').toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(ordersProvider);

    return orders.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErrorView(
        message: friendlyError(e),
        onRetry: () => ref.invalidate(ordersProvider),
      ),
      data: (list) {
        if (list.isEmpty) {
          return const EmptyView(
            icon: Icons.receipt_long_rounded,
            title: "Buyurtmalar tarixi bo'sh",
            message: "Restoranlardan taom tanlang, birinchi buyurtmangiz shu yerda aks etadi.",
          );
        }
        final shown = list
            .where((o) => _filter.test(o) && _matches(o))
            .toList();
        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(ordersProvider);
            try {
              await ref.read(ordersProvider.future);
            } catch (_) {}
          },
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: 1 + (shown.isEmpty ? 1 : shown.length),
            itemBuilder: (context, index) {
              if (index > 0) {
                if (shown.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Text(
                      'Bu bo\'limda buyurtma yo\'q',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.grey),
                    ),
                  );
                }
                return _OrderCard(order: shown[index - 1]);
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _search,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: const InputDecoration(
                      hintText: "Buyurtma raqami yoki do'kon nomi",
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final f in _OrderFilter.values)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(
                                '${f.label} (${list.where(f.test).length})',
                              ),
                              selected: _filter == f,
                              onSelected: (_) => setState(() => _filter = f),
                              labelStyle: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: _filter == f ? Colors.white : null,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final FoodOrder order;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final fmt = DateFormat('dd.MM, HH:mm');
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isFailed = o.status.isFailed;
    final isDelivered = o.status == OrderStatus.delivered;
    void open() => context.push(AppRoutes.orderPath(o.id));
    final storeId = o.restaurantId;

    return SoftCard(
      margin: const EdgeInsets.only(bottom: 12),
      onTap: open,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusChip(status: o.status),
              const Spacer(),
              Text(
                '${fmt.format(o.createdAt)} · #${o.id.substring(0, 8).toUpperCase()}',
                style: const TextStyle(color: AppColors.grey, fontSize: 11.5),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isFailed
                      ? AppColors.error.withValues(alpha: 0.1)
                      : (isDark
                            ? AppColors.darkSurfaceElevated
                            : AppColors.primarySoft),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.storefront_rounded,
                  color: isFailed ? AppColors.error : AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      o.restaurantName ?? "Do'kon",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15.5,
                      ),
                    ),
                    Text(
                      o.addressText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.grey,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                formatSom(o.total),
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  decoration: isFailed ? TextDecoration.lineThrough : null,
                  color: isFailed ? AppColors.grey : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (o.status.isActive)
                Expanded(
                  child: FilledButton.icon(
                    onPressed: open,
                    icon: const Icon(Icons.near_me_rounded, size: 18),
                    label: const Text('Kuzatish'),
                  ),
                )
              else ...[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: open,
                    icon: const Icon(Icons.receipt_long_outlined, size: 18),
                    label: const Text('Chek'),
                  ),
                ),
                if (storeId != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () =>
                          context.push(AppRoutes.restaurantPath(storeId)),
                      icon: const Icon(Icons.replay_rounded, size: 18),
                      label: Text(isDelivered ? 'Qayta buyurtma' : "Do'konga"),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ],
      ),
    );
  }
}

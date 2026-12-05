import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/async_value_view.dart';
import '../../../core/widgets/content_frame.dart';
import '../../../core/widgets/ui.dart';
import '../../../models/food_order.dart';
import '../../../repositories/admin_repository.dart';
import '../admin_providers.dart';
import '../resources.dart';

/// Ko'rsatkichlar shu davr bo'yicha, o'sish undan oldingi teng davrga nisbatan.
const _period = 30;

final _pendingStores = tableQuery('restaurants', orderBy: 'name', ascending: true);
final _pendingMasters = tableQuery('masters');
final _recentOrders = tableQuery(
  'orders',
  select: 'id, status, created_at, restaurants(name)',
);

const _weekdays = ['Du', 'Se', 'Cho', 'Pa', 'Ju', 'Sha', 'Ya'];

/// Super Admin bosh sahifasi: platformaning umumiy ko'rinishi.
class DashboardPage extends ConsumerWidget {
  const DashboardPage({
    super.key,
    this.onOpenVerification,
    this.onOpenDisputes,
    this.onOpenServices,
    this.onOpenOrders,
  });

  final VoidCallback? onOpenVerification;
  final VoidCallback? onOpenDisputes;
  final VoidCallback? onOpenServices;
  final VoidCallback? onOpenOrders;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = adminAnalyticsProvider(_period);
    return ContentFrame(
      maxWidth: 1200,
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(adminAnalyticsProvider);
          ref.invalidate(adminTableProvider);
          await ref.read(current.future);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            const _Title(),
            const SizedBox(height: 16),
            AsyncValueView<DbRow>(
              value: ref.watch(current),
              onRetry: () => ref.invalidate(current),
              builder: (a) => _Overview(
                current: a,
                // Ikki davr yig'indisidan joriysini ayirib, oldingisini topamiz.
                twoPeriods: ref
                    .watch(adminAnalyticsProvider(_period * 2))
                    .asData
                    ?.value,
                onOpenDisputes: onOpenDisputes,
              ),
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, c) {
                final chart = _OrdersChartCard(onOpenOrders: onOpenOrders);
                final pending = _PendingCard(onOpen: onOpenVerification);
                if (c.maxWidth < 760) {
                  return Column(
                    children: [chart, const SizedBox(height: 14), pending],
                  );
                }
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 2, child: chart),
                      const SizedBox(width: 14),
                      Expanded(child: pending),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 14),
            _ServicesCard(onOpen: onOpenServices),
            const SizedBox(height: 14),
            _ActivityCard(onOpen: onOpenOrders),
          ],
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Umumiy ko'rinish",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
              ),
              SizedBox(height: 2),
              Text(
                "OsonGo platformasining real vaqt ko'rsatkichlari",
                style: TextStyle(fontSize: 12.5, color: AppColors.grey),
              ),
            ],
          ),
        ),
        LiveBadge('Tizim faol'),
      ],
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({
    required this.current,
    required this.twoPeriods,
    this.onOpenDisputes,
  });

  final DbRow current;
  final DbRow? twoPeriods;
  final VoidCallback? onOpenDisputes;

  int _n(DbRow? row, String key) => (row?[key] as num?)?.toInt() ?? 0;

  String? _growth(String key) {
    if (twoPeriods == null) return null;
    final now = _n(current, key);
    return growthText(now, _n(twoPeriods, key) - now);
  }

  @override
  Widget build(BuildContext context) {
    final orders = _growth('orders');
    final revenue = _growth('revenue');
    final complaints = _n(current, 'open_complaints');

    return AdaptiveGrid(
      minItemWidth: 200,
      children: [
        MetricCard(
          label: 'Jami buyurtmalar',
          value: NumberFormat.decimalPattern('en_US')
              .format(_n(current, 'orders'))
              .replaceAll(',', ' '),
          hint: orders == null
              ? 'oxirgi $_period kun'
              : '$orders oldingi $_period kunga',
        ),
        MetricCard(
          label: 'Platforma GMV',
          value: compactSom(_n(current, 'revenue')),
          hint: revenue == null ? "so'm" : "so'm · $revenue",
        ),
        MetricCard(
          label: 'Faol hamkorlar',
          value: '${_n(current, 'stores') + _n(current, 'masters')}',
          hint:
              "${_n(current, 'stores')} do'kon · ${_n(current, 'masters')} usta",
        ),
        MetricCard(
          label: 'Platforma daromadi',
          value: compactSom(_n(current, 'commission')),
          hint: complaints > 0 ? '$complaints ochiq shikoyat' : 'komissiya',
          hintColor: complaints > 0 ? AppColors.error : AppColors.success,
          onTap: complaints > 0 ? onOpenDisputes : null,
        ),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.title,
    required this.child,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? subtitle;
  final Widget? action;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      radius: 16,
      padding: const EdgeInsets.all(16),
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
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.grey,
                        ),
                      ),
                  ],
                ),
              ),
              ?action,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// Oxirgi 7 kunlik buyurtmalar: hafta kunlari bo'yicha ustunlar.
class _OrdersChartCard extends ConsumerWidget {
  const _OrdersChartCard({this.onOpenOrders});

  final VoidCallback? onOpenOrders;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final week = ref.watch(adminAnalyticsProvider(7)).asData?.value;
    final daily = [
      for (final d in (week?['daily'] as List? ?? const []))
        Map<String, dynamic>.from(d as Map),
    ];
    final days = daily.length > 7 ? daily.sublist(daily.length - 7) : daily;
    final bars = [
      for (final d in days)
        (
          _weekdays[DateTime.parse(d['day'] as String).weekday - 1],
          (d['orders'] as num).toInt(),
        ),
    ];
    final max = bars.fold<int>(0, (m, b) => b.$2 > m ? b.$2 : m);

    return _Panel(
      title: 'Buyurtmalar dinamikasi',
      subtitle: 'Oxirgi 7 kun · kunlik buyurtmalar',
      child: SizedBox(
        height: 150,
        child: bars.isEmpty
            ? const Center(
                child: Text(
                  "Ma'lumot yo'q",
                  style: TextStyle(color: AppColors.grey),
                ),
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final (label, value) in bars)
                    Expanded(
                      child: Tooltip(
                        message: '$label: $value ta',
                        triggerMode: TooltipTriggerMode.tap,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Container(
                              width: 26,
                              height: max == 0 ? 4 : 4 + 112 * value / max,
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              label,
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: AppColors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

/// Tasdiq kutayotgan do'kon va ustalar.
class _PendingCard extends ConsumerWidget {
  const _PendingCard({this.onOpen});

  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    bool pending(DbRow r) => r['verification_status'] == 'pending';
    final stores = ref.watch(adminTableProvider(_pendingStores));
    final masters = ref.watch(adminTableProvider(_pendingMasters));
    final rows = <(String, String)>[
      for (final r in stores.asData?.value ?? const <DbRow>[])
        if (pending(r))
          (
            r['name'] as String? ?? "Do'kon",
            r['kind'] == 'shop' ? 'Magazin' : 'Restoran',
          ),
      for (final r in masters.asData?.value ?? const <DbRow>[])
        if (pending(r))
          (r['full_name'] as String? ?? 'Usta', r['specialty'] as String? ?? 'Usta'),
    ];

    return _Panel(
      title: 'Tasdiqlash kutilmoqda',
      child: Column(
        children: [
          if (stores.isLoading || masters.isLoading)
            const LinearProgressIndicator(minHeight: 2)
          else if (rows.isEmpty)
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "Hammasi ko'rib chiqilgan",
                style: TextStyle(color: AppColors.grey, fontSize: 12.5),
              ),
            ),
          for (final (name, kind) in rows.take(5))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '$name · $kind',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  PillAction('Tekshirish', tone: PillTone.soft, onPressed: onOpen),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Bosh sahifa bo'limlari (servislar): admin ularni dasturchisiz boshqaradi.
class _ServicesCard extends ConsumerWidget {
  const _ServicesCard({this.onOpen});

  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows =
        ref.watch(adminTableProvider(servicesResource.query)).asData?.value ??
        const <DbRow>[];

    Widget field(String label, String value) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.greyLight,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 10.5, color: AppColors.grey),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.dark,
            ),
          ),
        ],
      ),
    );

    return _Panel(
      title: 'Dinamik xizmatlar konstruktori',
      subtitle: "Bosh sahifadagi xizmatlarni dasturchisiz sozlang",
      action: PillAction('+ Yangi xizmat', onPressed: onOpen),
      child: Column(
        children: [
          if (rows.isEmpty)
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "Xizmatlar hali qo'shilmagan",
                style: TextStyle(color: AppColors.grey, fontSize: 12.5),
              ),
            ),
          for (final r in rows.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AdaptiveGrid(
                minItemWidth: 150,
                spacing: 8,
                children: [
                  field('Xizmat nomi', r['title'] as String? ?? '—'),
                  field('Kod', r['code'] as String? ?? '—'),
                  field("Ilovadagi yo'l", r['route'] as String? ?? 'tez orada'),
                  field(
                    'Holati',
                    r['is_active'] == false ? "O'chirilgan" : 'Faol',
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ActivityCard extends ConsumerWidget {
  const _ActivityCard({this.onOpen});

  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows =
        ref.watch(adminTableProvider(_recentOrders)).asData?.value ??
        const <DbRow>[];
    final time = DateFormat('HH:mm');
    const style = TextStyle(fontSize: 12.5);

    return _Panel(
      title: "So'nggi faoliyat",
      action: onOpen == null
          ? null
          : PillAction(
              'Barchasi',
              tone: PillTone.soft,
              trailingArrow: true,
              onPressed: onOpen,
            ),
      child: Column(
        children: [
          if (rows.isEmpty)
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "Hali faoliyat yo'q",
                style: TextStyle(color: AppColors.grey, fontSize: 12.5),
              ),
            ),
          for (final r in rows.take(6))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Text(
                      '#${(r['id'] as String).substring(0, 8).toUpperCase()} · '
                      '${OrderStatus.fromString(r['status'] as String?).label}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: style,
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      (r['restaurants'] as Map?)?['name'] as String? ?? '—',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: style.copyWith(color: AppColors.grey),
                    ),
                  ),
                  Text(
                    time.format(
                      DateTime.parse(r['created_at'] as String).toLocal(),
                    ),
                    style: style.copyWith(color: AppColors.grey),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

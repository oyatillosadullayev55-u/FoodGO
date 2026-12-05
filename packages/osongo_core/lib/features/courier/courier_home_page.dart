import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../core/errors/error_mapper.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/earnings.dart';
import '../../core/utils/money.dart';
import '../../core/utils/phone.dart';
import '../../core/utils/route_estimate.dart';
import '../../core/widgets/content_frame.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/order_lines_view.dart';
import '../../core/widgets/ui.dart';
import '../../models/food_order.dart';
import '../auth/providers/auth_providers.dart';
import '../delivery/delivery_providers.dart';
import '../marketplace/marketplace_providers.dart';
import '../partner/documents_card.dart';
import '../partner/earnings_view.dart';
import '../partner/notifications_button.dart';
import '../partner/partner_scaffold.dart';
import 'courier_location.dart';
import 'courier_map.dart';
import 'pin_handover_dialog.dart';

/// Pastki menyudagi "Xarita" bo'limi tartibi.
const _mapTab = 1;

class CourierHomePage extends ConsumerStatefulWidget {
  const CourierHomePage({super.key});

  @override
  ConsumerState<CourierHomePage> createState() => _CourierHomePageState();
}

class _CourierHomePageState extends ConsumerState<CourierHomePage> {
  static const _activeStatuses = {
    OrderStatus.courierAssigned,
    OrderStatus.pickedUp,
    OrderStatus.onTheWay,
  };

  String? _busyOrderId;
  Set<String> _seenIds = {};
  bool _firstLoad = true;
  bool _hasActive = false;

  /// Kuryer "Rad etish" bosgan buyurtmalar: faqat shu qurilmada yashiriladi.
  final _skipped = <String>{};

  Future<void> _run(String orderId, Future<void> Function() action) async {
    setState(() => _busyOrderId = orderId);
    try {
      await action();
    } catch (e) {
      if (mounted) {
        ref.invalidate(availableOrdersProvider);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(friendlyError(e))));
      }
    } finally {
      if (mounted) setState(() => _busyOrderId = null);
    }
  }

  Future<void> _claim(FoodOrder o) =>
      _run(o.id, () => ref.read(deliveryRepositoryProvider).claimOrder(o.id));

  void _skip(FoodOrder o) {
    setState(() => _skipped.add(o.id));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text("Topshiriq ro'yxatdan yashirildi"),
        action: SnackBarAction(
          label: 'Qaytarish',
          onPressed: () => setState(() => _skipped.remove(o.id)),
        ),
      ),
    );
  }

  Future<void> _setStatus(FoodOrder o, OrderStatus s) async {
    if (s == OrderStatus.delivered) {
      final repo = ref.read(deliveryRepositoryProvider);
      final done = await showPinHandoverDialog(
        context,
        order: o,
        onSubmit: (code) => repo.confirmDelivery(o.id, code),
      );
      if (done == true) ref.invalidate(courierIncomeProvider);
      return;
    }
    await _run(
      o.id,
      () => ref.read(deliveryRepositoryProvider).setStatus(o.id, s),
    );
  }

  /// Faol buyurtma paytida joylashuv mijozga ko'rinishi uchun yuboriladi.
  Future<void> _shareLocation(LatLng position) async {
    try {
      await ref
          .read(marketplaceRepositoryProvider)
          .upsertCourierLocation(position.latitude, position.longitude);
    } catch (e) {
      // Tarmoq xatosi yetkazishni to'xtatmaydi, keyingi nuqta yuboriladi.
      debugPrint('Joylashuv yuborilmadi: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(courierPositionProvider);
    final myPos = me.asData?.value;
    final mine = ref.watch(courierOrdersProvider);
    final available = ref.watch(availableOrdersProvider);
    final name = ref.watch(profileProvider).asData?.value.fullName?.trim();

    final active = (mine.asData?.value ?? const <FoodOrder>[])
        .where((o) => _activeStatuses.contains(o.status))
        .toList();
    final current = active.isEmpty ? null : active.last;
    _hasActive = current != null;

    ref.listen(courierPositionProvider, (_, next) {
      final position = next.asData?.value;
      if (position != null && _hasActive) _shareLocation(position);
    });
    ref.listen(courierOrdersProvider, (prev, next) {
      bool busy(AsyncValue<List<FoodOrder>>? v) =>
          v?.asData?.value.any((o) => _activeStatuses.contains(o.status)) ??
          false;
      final position = ref.read(courierPositionProvider).asData?.value;
      // Buyurtma olingan zahoti birinchi nuqtani yuboramiz.
      if (!busy(prev) && busy(next) && position != null) {
        _shareLocation(position);
      }
    });

    ref.listen<AsyncValue<List<FoodOrder>>>(availableOrdersProvider, (
      prev,
      next,
    ) {
      final list = next.asData?.value;
      if (list == null) return;
      final ids = list.map((o) => o.id).toSet();
      if (!_firstLoad && !_hasActive && ids.difference(_seenIds).isNotEmpty) {
        HapticFeedback.heavyImpact();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Yangi buyurtma tushdi!')));
      }
      _seenIds = ids;
      _firstLoad = false;
    });

    final LatLng? target = current == null
        ? null
        : (current.status == OrderStatus.courierAssigned
              ? current.restaurantLocation
              : current.destination);

    final List<Widget> work;
    if (current != null) {
      work = [
        const _Heading('Faol yetkazma'),
        _ActiveCard(
          order: current,
          me: myPos,
          busy: _busyOrderId == current.id,
          onNext: (s) => _setStatus(current, s),
        ),
      ];
    } else {
      work = [
        const _Heading('Yangi topshiriq'),
        ...available.when(
          loading: () => const [
            Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
          error: (e, _) => [
            ErrorView(
              message: friendlyError(e),
              onRetry: () => ref.invalidate(availableOrdersProvider),
            ),
          ],
          data: (orders) {
            final shown = _sortByDistance([
              for (final o in orders)
                if (!_skipped.contains(o.id)) o,
            ], myPos);
            if (shown.isEmpty) return const [_WaitingCard()];
            return [
              for (final o in shown)
                _TaskCard(
                  order: o,
                  me: myPos,
                  busy: _busyOrderId == o.id,
                  onClaim: () => _claim(o),
                  onSkip: () => _skip(o),
                ),
            ];
          },
        ),
      ];
    }

    final banner = me.hasError
        ? _LocationBanner(
            error: me.error!,
            onRetry: () => ref.invalidate(courierPositionProvider),
          )
        : null;

    final tasks = ContentFrame(
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(availableOrdersProvider);
          ref.invalidate(courierOrdersProvider);
          ref.invalidate(courierIncomeProvider);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            ?banner,
            const _TodayCard(),
            const SizedBox(height: 18),
            ...work,
          ],
        ),
      ),
    );

    final map = Column(
      children: [
        ?banner,
        Expanded(
          child: CourierMap(
            me: myPos,
            restaurant: current?.restaurantLocation,
            customer: current?.destination,
            target: target,
          ),
        ),
      ],
    );

    return PartnerScaffold(
      title: 'Kuryer paneli',
      subtitle: name == null || name.isEmpty
          ? 'Assalomu alaykum'
          : 'Assalomu alaykum, $name',
      status: LiveBadge(current == null ? 'Ishda' : "Yo'lda"),
      actions: const [NotificationsButton()],
      tabs: [
        (
          icon: Icons.delivery_dining_rounded,
          label: 'Topshiriqlar',
          badge: current == null
              ? (available.asData?.value
                        .where((o) => !_skipped.contains(o.id))
                        .length ??
                    0)
              : 0,
          view: tasks,
        ),
        (icon: Icons.map_rounded, label: 'Xarita', badge: 0, view: map),
        (
          icon: Icons.bar_chart_rounded,
          label: 'Daromad',
          badge: 0,
          view: const _IncomeTab(),
        ),
        (
          icon: Icons.person_rounded,
          label: 'Profil',
          badge: 0,
          view: const _ProfileTab(),
        ),
      ],
    );
  }
}

/// Eng yaqin restorandagi buyurtma tepada.
List<FoodOrder> _sortByDistance(List<FoodOrder> orders, LatLng? me) {
  if (me == null) return orders;
  double distance(FoodOrder o) {
    final r = o.restaurantLocation;
    return r == null ? double.infinity : RouteEstimate.between(me, r).meters;
  }

  return [...orders]..sort((a, b) => distance(a).compareTo(distance(b)));
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
    );
  }
}

/// Bugungi daromad (yetkazib berish haqlari yig'indisi).
class _TodayCard extends ConsumerWidget {
  const _TodayCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(courierIncomeProvider).asData?.value ?? const [];
    final summary = EarningsSummary.from([
      for (final o in orders) (at: o.createdAt, amount: o.deliveryFee),
    ], now: DateTime.now());
    final average = summary.todayCount == 0
        ? 0
        : summary.today ~/ summary.todayCount;

    Widget stat(String label, String value) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 11),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return InkCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CapsLabel('Bugungi daromad', color: Colors.white60),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatSom(summary.today),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${summary.todayCount} ta yetkazma',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              stat("O'rtacha", formatSom(average)),
              const SizedBox(width: 8),
              stat('Shu oy', formatSom(summary.month)),
              const SizedBox(width: 8),
              stat('Oyda', '${summary.monthCount} ta'),
            ],
          ),
        ],
      ),
    );
  }
}

/// Bo'sh vaqtda: radar yangi buyurtmani qidirayotganini ko'rsatadi.
class _WaitingCard extends StatefulWidget {
  const _WaitingCard();

  @override
  State<_WaitingCard> createState() => _WaitingCardState();
}

class _WaitingCardState extends State<_WaitingCard>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  );

  @override
  void initState() {
    super.initState();
    // Tizim animatsiyalarni o'chirgan bo'lsa, radar qimirlamaydi.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
      _pulse.repeat();
    });
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            height: 56,
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (_, _) => CustomPaint(
                painter: _RadarPainter(_pulse.value),
                child: const Center(
                  child: Icon(
                    Icons.radar_rounded,
                    color: AppColors.primary,
                    size: 24,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Radar qidirmoqda',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    SizedBox(width: 6),
                    Icon(Icons.circle, size: 8, color: AppColors.success),
                  ],
                ),
                SizedBox(height: 2),
                Text(
                  "Do'kon buyurtmani tayyorlashi bilan shu yerda paydo "
                  "bo'ladi va telefon titraydi.",
                  style: TextStyle(color: AppColors.grey, fontSize: 12.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final maxR = size.shortestSide / 2;
    canvas.drawCircle(
      center,
      maxR * 0.62,
      Paint()..color = AppColors.primarySoft,
    );
    for (final shift in const [0.0, 0.5]) {
      final p = (t + shift) % 1;
      canvas.drawCircle(
        center,
        maxR * (0.4 + 0.6 * p),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = AppColors.primary.withValues(alpha: 0.45 * (1 - p)),
      );
    }
  }

  @override
  bool shouldRepaint(_RadarPainter old) => old.t != t;
}

class _InfoLine extends StatelessWidget {
  const _InfoLine(this.text, {this.bold = false, this.color});

  final String text;
  final bool bold;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Text(
        text,
        style: TextStyle(
          fontSize: bold ? 14 : 12,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w400,
          color: color ?? (bold ? null : AppColors.grey),
        ),
      ),
    );
  }
}

/// Olinishi mumkin bo'lgan buyurtma.
class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.order,
    required this.me,
    required this.busy,
    required this.onClaim,
    required this.onSkip,
  });

  final FoodOrder order;
  final LatLng? me;
  final bool busy;
  final VoidCallback onClaim;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final r = order.restaurantLocation;
    final c = order.destination;
    final toRest = (me != null && r != null)
        ? RouteEstimate.between(me!, r)
        : null;
    final trip = (r != null && c != null) ? RouteEstimate.between(r, c) : null;
    // available_orders() mijoz manzili va koordinatasini bermaydi: masofa
    // faqat do'kongacha, manzil buyurtma olingach ochiladi.
    final hidden = order.addressText == FoodOrder.hiddenAddress;
    final route = hidden
        ? toRest
        : (toRest != null && trip != null)
        ? toRest + trip
        : trip;

    return SoftCard(
      radius: 14,
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const StatusPill(
            'YANGI',
            color: AppColors.warningText,
            background: AppColors.warningSoft,
          ),
          const SizedBox(height: 8),
          Text(
            'Restoran: ${order.restaurantName ?? '—'}',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
          ),
          const SizedBox(height: 2),
          if (order.restaurantAddress != null)
            _InfoLine('Olish: ${order.restaurantAddress}'),
          if (hidden)
            _InfoLine(
              "Manzil buyurtmani olgach ko'rinadi",
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            )
          else
            _InfoLine('Yetkazish: ${order.addressText}'),
          if (route != null)
            _InfoLine(
              hidden
                  ? "Do'kongacha: ${route.distanceText} · ${route.timeText}"
                  : 'Masofa: ${route.distanceText} · ${route.timeText}',
            ),
          if (c == null && !hidden)
            const _InfoLine(
              'Mijoz joylashuvi xaritada belgilanmagan',
              color: AppColors.error,
            ),
          const SizedBox(height: 4),
          _InfoLine('Daromad: ${formatSom(order.deliveryFee)}', bold: true),
          _InfoLine('Mijozdan naqd: ${formatSom(order.total)}'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              PillAction('Qabul qilish', busy: busy, onPressed: onClaim),
              PillAction(
                'Rad etish',
                tone: PillTone.danger,
                onPressed: busy ? null : onSkip,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: AppColors.primaryLight),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
      ],
    );
  }
}

/// Olingan buyurtma: bosqich, manzil va keyingi qadam tugmasi.
class _ActiveCard extends StatelessWidget {
  const _ActiveCard({
    required this.order,
    required this.me,
    required this.busy,
    required this.onNext,
  });

  final FoodOrder order;
  final LatLng? me;
  final bool busy;
  final void Function(OrderStatus) onNext;

  @override
  Widget build(BuildContext context) {
    final toRestaurant = order.status == OrderStatus.courierAssigned;
    final target = toRestaurant ? order.restaurantLocation : order.destination;

    final stage = switch (order.status) {
      OrderStatus.courierAssigned => 'Restoranga boring',
      OrderStatus.pickedUp => 'Restorandan olindi',
      _ => "Yo'lda",
    };
    final next = switch (order.status) {
      OrderStatus.courierAssigned => OrderStatus.pickedUp,
      OrderStatus.pickedUp => OrderStatus.onTheWay,
      _ => OrderStatus.delivered,
    };
    final label = switch (next) {
      OrderStatus.pickedUp => 'Olib ketdim',
      OrderStatus.onTheWay => "Yo'lga chiqdim",
      _ => 'Yetkazib berdim',
    };

    final toTarget = (me != null && target != null)
        ? RouteEstimate.between(me!, target)
        : null;
    final afterPickup =
        (toRestaurant &&
            order.restaurantLocation != null &&
            order.destination != null)
        ? RouteEstimate.between(order.restaurantLocation!, order.destination!)
        : null;

    return SoftCard(
      radius: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SoftTag(stage),
          const SizedBox(height: 10),
          Text(
            toRestaurant
                ? 'Restoran: ${order.restaurantName ?? '—'}'
                : 'Mijoz manzili',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
          ),
          _InfoLine(
            toRestaurant ? (order.restaurantAddress ?? '') : order.addressText,
          ),
          const SizedBox(height: 8),
          if (toTarget != null)
            Wrap(
              spacing: 18,
              runSpacing: 6,
              children: [
                _Metric(
                  icon: Icons.straighten_rounded,
                  text: toTarget.distanceText,
                ),
                _Metric(
                  icon: Icons.schedule_rounded,
                  text: '~${toTarget.timeText}',
                ),
              ],
            )
          else
            _InfoLine(
              me == null
                  ? 'Joylashuvingiz aniqlanmoqda...'
                  : 'Manzil xaritada belgilanmagan',
            ),
          if (afterPickup != null)
            _InfoLine(
              'Keyin mijozgacha: ${afterPickup.distanceText} · '
              '~${afterPickup.timeText}',
            ),
          if (!toRestaurant && order.phone.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: () => callPhone(context, order.phone),
                icon: const Icon(Icons.phone_rounded, size: 18),
                label: Text(
                  order.phone,
                  semanticsLabel: "Mijozga qo'ng'iroq: ${order.phone}",
                ),
              ),
            ),
          const SizedBox(height: 4),
          _InfoLine('Mijozdan naqd: ${formatSom(order.total)}', bold: true),
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text(
                'Buyurtma tarkibi',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
              ),
              children: [OrderLinesView(orderId: order.id)],
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: busy ? null : () => onNext(next),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryLight,
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
              child: busy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      label,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
            ),
          ),
          const SizedBox(height: 6),
          TextButton.icon(
            onPressed: () => PartnerScaffold.openTab(context, _mapTab),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              foregroundColor: AppColors.primaryLight,
            ),
            iconAlignment: IconAlignment.end,
            icon: const Icon(Icons.arrow_forward_rounded, size: 15),
            label: const Text(
              "Xaritada yo'nalishni ochish",
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _IncomeTab extends ConsumerWidget {
  const _IncomeTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(courierIncomeProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErrorView(
            message: friendlyError(e),
            onRetry: () => ref.invalidate(courierIncomeProvider),
          ),
          data: (orders) => EarningsView(
            countLabel: 'ta yetkazish',
            onRefresh: () => ref.refresh(courierIncomeProvider.future),
            entries: [
              for (final o in orders)
                (
                  title: o.restaurantName ?? 'Buyurtma',
                  subtitle: o.addressText,
                  at: o.createdAt,
                  amount: o.deliveryFee,
                ),
            ],
          ),
        );
  }
}

class _ProfileTab extends ConsumerWidget {
  const _ProfileTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).asData?.value;
    return ContentFrame(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SoftCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                backgroundColor: AppColors.primary,
                child: Icon(Icons.person_rounded, color: Colors.white),
              ),
              title: Text(profile?.fullName ?? 'Kuryer'),
              subtitle: Text(profile?.phone ?? profile?.email ?? ''),
            ),
          ),
          const SizedBox(height: 14),
          const DocumentsCard(),
          const SizedBox(height: 14),
          TextButton.icon(
            onPressed: () => signOut(context, ref),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Hisobdan chiqish'),
          ),
        ],
      ),
    );
  }
}

class _LocationBanner extends StatelessWidget {
  const _LocationBanner({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final p = error is LocationProblem ? error as LocationProblem : null;

    return Material(
      color: AppColors.error.withValues(alpha: 0.12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            const Icon(
              Icons.location_off_rounded,
              color: AppColors.error,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                p?.message ?? "Joylashuvni aniqlab bo'lmadi",
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (p?.serviceOff == true)
              TextButton(
                onPressed: Geolocator.openLocationSettings,
                child: const Text('GPS'),
              ),
            if (p?.canOpenSettings == true)
              TextButton(
                onPressed: Geolocator.openAppSettings,
                child: const Text('Sozlamalar'),
              ),
            IconButton(
              tooltip: 'Qayta urinish',
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

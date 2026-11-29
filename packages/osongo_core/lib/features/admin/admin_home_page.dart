import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/brand_wordmark.dart';
import '../../core/widgets/ui.dart';
import '../../repositories/admin_repository.dart';
import '../auth/providers/auth_providers.dart';
import '../partner/partner_scaffold.dart';
import 'admin_people_page.dart';
import 'pages/admin_orders_page.dart';
import 'pages/dashboard_page.dart';
import 'pages/disputes_page.dart';
import 'pages/fraud_page.dart';
import 'pages/users_page.dart';
import 'pages/verification_page.dart';
import 'resource/resource_page.dart';
import 'resources.dart';

enum AdminSection {
  dashboard("Umumiy ko'rinish", Icons.dashboard_rounded),
  orders('Buyurtmalar', Icons.receipt_long_rounded),
  users('Foydalanuvchilar', Icons.people_rounded),
  staff('Xodimlar', Icons.badge_rounded),
  verification('Tasdiqlash', Icons.verified_user_rounded),
  services('Xizmatlar katalogi', Icons.apps_rounded),
  categories('Kategoriyalar', Icons.category_rounded),
  commissions('Komissiyalar', Icons.percent_rounded),
  plans('Tariflar', Icons.workspace_premium_rounded),
  subscriptions('Obunalar', Icons.card_membership_rounded),
  promotions('Marketing', Icons.campaign_rounded),
  notifications('Xabarnomalar', Icons.notifications_active_rounded),
  regions('Hududlar', Icons.map_rounded),
  finance('Moliya', Icons.account_balance_rounded),
  disputes('Shikoyatlar', Icons.gavel_rounded),
  fraud('Firibgarlik', Icons.shield_rounded);

  const AdminSection(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Super Admin boshqaruv paneli.
class AdminHomePage extends ConsumerStatefulWidget {
  const AdminHomePage({super.key, this.initial = AdminSection.dashboard});

  final AdminSection initial;

  @override
  ConsumerState<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends ConsumerState<AdminHomePage> {
  late AdminSection _section = widget.initial;

  void _open(AdminSection s) => setState(() => _section = s);

  Widget _page() => switch (_section) {
    AdminSection.dashboard => DashboardPage(
      onOpenVerification: () => _open(AdminSection.verification),
      onOpenDisputes: () => _open(AdminSection.disputes),
      onOpenServices: () => _open(AdminSection.services),
      onOpenOrders: () => _open(AdminSection.orders),
    ),
    AdminSection.orders => const AdminOrdersPage(),
    AdminSection.users => const UsersPage(),
    AdminSection.staff => const AdminPeoplePage(),
    AdminSection.verification => const VerificationPage(),
    AdminSection.services => ResourcePage(resource: servicesResource),
    AdminSection.categories => ResourcePage(resource: categoriesResource),
    AdminSection.commissions => ResourcePage(resource: commissionResource),
    AdminSection.plans => ResourcePage(resource: plansResource),
    AdminSection.subscriptions => ResourcePage(
      resource: subscriptionsResource,
    ),
    AdminSection.promotions => ResourcePage(resource: promotionsResource),
    AdminSection.notifications => ResourcePage(
      resource: notificationsResource,
    ),
    AdminSection.regions => ResourcePage(resource: regionsResource),
    AdminSection.finance => ResourcePage(
      resource: transactionsResource,
      header: (rows) => FinanceSummary(rows: rows),
    ),
    AdminSection.disputes => const DisputesPage(),
    AdminSection.fraud => const FraudPage(),
  };

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 1000;
    // Har bo'lim o'z holati bilan yangidan quriladi.
    final page = KeyedSubtree(key: ValueKey(_section), child: _page());

    if (!isWide) {
      return Scaffold(
        appBar: AppBar(
          title: Text(_section.label),
          actions: const [SignOutButton(), SizedBox(width: 6)],
        ),
        drawer: Drawer(
          backgroundColor: AppColors.scaffold,
          child: SafeArea(
            child: Builder(
              builder: (drawerContext) => _Menu(
                selected: _section,
                onSelected: (s) {
                  Navigator.pop(drawerContext);
                  _open(s);
                },
              ),
            ),
          ),
        ),
        body: page,
      );
    }

    return Scaffold(
      body: Column(
        children: [
          _TopBar(onOpen: _open),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 0, 16),
                  child: SizedBox(
                    width: 230,
                    child: SoftCard(
                      radius: 16,
                      padding: EdgeInsets.zero,
                      child: _Menu(selected: _section, onSelected: _open),
                    ),
                  ),
                ),
                Expanded(child: page),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Keng ekrandagi yuqori panel: brend, qidiruv va hisob.
class _TopBar extends ConsumerWidget {
  const _TopBar({required this.onOpen});

  final ValueChanged<AdminSection> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final name = ref.watch(profileProvider).asData?.value.fullName?.trim();

    return Material(
      color: isDark ? AppColors.darkSurface : Colors.white,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 64,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BrandWordmark(size: 21),
                    CapsLabel('Super admin', color: AppColors.primaryLight),
                  ],
                ),
                const SizedBox(width: 40),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: SizedBox(
                        height: 40,
                        child: TextField(
                          textInputAction: TextInputAction.search,
                          // Qidiruv foydalanuvchilar bo'limida bajariladi.
                          onSubmitted: (_) => onOpen(AdminSection.users),
                          style: const TextStyle(fontSize: 13),
                          decoration: InputDecoration(
                            hintText:
                                'Buyurtma, hamkor yoki foydalanuvchi qidirish...',
                            hintStyle: const TextStyle(
                              fontSize: 13,
                              color: AppColors.grey,
                            ),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              size: 19,
                            ),
                            filled: true,
                            fillColor: isDark
                                ? AppColors.darkSurfaceElevated
                                : AppColors.greyLight,
                            contentPadding: EdgeInsets.zero,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 24),
                const Text(
                  'UZ',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => onOpen(AdminSection.notifications),
                  child: const Text('Bildirishnomalar'),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Hisob',
                  onSelected: (_) => signOut(context, ref),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'out', child: Text('Chiqish')),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      name == null || name.isEmpty ? 'Admin' : name,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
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

class _Menu extends StatelessWidget {
  const _Menu({required this.selected, required this.onSelected});

  final AdminSection selected;
  final ValueChanged<AdminSection> onSelected;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(8, 6, 8, 8),
          child: CapsLabel('Boshqaruv'),
        ),
        for (final s in AdminSection.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: ListTile(
              dense: true,
              visualDensity: VisualDensity.compact,
              selected: s == selected,
              selectedTileColor: isDark
                  ? AppColors.darkSurfaceElevated
                  : AppColors.primarySoft,
              selectedColor: AppColors.primaryLight,
              textColor: isDark ? Colors.white70 : AppColors.dark,
              iconColor: AppColors.grey,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              leading: Icon(s.icon, size: 17),
              minLeadingWidth: 18,
              title: Text(
                s.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: s == selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              onTap: () => onSelected(s),
            ),
          ),
      ],
    );
  }
}

/// Bajarilgan va kutilayotgan summalar turi bo'yicha.
class FinanceSummary extends StatelessWidget {
  const FinanceSummary({super.key, required this.rows});

  final List<DbRow> rows;

  @override
  Widget build(BuildContext context) {
    int sum(String kind, {String? status}) => rows
        .where(
          (r) =>
              r['kind'] == kind &&
              r['status'] != 'cancelled' &&
              (status == null || r['status'] == status),
        )
        .fold(0, (total, r) => total + (r['amount'] as num).toInt());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdaptiveGrid(
          minItemWidth: 210,
          children: [
            for (final (kind, icon, color) in const [
              ('commission', Icons.trending_up_rounded, AppColors.success),
              ('subscription', Icons.card_membership_rounded, AppColors.primary),
              ('payout', Icons.north_east_rounded, AppColors.warning),
              ('refund', Icons.undo_rounded, AppColors.error),
            ])
              StatTile(
                label: transactionKinds[kind]!,
                value: formatSom(sum(kind)),
                icon: icon,
                color: color,
                hint: 'Kutilmoqda: ${formatSom(sum(kind, status: 'pending'))}',
              ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          "Hisob-kitob qaydlari (oxirgi 500 ta). To'lov tizimi ulanmagan: "
          "pul o'tkazmalari tashqarida bajariladi.",
          style: TextStyle(fontSize: 12, color: AppColors.grey),
        ),
      ],
    );
  }
}

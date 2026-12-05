import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_flavor.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/content_frame.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/ui.dart';
import '../../auth/data/user_profile.dart';
import '../../auth/providers/auth_providers.dart';
import '../../marketplace/marketplace_providers.dart';
import '../cart/cart_provider.dart';
import '../home/home_page.dart' show showFavoritesSheet;
import '../orders/orders_providers.dart';
import '../support/feedback_dialogs.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final signedIn = ref.watch(supabaseProvider).auth.currentSession != null;

    return Scaffold(
      body: SafeArea(
        child: ContentFrame(
          maxWidth: 720,
          child: profile.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => ErrorView(
              message: friendlyError(e),
              onRetry: () => ref.invalidate(profileProvider),
            ),
            data: (p) => ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.md,
                AppSpace.sm,
                AppSpace.md,
                AppSpace.xl,
              ),
              children: [
                _ProfileHeader(profile: p, signedIn: signedIn),
                const SizedBox(height: AppSpace.lg),

                if (p.role != UserRole.customer || p.ownsRestaurant) ...[
                  _MenuSection(
                    title: 'Boshqaruv paneli',
                    items: [
                      _MenuItem(
                        icon: switch (p.role) {
                          UserRole.admin => Icons.admin_panel_settings_outlined,
                          UserRole.courier => Icons.delivery_dining_outlined,
                          UserRole.master => Icons.engineering_outlined,
                          _ => Icons.storefront_outlined,
                        },
                        title: _panelApp(p).appName,
                        subtitle: 'Panel shu nomdagi alohida ilovada ochiladi',
                        onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Bu panel "${_panelApp(p).appName}" ilovasida '
                              'ochiladi.',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.lg),
                ],

                _MenuSection(
                  title: 'Buyurtmalar',
                  items: [
                    _MenuItem(
                      icon: Icons.receipt_long_outlined,
                      title: 'Buyurtmalar tarixi',
                      subtitle: 'Kuzatish, chek va qayta buyurtma',
                      onTap: () => context.go(AppRoutes.customerOrders),
                    ),
                    _MenuItem(
                      icon: Icons.favorite_border_rounded,
                      title: 'Sevimlilar',
                      subtitle: "Saqlangan do'kon va restoranlar",
                      onTap: () => showFavoritesSheet(context),
                    ),
                    _MenuItem(
                      icon: Icons.handyman_outlined,
                      title: 'Usta chaqirish',
                      subtitle: 'Santexnik, elektrik va boshqalar',
                      onTap: () => context.push(AppRoutes.masters),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.lg),

                _MenuSection(
                  title: 'Ilova',
                  items: [
                    _MenuItem(
                      icon: Icons.notifications_none_rounded,
                      title: 'Xabarlar',
                      subtitle: 'Buyurtma holati va aksiyalar',
                      onTap: () => context.go(AppRoutes.customerMessages),
                    ),
                    _MenuItem(
                      icon: Icons.support_agent_rounded,
                      title: 'Yordam va shikoyat',
                      subtitle: 'Muammo haqida xabar berish',
                      onTap: () => signedIn
                          ? showComplaintDialog(context)
                          : context.push(AppRoutes.login),
                    ),
                    _MenuItem(
                      icon: Icons.info_outline_rounded,
                      title: 'Ilova haqida',
                      subtitle: '${AppFlavor.current.appName} 1.0.0',
                      onTap: () => showAboutDialog(
                        context: context,
                        applicationName: AppFlavor.current.appName,
                        applicationVersion: '1.0.0',
                        applicationLegalese:
                            'Ovqat, magazinlar, ustalar va yetkazib berish.',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.lg),

                if (!signedIn)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    onPressed: () => context.push(AppRoutes.login),
                    icon: const Icon(Icons.login_rounded),
                    label: const Text('Tizimga kirish'),
                  )
                else
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      foregroundColor: AppColors.error,
                      backgroundColor: Colors.transparent,
                      side: const BorderSide(
                        color: AppColors.errorBorder,
                        width: 1.5,
                      ),
                    ),
                    onPressed: () async {
                      // Savat va sevimlilar qurilmada saqlanadi: keyingi
                      // foydalanuvchi oldingisinikini ko'rmasligi uchun
                      // tozalanadi. Notifierlar await dan oldin olinadi.
                      final cart = ref.read(cartProvider.notifier);
                      final favorites = ref.read(favoritesProvider.notifier);
                      await ref.read(authRepositoryProvider).signOut();
                      cart.clear();
                      await favorites.clear();
                      if (!context.mounted) return;
                      ref.invalidate(profileProvider);
                      if (context.mounted) context.go(AppRoutes.login);
                    },
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Hisobdan chiqish'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Gradient sarlavha: ism, telefon va uchta ko'rsatkich (Figma: "05 Profil").
class _ProfileHeader extends ConsumerWidget {
  const _ProfileHeader({required this.profile, required this.signedIn});

  final UserProfile profile;
  final bool signedIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = profile;
    final name = signedIn && (p.fullName?.trim().isNotEmpty ?? false)
        ? p.fullName!.trim()
        : 'Mehmon';
    // Mehmonda buyurtma yo'q: so'rov yubormaymiz.
    final orders = signedIn
        ? ref.watch(ordersProvider).asData?.value.length
        : null;
    final services = signedIn
        ? ref.watch(myServiceRequestsProvider).asData?.value.length
        : null;
    final saved = ref.watch(favoritesProvider).length;

    Widget stat(String value, String label) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(AppSpace.md - 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 11.5),
            ),
          ],
        ),
      ),
    );

    return InkCard(
      padding: const EdgeInsets.all(AppSpace.lg - 4),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.2),
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: signedIn
                    ? Text(
                        name.characters.first.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      )
                    : const Icon(Icons.person_rounded, color: Colors.white),
              ),
              const SizedBox(width: AppSpace.md - 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      signedIn
                          ? (p.phone ?? p.email ?? '')
                          : 'Buyurtma berish uchun hisobingizga kiring',
                      maxLines: 2,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Row(
            children: [
              stat(orders == null ? '—' : '$orders', 'Buyurtma'),
              const SizedBox(width: AppSpace.sm),
              stat('$saved', 'Sevimli'),
              const SizedBox(width: AppSpace.sm),
              stat(services == null ? '—' : '$services', 'Xizmat'),
            ],
          ),
        ],
      ),
    );
  }
}

class _MenuSection extends StatelessWidget {
  const _MenuSection({required this.title, required this.items});

  final String title;
  final List<_MenuItem> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: AppSpace.xs,
            bottom: AppSpace.sm,
          ),
          child: CapsLabel(title),
        ),
        SoftCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const Divider(height: 1, indent: 68),
                _MenuTile(item: items[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({required this.item});

  final _MenuItem item;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: item.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.md,
          vertical: AppSpace.md - 2,
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.darkSurfaceElevated
                    : AppColors.primarySoft,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(item.icon, color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: AppSpace.md - 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  Text(
                    item.subtitle,
                    style: const TextStyle(fontSize: 12, color: AppColors.grey),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.greyMuted),
          ],
        ),
      ),
    );
  }
}

class _MenuItem {
  const _MenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}

/// Restoranga egalik qiladigan mijoz hisobi restoran ilovasidan foydalanadi.
AppFlavor _panelApp(UserProfile p) => AppFlavor.forRole(
  p.ownsRestaurant && p.role == UserRole.customer
      ? UserRole.restaurant
      : p.role,
);

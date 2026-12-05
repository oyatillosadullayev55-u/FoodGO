import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../auth/providers/auth_providers.dart';

typedef PartnerTab = ({
  IconData icon,
  String label,
  Widget view,
  int badge,
});

/// Hamkor panellari qolipi: telefonda pastki menyu, keng ekranda yon panel.
class PartnerScaffold extends StatefulWidget {
  const PartnerScaffold({
    super.key,
    required this.title,
    required this.tabs,
    this.subtitle,
    this.status,
    this.actions = const [],
    this.banner,
  });

  final String title;

  /// Sarlavha ostidagi salomlashish: "Salom, Osh Markazi 👋".
  final String? subtitle;

  /// Sarlavha yonidagi holat: "Online", "Ishda".
  final Widget? status;
  final List<PartnerTab> tabs;
  final List<Widget> actions;

  /// Sarlavha ostidagi ogohlantirish (masalan, tasdiq kutilmoqda).
  final Widget? banner;

  /// Ichki sahifadan boshqa tabni ochish ("Boshqaruv" tugmalari uchun).
  static void openTab(BuildContext context, int index) =>
      context.findAncestorStateOfType<_PartnerScaffoldState>()?._select(index);

  @override
  State<PartnerScaffold> createState() => _PartnerScaffoldState();
}

class _PartnerScaffoldState extends State<PartnerScaffold> {
  int _index = 0;

  void _select(int i) => setState(() => _index = i);

  Widget _icon(PartnerTab t) => Badge.count(
    count: t.badge,
    isLabelVisible: t.badge > 0,
    backgroundColor: AppColors.accentRed,
    child: Icon(t.icon),
  );

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 900;
    final index = _index.clamp(0, widget.tabs.length - 1);
    final body = Column(
      children: [
        ?widget.banner,
        Expanded(child: widget.tabs[index].view),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: widget.subtitle == null ? kToolbarHeight : 64,
        centerTitle: false,
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    widget.title,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (widget.status != null) ...[
                  const SizedBox(width: 10),
                  widget.status!,
                ],
              ],
            ),
            if (widget.subtitle != null)
              Text(
                widget.subtitle!,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
        actions: [...widget.actions, const SizedBox(width: 6)],
      ),
      body: isWide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: index,
                  onDestinationSelected: _select,
                  labelType: NavigationRailLabelType.all,
                  indicatorColor: AppColors.primarySoft,
                  destinations: [
                    for (final t in widget.tabs)
                      NavigationRailDestination(
                        icon: _icon(t),
                        label: Text(t.label),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ],
            )
          : body,
      bottomNavigationBar: isWide
          ? null
          : _PillBar(tabs: widget.tabs, index: index, onSelected: _select),
    );
  }
}

/// Telefondagi pastki menyu: tanlangan bo'lim binafsha "pill".
class _PillBar extends StatelessWidget {
  const _PillBar({
    required this.tabs,
    required this.index,
    required this.onSelected,
  });

  final List<PartnerTab> tabs;
  final int index;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 8),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.10),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            for (var i = 0; i < tabs.length; i++)
              Expanded(
                child: Semantics(
                  selected: i == index,
                  button: true,
                  child: Material(
                    color: i == index
                        ? AppColors.primaryLight
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => onSelected(i),
                      child: SizedBox(
                        height: 38,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    tabs[i].label,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: i == index
                                          ? Colors.white
                                          : (isDark
                                                ? Colors.white70
                                                : AppColors.dark),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (tabs[i].badge > 0)
                              Positioned(
                                top: -4,
                                right: 0,
                                child: Badge.count(
                                  count: tabs[i].badge,
                                  backgroundColor: AppColors.accentRed,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Barcha hamkor va admin panellari uchun chiqish.
Future<void> signOut(BuildContext context, WidgetRef ref) async {
  try {
    await ref.read(pushServiceProvider).unregister();
  } catch (_) {
    // Push sozlanmagan bo'lsa ham chiqish davom etadi
  }
  await ref.read(authRepositoryProvider).signOut();
  ref.invalidate(profileProvider);
  if (context.mounted) context.go(AppRoutes.login);
}

class SignOutButton extends ConsumerWidget {
  const SignOutButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      tooltip: 'Chiqish',
      icon: const Icon(Icons.logout_rounded),
      onPressed: () => signOut(context, ref),
    );
  }
}

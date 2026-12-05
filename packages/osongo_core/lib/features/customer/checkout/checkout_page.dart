import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_map.dart';
import '../../../core/widgets/content_frame.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/ui.dart';
import '../../auth/providers/auth_providers.dart';
import '../cart/cart_provider.dart';
import '../orders/orders_providers.dart';

class CheckoutPage extends ConsumerStatefulWidget {
  const CheckoutPage({super.key});

  @override
  ConsumerState<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends ConsumerState<CheckoutPage> {
  final _formKey = GlobalKey<FormState>();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  final _note = TextEditingController();
  bool _loading = false;
  bool _leaveAtDoor = false;
  LatLng? _destination;

  late final String _idempotencyKey = _newKey();

  static String _newKey() {
    final r = Random.secure();
    return '${DateTime.now().microsecondsSinceEpoch}-${r.nextInt(1 << 31)}';
  }

  @override
  void initState() {
    super.initState();
    final profile = ref
        .read(profileProvider)
        .maybeWhen(data: (p) => p, orElse: () => null);
    if (profile?.phone != null) _phone.text = profile!.phone!;
  }

  @override
  void dispose() {
    _address.dispose();
    _phone.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    if (ref.read(supabaseProvider).auth.currentSession == null) {
      final goLogin = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Tizimga kirish kerak'),
          content: const Text(
            'Buyurtma berish uchun hisobingiz bilan kiring yoki '
            "ro'yxatdan o'ting.",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Bekor qilish'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Kirish'),
            ),
          ],
        ),
      );
      if (goLogin == true && mounted) context.go(AppRoutes.login);
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    if (_destination == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Xaritada uy joylashuvini belgilang')),
      );
      return;
    }

    final cart = ref.read(cartProvider);
    final restaurant = cart.restaurant;
    if (cart.isEmpty || restaurant == null) return;

    setState(() => _loading = true);
    try {
      final fullNote = [
        if (_leaveAtDoor) "Eshik oldida qoldiring (qo'ng'iroq qilmang)",
        if (_note.text.trim().isNotEmpty) _note.text.trim(),
      ].join(' · ');

      // Foydalanuvchi RPC paytida sahifadan chiqib ketsa ham buyurtma
      // yaratilgach savat tozalanishi shart: aks holda checkout qayta
      // ochilganda yangi idempotency kaliti bilan takror buyurtma ketadi.
      // Shu sabab notifier va container await dan oldin olinadi.
      final cartNotifier = ref.read(cartProvider.notifier);
      final container = ProviderScope.containerOf(context, listen: false);
      final orderId = await ref
          .read(ordersRepositoryProvider)
          .createOrder(
            restaurantId: restaurant.id,
            items: cart.items,
            address: _address.text.trim(),
            phone: Validators.cleanPhone(_phone.text),
            note: fullNote.isEmpty ? null : fullNote,
            lat: _destination!.latitude,
            lng: _destination!.longitude,
            idempotencyKey: _idempotencyKey,
          );
      cartNotifier.clear();
      container.invalidate(ordersProvider);
      if (mounted) context.go(AppRoutes.orderPath(orderId));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(friendlyError(e))));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    if (cart.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Buyurtma berish')),
        body: const EmptyView(
          icon: Icons.shopping_basket_outlined,
          title: "Savatingiz bo'sh",
        ),
      );
    }

    final total = cart.subtotal + kDeliveryFee;

    return Scaffold(
      appBar: AppBar(title: const Text('Buyurtma berish')),
      body: ContentFrame(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.md,
              AppSpace.xs,
              AppSpace.md,
              AppSpace.lg,
            ),
            children: [
              StepIndicator(
                steps: const ['Savat', 'Manzil', 'Tasdiq'],
                current: _destination == null ? 1 : 2,
              ),
              const SizedBox(height: AppSpace.md),

              // 1. Manzil
              _Section(
                title: 'Yetkazib berish manzili',
                trailing: _destination == null
                    ? const ImagePill(
                        label: 'Majburiy',
                        color: AppColors.errorSoft,
                        textColor: AppColors.error,
                      )
                    : const ImagePill(
                        icon: Icons.check_rounded,
                        label: 'Belgilandi',
                        color: AppColors.successSoft,
                        textColor: AppColors.successText,
                      ),
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: AppMap(
                      points: [
                        if (cart.restaurant?.location != null)
                          MapPoint(
                            point: cart.restaurant!.location!,
                            icon: Icons.storefront_rounded,
                            color: AppColors.primary,
                            label: cart.restaurant!.name,
                          ),
                        if (_destination != null)
                          MapPoint(
                            point: _destination!,
                            icon: Icons.home_rounded,
                            color: AppColors.accentPurple,
                          ),
                      ],
                      center: _destination ?? cart.restaurant?.location,
                      zoom: 13,
                      height: 200,
                      onTap: (point) => setState(() => _destination = point),
                    ),
                  ),
                  Row(
                    children: [
                      Icon(
                        _destination == null
                            ? Icons.touch_app_rounded
                            : Icons.check_circle_rounded,
                        size: 16,
                        color: _destination == null
                            ? AppColors.error
                            : AppColors.success,
                      ),
                      const SizedBox(width: AppSpace.sm - 2),
                      Expanded(
                        child: Text(
                          _destination == null
                              ? 'Xaritani bosib uyingizni belgilang: kuryer aynan shu nuqtaga keladi'
                              : 'Uyingiz belgilandi. Kerak bo\'lsa xaritani qayta bosing.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: _destination == null
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: _destination == null
                                ? AppColors.error
                                : AppColors.grey,
                          ),
                        ),
                      ),
                    ],
                  ),
                  TextFormField(
                    controller: _address,
                    minLines: 1,
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      hintText: "Ko'cha, uy, xonadon, pod'ezd, qavat",
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                    validator: (v) => (v ?? '').trim().length < 5
                        ? "Manzilni to'liq kiriting"
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.md),

              // 2. Aloqa va izoh
              _Section(
                title: 'Aloqa va izoh',
                children: [
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      hintText: 'Telefon raqami (+998...)',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    validator: Validators.phone,
                  ),
                  TextFormField(
                    controller: _note,
                    maxLines: 2,
                    minLines: 1,
                    decoration: const InputDecoration(
                      hintText: "Kuryer uchun izoh (mo'ljal, domofon kodi)",
                      prefixIcon: Icon(Icons.chat_bubble_outline_rounded),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _leaveAtDoor,
                    onChanged: (val) => setState(() => _leaveAtDoor = val),
                    title: const Text(
                      'Eshik oldida qoldirish',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: const Text(
                      "Kuryer eshik oldiga qo'yib ketadi, qo'ng'iroq qilmaydi",
                      style: TextStyle(fontSize: 12, color: AppColors.grey),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.md),

              // 3. To'lov
              const _Section(
                title: "To'lov usuli",
                children: [
                  _PaymentOption(
                    icon: Icons.payments_outlined,
                    title: 'Naqd pul',
                    subtitle: 'Buyurtmani olganingizda kuryerga beriladi',
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.md),

              // 4. Tarkib va hisob
              _Section(
                title: cart.restaurant?.name ?? 'Buyurtma tarkibi',
                children: [
                  for (final i in cart.items)
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${i.quantity} × ${i.product.name}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          formatSom(i.total),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  const Divider(height: AppSpace.sm),
                  SummaryRow(
                    label: 'Mahsulotlar summasi',
                    value: formatSom(cart.subtotal),
                  ),
                  SummaryRow(
                    label: 'Yetkazib berish',
                    value: formatSom(kDeliveryFee),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        header: SummaryRow(
          label: "Jami to'lov",
          value: formatSom(total),
          emphasized: true,
        ),
        child: FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: _loading ? null : _submit,
          child: _loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.onPrimary,
                  ),
                )
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Buyurtma berish · ${formatSom(total)}'),
                ),
        ),
      ),
    );
  }
}

/// Sarlavhali karta: forma bo'limlari uchun.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children, this.trailing});

  final String title;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          for (final child in children) ...[
            const SizedBox(height: AppSpace.md - 4),
            child,
          ],
        ],
      ),
    );
  }
}

class _PaymentOption extends StatelessWidget {
  const _PaymentOption({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      selected: true,
      label: "$title, tanlangan to'lov usuli",
      child: Container(
        padding: const EdgeInsets.all(AppSpace.md - 4),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurfaceElevated : AppColors.primarySoft,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.primary, width: 1.5),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(icon, color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: AppSpace.md - 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(color: AppColors.grey, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.radio_button_checked_rounded,
              color: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/error_mapper.dart';
import '../../../core/config/app_flavor.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/brand_wordmark.dart';
import '../../../core/widgets/content_frame.dart';
import '../../../core/widgets/ui.dart';
import '../providers/auth_providers.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .signIn(email: _email.text.trim(), password: _password.text);
      ref.invalidate(profileProvider);
      if (mounted) context.go(AppRoutes.gate);
    } catch (e) {
      if (mounted) {
        if (_isEmailNotConfirmed(e)) {
          await _showUnconfirmedDialog();
        } else {
          _showMessage(friendlyError(e));
        }
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _isEmailNotConfirmed(Object error) {
    if (error is! AuthException) return false;
    final m = error.message.toLowerCase();
    return m.contains('email not confirmed') ||
        m.contains('email not verified') ||
        m.contains('not confirmed');
  }

  Future<void> _showUnconfirmedDialog() async {
    final resend = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Email tasdiqlanmagan'),
        content: Text(
          '${_email.text.trim()} manzili hali tasdiqlanmagan. '
          'Emailingizga yuborilgan havolani bosing.\n\n'
          'Xat kelmagan bo\'lsa, qayta yuborishimiz mumkin.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Bekor qilish'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Qayta yuborish'),
          ),
        ],
      ),
    );
    if (resend != true || !mounted) return;

    try {
      await ref
          .read(authRepositoryProvider)
          .resendConfirmation(_email.text.trim());
      if (mounted) {
        _showMessage(
          'Tasdiqlash xati qayta yuborildi. Emailingizni tekshiring.',
        );
      }
    } catch (e) {
      if (mounted) _showMessage(friendlyError(e));
    }
  }

  Future<void> _forgotPassword() async {
    final email = await showDialog<String>(
      context: context,
      builder: (_) => _ForgotPasswordDialog(initialEmail: _email.text.trim()),
    );
    if (!mounted || email == null) return;

    if (email.isEmpty || !email.contains('@')) {
      _showMessage("To'g'ri email manzil kiriting");
      return;
    }

    setState(() => _loading = true);
    try {
      await ref.read(authRepositoryProvider).resetPassword(email);
      _email.text = email;
      if (!mounted) return;
      final useCode = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Xat yuborildi'),
          content: Text(
            '$email manziliga tiklash xati yuborildi.\n\n'
            "1) Xatdagi havolani ilova ochiq turgan kompyuterda oching.\n"
            "2) Xatda 6 xonali kod ham bo'lsa, uni shu yerga kiritib, "
            'telefondan ham yangilashingiz mumkin.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Yopish'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Kod bilan tiklash'),
            ),
          ],
        ),
      );
      if (useCode == true && mounted) {
        context.go(
          '${AppRoutes.resetPassword}?email=${Uri.encodeComponent(email)}',
        );
      }
    } catch (e) {
      if (mounted) _showMessage(friendlyError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final flavor = AppFlavor.current;
    final top = MediaQuery.paddingOf(context).top;

    final form = Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Xush kelibsiz!',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const Text(
            'Hisobingizga kiring',
            style: TextStyle(color: AppColors.grey, fontSize: 14),
          ),
          const SizedBox(height: AppSpace.md + 2),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(
              hintText: 'Email manzil',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: Validators.email,
          ),
          const SizedBox(height: AppSpace.md - 4),
          TextFormField(
            controller: _password,
            obscureText: _obscure,
            autofillHints: const [AutofillHints.password],
            onFieldSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              hintText: 'Parol',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                tooltip: _obscure ? "Parolni ko'rsatish" : 'Parolni yashirish',
                icon: Icon(
                  _obscure
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AppColors.grey,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            validator: Validators.password,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _loading ? null : _forgotPassword,
              child: const Text(
                'Parolni unutdingizmi?',
                style: TextStyle(fontSize: 13),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.xs),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: _loading ? null : _submit,
            child: _loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.onPrimary,
                    ),
                  )
                : const Text('Kirish'),
          ),
        ],
      ),
    );

    return Scaffold(
      body: AutofillGroup(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            // Gradient sarlavha (Figma: "06 Kirish")
            Container(
              decoration: const BoxDecoration(
                gradient: AppColors.brandGradient,
              ),
              padding: EdgeInsets.fromLTRB(
                AppSpace.lg,
                top + AppSpace.xl,
                AppSpace.lg,
                AppSpace.xl + 48,
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                    ),
                    child: const BrandLogo(size: 72),
                  ),
                  const SizedBox(height: AppSpace.md - 4),
                  const BrandWordmark(size: 30, onDark: true),
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    flavor.loginSubtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -48),
              child: ContentFrame(
                maxWidth: 440,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppRadius.xl),
                          boxShadow: AppColors.overlayShadow,
                        ),
                        child: SoftCard(
                          radius: AppRadius.xl,
                          padding: const EdgeInsets.all(AppSpace.lg - 2),
                          child: form,
                        ),
                      ),
                      if (flavor.allowsGuest) ...[
                        const SizedBox(height: AppSpace.md),
                        const Row(
                          children: [
                            Expanded(child: Divider()),
                            Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: AppSpace.md - 4,
                              ),
                              child: Text(
                                'yoki',
                                style: TextStyle(
                                  color: AppColors.grey,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                            Expanded(child: Divider()),
                          ],
                        ),
                        const SizedBox(height: AppSpace.md),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                          ),
                          onPressed: () => context.go(AppRoutes.customerHome),
                          icon: const Icon(
                            Icons.person_outline_rounded,
                            size: 20,
                          ),
                          label: const Text('Mehmon sifatida davom etish'),
                        ),
                      ],
                      if (flavor.allowsRegistration) ...[
                        const SizedBox(height: AppSpace.sm),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              "Hisobingiz yo'qmi?",
                              style: TextStyle(
                                color: AppColors.grey,
                                fontSize: 13.5,
                              ),
                            ),
                            TextButton(
                              onPressed: () => context.go(AppRoutes.register),
                              child: const Text(
                                "Ro'yxatdan o'tish",
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        ),
                      ] else ...[
                        const SizedBox(height: AppSpace.md),
                        const _InfoNote(
                          "Hisobni administrator beradi. Email va parolni "
                          'undan oling.',
                        ),
                      ],
                    ],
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

class _InfoNote extends StatelessWidget {
  const _InfoNote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(AppSpace.md - 2),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: AppColors.primary,
          ),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 12.5, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _ForgotPasswordDialog extends StatefulWidget {
  const _ForgotPasswordDialog({required this.initialEmail});

  final String initialEmail;

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialEmail,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Parolni tiklash'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Email manzilingizni kiriting — parolni yangilash havolasini '
            'yuboramiz.',
            style: TextStyle(fontSize: 13.5, height: 1.4),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.emailAddress,
            autofocus: true,
            onSubmitted: (value) => Navigator.of(context).pop(value.trim()),
            decoration: const InputDecoration(
              hintText: 'Email manzil',
              prefixIcon: Icon(Icons.email_outlined),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Bekor qilish'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('Yuborish'),
        ),
      ],
    );
  }
}

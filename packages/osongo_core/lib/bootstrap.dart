import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/app_flavor.dart';
import 'core/constants/env.dart';
import 'core/errors/error_mapper.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/auth_link.dart';

/// Oltita ilova uchun umumiy ishga tushirish. Farqi faqat [flavor] va
/// [routes] da: har bir apps/*/lib/main.dart faylida o'zining sahifalari beriladi.
Future<void> bootstrap({
  required AppFlavor flavor,
  required List<RouteBase> routes,
}) async {
  WidgetsFlutterBinding.ensureInitialized();

  // Ushlanmagan xatolar ilovani jimgina yiqitmasin: konsolga yoziladi.
  FlutterError.onError = (details) {
    debugPrint('Flutter xatosi: ${details.exceptionAsString()}');
    if (details.stack != null) debugPrint(details.stack.toString());
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Ushlanmagan xato: $error');
    debugPrint(stack.toString());
    return true;
  };

  AppFlavor.current = flavor;
  initRouter(flavor, routes);

  // Havoladan kelgan ma'lumotni Supabase o'qib tozalashidan oldin saqlaymiz.
  final fromRecoveryLink = isPasswordRecoveryLink();
  final linkError = passwordRecoveryLinkError();

  // Buzilgan havola GoRouter'ni chalg'itmasligi uchun avval tozalanadi.
  if (linkError != null) cleanAuthLinkFromAddressBar();

  try {
    await Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabaseAnonKey,
    );
  } catch (e) {
    if (fromRecoveryLink || linkError != null) {
      cleanAuthLinkFromAddressBar();
      reloadPage();
      return;
    }
    // Supabase'siz OsonGoApp `Supabase.instance` da yiqiladi: o'rniga
    // xato oynasi va qayta urinish tugmasi ko'rsatiladi.
    debugPrint('Supabase ishga tushmadi: $e');
    runApp(
      BootstrapErrorApp(
        message: friendlyError(e),
        onRetry: () => bootstrap(flavor: flavor, routes: routes),
      ),
    );
    return;
  }

  // Sessiya o'qilgach tokenni manzil qatoridan olib tashlaymiz.
  if (linkError == null) cleanAuthLinkFromAddressBar();

  runApp(
    ProviderScope(
      retry: appRetry,
      child: OsonGoApp(
        initialRecovery: fromRecoveryLink,
        recoveryLinkError: linkError,
      ),
    ),
  );
}

/// Ilova ishga tusha olmaganda (masalan internet yo'q) ko'rsatiladigan oyna.
class BootstrapErrorApp extends StatefulWidget {
  const BootstrapErrorApp({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final Future<void> Function() onRetry;

  @override
  State<BootstrapErrorApp> createState() => _BootstrapErrorAppState();
}

class _BootstrapErrorAppState extends State<BootstrapErrorApp> {
  bool _busy = false;

  Future<void> _retry() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.onRetry();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.wifi_off_rounded, size: 56),
                  const SizedBox(height: 16),
                  const Text(
                    "Ilovani ishga tushirib bo'lmadi",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(widget.message, textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _busy ? null : _retry,
                    icon: _busy
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh_rounded),
                    label: const Text('Qayta urinish'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

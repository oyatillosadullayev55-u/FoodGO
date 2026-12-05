import 'package:osongo_core/bootstrap.dart';
import 'package:osongo_core/core/config/app_flavor.dart';
import 'package:osongo_core/core/router/routes_shop.dart';

/// "OsonGo Magazin": magazin egalari uchun: buyurtmalar, mahsulot, ombor va savdo.
Future<void> main() => bootstrap(
  flavor: AppFlavor.shop,
  routes: shopRoutes(),
);

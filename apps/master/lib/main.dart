import 'package:osongo_core/bootstrap.dart';
import 'package:osongo_core/core/config/app_flavor.dart';
import 'package:osongo_core/core/router/routes_master.dart';

/// "OsonGo Usta": ustalar uchun: xizmat so'rovlari, ish holati, daromad va baholar.
Future<void> main() => bootstrap(
  flavor: AppFlavor.master,
  routes: masterRoutes(),
);

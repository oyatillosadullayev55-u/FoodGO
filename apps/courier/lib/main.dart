import 'package:osongo_core/bootstrap.dart';
import 'package:osongo_core/core/config/app_flavor.dart';
import 'package:osongo_core/core/router/routes_courier.dart';

/// "OsonGo Kuryer": kuryerlar uchun: yetkazish vazifalari, xarita va daromad.
Future<void> main() => bootstrap(
  flavor: AppFlavor.courier,
  routes: courierRoutes(),
);

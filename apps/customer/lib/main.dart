import 'package:osongo_core/bootstrap.dart';
import 'package:osongo_core/core/config/app_flavor.dart';
import 'package:osongo_core/core/router/routes_customer.dart';

/// "OsonGo": ovqat, magazinlar, ustalar va yetkazib berish bitta ilovada.
Future<void> main() => bootstrap(
  flavor: AppFlavor.customer,
  routes: customerRoutes(),
);

import 'package:osongo_core/bootstrap.dart';
import 'package:osongo_core/core/config/app_flavor.dart';
import 'package:osongo_core/core/router/routes_restaurant.dart';

/// "OsonGo Restoran": restoran egalari uchun: buyurtmalar, menyu va daromad.
Future<void> main() => bootstrap(
  flavor: AppFlavor.restaurant,
  routes: restaurantRoutes(),
);

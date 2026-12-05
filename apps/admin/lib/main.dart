import 'package:osongo_core/bootstrap.dart';
import 'package:osongo_core/core/config/app_flavor.dart';
import 'package:osongo_core/core/router/routes_admin.dart';

/// "OsonGo Admin": super Admin boshqaruv paneli.
Future<void> main() => bootstrap(
  flavor: AppFlavor.admin,
  routes: adminRoutes(),
);

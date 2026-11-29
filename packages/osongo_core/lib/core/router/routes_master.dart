import 'package:go_router/go_router.dart';

import '../../features/auth/data/user_profile.dart';
import '../../features/master/master_home_page.dart';
import '../widgets/role_guard.dart';
import 'app_router.dart';
import 'routes_common.dart';

/// "OsonGo Usta" ilovasi yo'llari.
List<RouteBase> masterRoutes() => [
  ...commonRoutes(),
  GoRoute(
    path: AppRoutes.masterHome,
    builder: (_, _) => const RoleGuard(
      allowed: {UserRole.master},
      child: MasterHomePage(),
    ),
  ),
];

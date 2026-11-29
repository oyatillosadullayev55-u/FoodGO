import 'package:flutter_test/flutter_test.dart';
import 'package:osongo_core/core/config/app_flavor.dart';
import 'package:osongo_core/core/router/routes_admin.dart';

void main() {
  test("ilova o'z nomi va yo'llari bilan yig'iladi", () {
    expect(AppFlavor.admin.appName, 'OsonGo Admin');
    // Kirish sahifalari va ilovaning o'z paneli.
    expect(adminRoutes().length, greaterThan(4));
  });
}

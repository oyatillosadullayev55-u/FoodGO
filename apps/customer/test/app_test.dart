import 'package:flutter_test/flutter_test.dart';
import 'package:osongo_core/core/config/app_flavor.dart';
import 'package:osongo_core/core/router/routes_customer.dart';

void main() {
  test("ilova o'z nomi va yo'llari bilan yig'iladi", () {
    expect(AppFlavor.customer.appName, 'OsonGo');
    // Kirish sahifalari va ilovaning o'z paneli.
    expect(customerRoutes().length, greaterThan(4));
  });
}

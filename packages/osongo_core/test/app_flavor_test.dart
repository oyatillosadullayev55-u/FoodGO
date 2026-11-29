import 'package:flutter_test/flutter_test.dart';
import 'package:osongo_core/core/config/app_flavor.dart';
import 'package:osongo_core/features/auth/data/user_profile.dart';

UserProfile p(UserRole r) => UserProfile(id: 'x', role: r);

void main() {
  test("oltita ilova, har birining o'z nomi bor", () {
    expect(AppFlavor.values, hasLength(6));
    expect(
      {for (final a in AppFlavor.values) a.appName},
      hasLength(AppFlavor.values.length),
    );
  });

  test("ro'yxatdan o'tish va mehmon rejimi faqat mijozda", () {
    for (final app in AppFlavor.values) {
      final isCustomer = app == AppFlavor.customer;
      expect(app.allowsRegistration, isCustomer, reason: app.name);
      expect(app.allowsGuest, isCustomer, reason: app.name);
    }
  });

  test('admin ilovasi faqat adminni qabul qiladi', () {
    expect(AppFlavor.admin.accepts(p(UserRole.admin)), isTrue);
    expect(AppFlavor.admin.accepts(p(UserRole.customer)), isFalse);
    expect(AppFlavor.customer.accepts(p(UserRole.admin)), isFalse);
  });
}

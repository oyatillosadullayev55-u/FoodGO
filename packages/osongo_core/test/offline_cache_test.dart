import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osongo_core/core/utils/offline_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  const offline = SocketException('Failed host lookup: example.supabase.co');

  test("internet bo'lmasa oxirgi saqlangan ro'yxat qaytadi", () async {
    final fresh = [
      {'id': 's1', 'name': 'Burger House'},
    ];
    expect(await OfflineCache.rows('stores', () async => fresh), fresh);
    await Future<void>.delayed(Duration.zero); // yozish tugashi uchun

    final saved = await OfflineCache.rows('stores', () async => throw offline);
    expect(saved, fresh);

    final row = {'id': 'm1', 'full_name': 'Ali Usta'};
    await OfflineCache.row('master.m1', () async => row);
    await Future<void>.delayed(Duration.zero);
    expect(await OfflineCache.row('master.m1', () async => throw offline), row);
  });

  test("hech narsa saqlanmagan bo'lsa tarmoq xatosi o'zgarmay chiqadi", () {
    expect(
      OfflineCache.rows('yangi', () async => throw offline),
      throwsA(isA<SocketException>()),
    );
  });

  test("ruxsat yoki baza xatosida eski ma'lumot ko'rsatilmaydi", () async {
    await OfflineCache.rows('k', () async => [{'id': 1}]);
    await Future<void>.delayed(Duration.zero);
    expect(
      OfflineCache.rows('k', () async => throw StateError('permission denied')),
      throwsA(isA<StateError>()),
    );
  });

  test('clear() faqat kesh yozuvlarini o\'chiradi', () async {
    SharedPreferences.setMockInitialValues({'cart': 'x'});
    await OfflineCache.rows('k', () async => [{'id': 1}]);
    await Future<void>.delayed(Duration.zero);
    await OfflineCache.clear();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {'cart'});
  });

  test('cacheFor: tinglovchi ketgandan keyin ham natija xotirada turadi', () async {
    var loads = 0;
    final provider = FutureProvider.autoDispose<int>((ref) {
      ref.cacheFor(const Duration(minutes: 5));
      return ++loads;
    });
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final sub = container.listen(provider, (_, _) {});
    expect(await container.read(provider.future), 1);
    sub.close();
    await Future<void>.delayed(Duration.zero);

    container.listen(provider, (_, _) {});
    expect(await container.read(provider.future), 1, reason: 'qayta yuklanmadi');
    expect(loads, 1);
  });
}

/// Lokal (127.0.0.1) soxta PostgREST server: repository qanday so'rov
/// yuborishini yozib oladi va 06-migratsiyadagi mehmon (anon) ustun
/// ruxsatlarini taqlid qiladi. Haqiqiy Supabase'ga ulanmaydi.
///
/// Diqqat: faqat oddiy `test()` ichida ishlating. `testWidgets` binding'i
/// HTTP so'rovlarini soxta 400 javobga almashtiradi.
library;

import 'dart:convert';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

class RecordedRequest {
  RecordedRequest(this.method, this.uri, this.body);

  final String method;
  final Uri uri;
  final Object? body;

  /// `/rest/v1/` dan keyingi qism: jadval nomi yoki `rpc/<funksiya>`.
  String get resource => uri.path.replaceFirst('/rest/v1/', '');
  String? get select => uri.queryParameters['select'];
}

typedef FakeResponse = (int status, Object? body);

/// 06-migratsiya: anon bu ustunlarni o'qiy olmaydi (va `*` ham).
const anonHiddenColumns = <String, Set<String>>{
  'restaurants': {'owner_id', 'owner_email', 'commission_percent'},
  'masters': {'user_id', 'commission_percent'},
  'reviews': {'customer_id'},
};

class FakePostgrest {
  late HttpServer _server;
  final requests = <RecordedRequest>[];

  /// true: so'rov mehmon (anon) nomidan, ustun ruxsatlari tekshiriladi.
  bool anon = true;

  /// Javob: resurs bo'yicha. Topilmasa `[]`.
  FakeResponse Function(RecordedRequest request) handler = (_) => (200, []);

  String get url => 'http://127.0.0.1:${_server.port}';

  Future<void> start() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server.listen(_handle);
  }

  Future<void> close() => _server.close(force: true);

  SupabaseClient client() => SupabaseClient(
    url,
    'test-anon-key',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );

  Future<void> _handle(HttpRequest req) async {
    final text = await utf8.decodeStream(req);
    final body = text.isEmpty ? null : jsonDecode(text);
    final recorded = RecordedRequest(req.method, req.uri, body);
    requests.add(recorded);

    final (status, payload) = _deniedForAnon(recorded) ?? handler(recorded);
    final res = req.response
      ..statusCode = status
      ..headers.contentType = ContentType.json;
    res.write(jsonEncode(payload));
    await res.close();
  }

  /// Postgres `permission denied` (42501) — xuddi anon `select *` dagidek.
  FakeResponse? _deniedForAnon(RecordedRequest r) {
    if (!anon || r.method != 'GET') return null;
    final select = r.select;
    if (select == null) return null;
    final relations = parseSelect(r.resource, select);
    for (final MapEntry(key: table, value: columns) in relations.entries) {
      final hidden = anonHiddenColumns[table];
      if (hidden == null) continue;
      final bad = columns.firstWhere(
        (c) => c == '*' || hidden.contains(c),
        orElse: () => '',
      );
      if (bad.isNotEmpty) {
        return (
          401,
          {
            'code': '42501',
            'message': 'permission denied for table $table ($bad)',
            'details': null,
            'hint': null,
          },
        );
      }
    }
    return null;
  }
}

/// `id, name, restaurants!inner(id,name), categories(name)` →
/// `{table: [id, name], restaurants: [id, name], categories: [name]}`.
Map<String, List<String>> parseSelect(String table, String select) {
  final result = <String, List<String>>{};
  var i = 0;
  final s = select.replaceAll(RegExp(r'\s'), '');

  void parse(String relation) {
    final cols = result.putIfAbsent(relation, () => []);
    var token = StringBuffer();
    while (i < s.length) {
      final ch = s[i++];
      if (ch == ',') {
        if (token.isNotEmpty) cols.add(token.toString());
        token = StringBuffer();
      } else if (ch == '(') {
        // "alias:relation!hint(...)" → relation
        var name = token.toString();
        name = name.contains(':') ? name.split(':').last : name;
        name = name.split('!').first;
        cols.add(name);
        token = StringBuffer();
        parse(name);
      } else if (ch == ')') {
        if (token.isNotEmpty) cols.add(token.toString());
        return;
      } else {
        token.write(ch);
      }
    }
    if (token.isNotEmpty) cols.add(token.toString());
  }

  parse(table);
  // "alias:column" va "column::cast" → column
  return {
    for (final e in result.entries)
      e.key: [for (final c in e.value) c.split('::').first.split(':').last],
  };
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'env.dart';

const _key = 'server_url_v1';

/// "192.168.1.10:8000" -> "http://192.168.1.10:8000/api/v1"; "https://resto.id" -> "https://resto.id/api/v1".
/// Mengembalikan null bila bukan alamat http/https yang valid.
String? normalizeServerUrl(String input) {
  var s = input.trim();
  if (s.isEmpty) return null;
  if (!s.contains('://')) s = 'http://$s';
  final uri = Uri.tryParse(s);
  if (uri == null || uri.host.isEmpty || !(uri.scheme == 'http' || uri.scheme == 'https')) return null;

  var path = uri.path.replaceAll(RegExp(r'/+$'), '');
  if (path.isEmpty) {
    path = '/api/v1';
  } else if (!path.endsWith('/api/v1')) {
    path = '$path/api/v1';
  }
  return Uri(scheme: uri.scheme, host: uri.host, port: uri.hasPort ? uri.port : null, path: path).toString();
}

/// Alamat tersimpan (atau bawaan build). Dipanggil di main() sebelum runApp agar sesi pertama sudah memakai alamat yang benar.
Future<String> loadSavedServerUrl() async {
  final p = await SharedPreferences.getInstance();
  return p.getString(_key) ?? Env.apiBaseUrl;
}

/// Di-override di main() dengan hasil [loadSavedServerUrl].
final initialServerUrlProvider = Provider<String>((_) => Env.apiBaseUrl);

class ServerUrl extends Notifier<String> {
  @override
  String build() => ref.watch(initialServerUrlProvider);

  Future<void> set(String url) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, url);
    state = url;
  }

  Future<void> resetToDefault() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_key);
    state = Env.apiBaseUrl;
  }
}

final serverUrlProvider = NotifierProvider<ServerUrl, String>(ServerUrl.new);

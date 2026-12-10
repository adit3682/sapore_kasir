import 'package:flutter_test/flutter_test.dart';
import 'package:sapore_kasir/core/config/server_url.dart';

void main() {
  test('alamat LAN tanpa skema dilengkapi http dan /api/v1', () {
    expect(normalizeServerUrl('192.168.1.10'), 'http://192.168.1.10/api/v1');
    expect(normalizeServerUrl('192.168.1.10:8000'), 'http://192.168.1.10:8000/api/v1');
    expect(normalizeServerUrl('  kasir.local  '), 'http://kasir.local/api/v1');
  });

  test('skema, port, dan path yang sudah benar dipertahankan', () {
    expect(normalizeServerUrl('http://kasir.local/'), 'http://kasir.local/api/v1');
    expect(normalizeServerUrl('https://resto.example.com/api/v1'), 'https://resto.example.com/api/v1');
    expect(normalizeServerUrl('https://resto.example.com/api/v1/'), 'https://resto.example.com/api/v1');
    expect(normalizeServerUrl('https://resto.example.com'), 'https://resto.example.com/api/v1');
  });

  test('aplikasi di subfolder mendapat /api/v1 di belakangnya', () {
    expect(normalizeServerUrl('https://mapantekno.com/sapore/public'), 'https://mapantekno.com/sapore/public/api/v1');
  });

  test('alamat tidak valid ditolak', () {
    expect(normalizeServerUrl(''), isNull);
    expect(normalizeServerUrl('   '), isNull);
    expect(normalizeServerUrl('ftp://192.168.1.10'), isNull);
    expect(normalizeServerUrl('http://'), isNull);
  });
}

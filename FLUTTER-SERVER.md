# Tambalan app kasir: alamat server bisa diatur dari app

Tanpa ini, alamat server tertanam saat build (`--dart-define`), padahal IP server tiap restoran berbeda. Dengan tambalan ini, kasir/admin mengisi alamat
sekali di layar login (Pengaturan server), tersimpan di HP, dan satu APK bisa dipakai di semua restoran.

1. Salin isi zip ke proyek Flutter: menimpa `lib/core/config/env.dart`, `lib/core/network/api_client.dart`, `lib/main.dart`; menambah
   `lib/core/config/server_url.dart`, `lib/features/server/server_settings_page.dart`, `test/server_url_test.dart`. Tidak ada dependency baru.
2. `lib/router.dart`:
   - import: `import 'features/server/server_settings_page.dart';`
   - tambahkan rute: `GoRoute(path: '/server', builder: (_, __) => const ServerSettingsPage()),`
   - pada `redirect`, kasus `AuthStatus.signedOut` ganti menjadi:
     `return (loc == '/login' || loc == '/server') ? null : '/login';`
3. `lib/features/auth/login_page.dart`: tambahkan tombol di bawah tombol Masuk (import `package:go_router/go_router.dart` bila belum):
```dart
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => context.push('/server'),
                child: const Text('Pengaturan server'),
              ),
```
4. `android/app/src/main/AndroidManifest.xml`: pada tag `<application ...>` pastikan ada `android:usesCleartextTraffic="true"` (server LAN memakai http).

## Perilaku
- Mengisi `192.168.1.10` otomatis menjadi `http://192.168.1.10/api/v1`; `192.168.1.10:8000` menjadi `http://192.168.1.10:8000/api/v1`; alamat https penuh dipertahankan.
- **Uji koneksi** memanggil API dan menjelaskan hasilnya (terjangkau, bukan API SAPORÉ, atau tidak terjangkau).
- Mengganti alamat: sesi login dan cache katalog milik server lama dihapus, lalu kembali ke login. Antrean offline tidak dihapus; app memberi tahu bila ada isinya.
- Alamat bawaan build (`--dart-define=API_BASE_URL=...`) tetap dipakai bila belum pernah diatur.

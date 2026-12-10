/// Nilai bawaan saat build. Alamat server bisa diubah dari dalam app (Pengaturan server) tanpa build ulang.
/// Contoh build: flutter build apk --release --dart-define=API_BASE_URL=http://192.168.1.10/api/v1
/// 10.0.2.2 = localhost komputer dari emulator Android.
class Env {
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://sapore.mapantekno.com/api/v1',
  );
  static const deviceName = String.fromEnvironment('DEVICE_NAME', defaultValue: 'sapore-kasir-android');
}

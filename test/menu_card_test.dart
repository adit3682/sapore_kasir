import 'package:flutter_test/flutter_test.dart';
import 'package:sapore_kasir/features/pos/menu_card.dart';

void main() {
  test('alamat foto dari APP_URL localhost dipasang ke alamat server yang dipakai app', () {
    expect(
      rebaseImageUrl('http://localhost/storage/menu-images/a.jpg', 'http://192.168.1.10:8000/api/v1'),
      'http://192.168.1.10:8000/storage/menu-images/a.jpg',
    );
    expect(
      rebaseImageUrl('http://127.0.0.1:8000/storage/menu-images/a.jpg', 'http://192.168.1.10/api/v1'),
      'http://192.168.1.10/storage/menu-images/a.jpg',
    );
  });

  test('aplikasi di subfolder mempertahankan awalan dari alamat API', () {
    expect(
      rebaseImageUrl('https://x.test/storage/menu-images/a.jpg', 'https://mapantekno.com/sapore/public/api/v1'),
      'https://mapantekno.com/sapore/public/storage/menu-images/a.jpg',
    );
    // APP_URL yang sudah berisi subfolder tidak digandakan.
    expect(
      rebaseImageUrl('https://mapantekno.com/sapore/public/storage/menu-images/a.jpg', 'https://mapantekno.com/sapore/public/api/v1'),
      'https://mapantekno.com/sapore/public/storage/menu-images/a.jpg',
    );
  });

  test('alamat yang bukan /storage/ dibiarkan', () {
    expect(rebaseImageUrl('https://cdn.test/img/a.jpg', 'http://192.168.1.10/api/v1'), 'https://cdn.test/img/a.jpg');
  });
}

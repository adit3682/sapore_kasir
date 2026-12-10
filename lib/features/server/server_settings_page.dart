import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/env.dart';
import '../../core/config/server_url.dart';
import '../../core/storage/token_storage.dart';
import '../../core/theme/sapore_theme.dart';
import '../auth/auth_controller.dart';
import '../catalog/catalog_cache.dart';
import '../orders/pending_queue.dart';

/// Alamat server restoran (mis. 192.168.1.10). Bisa dibuka dari layar login, jadi tidak perlu build ulang per restoran.
class ServerSettingsPage extends ConsumerStatefulWidget {
  const ServerSettingsPage({super.key});
  @override
  ConsumerState<ServerSettingsPage> createState() => _ServerSettingsPageState();
}

class _ServerSettingsPageState extends ConsumerState<ServerSettingsPage> {
  late final TextEditingController _url;
  bool _busy = false;
  String? _message;
  bool _ok = false;

  @override
  void initState() {
    super.initState();
    _url = TextEditingController(text: ref.read(serverUrlProvider));
  }

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _test() async {
    final url = normalizeServerUrl(_url.text);
    if (url == null) {
      setState(() { _ok = false; _message = 'Alamat tidak valid. Contoh: 192.168.1.10 atau http://192.168.1.10:8000'; });
      return;
    }
    setState(() { _busy = true; _message = null; });
    try {
      final dio = Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 4),
        receiveTimeout: const Duration(seconds: 4),
        validateStatus: (_) => true, // jawaban HTTP apa pun berarti server terjangkau
        headers: {'Accept': 'application/json'},
      ));
      final r = await dio.get('$url/catalog');
      final api = r.statusCode == 200 || r.statusCode == 401;
      setState(() {
        _ok = api;
        _message = api
            ? 'Server terjangkau dan API SAPORÉ menjawab.'
            : 'Server menjawab (HTTP ${r.statusCode}) tetapi bukan API SAPORÉ. Periksa alamat/port.';
      });
    } on DioException catch (e) {
      setState(() { _ok = false; _message = 'Tidak terjangkau: ${e.message ?? e.type.name}. Pastikan HP satu jaringan Wi-Fi dengan server.'; });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final url = normalizeServerUrl(_url.text);
    if (url == null) {
      setState(() { _ok = false; _message = 'Alamat tidak valid.'; });
      return;
    }
    if (url != ref.read(serverUrlProvider)) {
      // Sesi dan katalog milik server lama tidak berlaku di server baru.
      await ref.read(tokenStorageProvider).clear();
      await CatalogCache().clear();
      await ref.read(serverUrlProvider.notifier).set(url);
      ref.invalidate(authControllerProvider);
    }
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final pending = ref.watch(pendingQueueProvider).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan Server')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text('Alamat server SAPORÉ di jaringan restoran. Tanyakan IP-nya ke admin yang memasang server.'),
          const SizedBox(height: 16),
          TextField(
            controller: _url,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: const InputDecoration(labelText: 'Alamat server', hintText: '192.168.1.10 atau http://192.168.1.10:8000'),
          ),
          const SizedBox(height: 8),
          Text('Dipakai: ${normalizeServerUrl(_url.text) ?? '-'}',
              style: const TextStyle(fontSize: 12, color: SaporeColors.textMuted)),
          if (_message != null) ...[
            const SizedBox(height: 12),
            Text(_message!, style: TextStyle(color: _ok ? SaporeColors.sage : Theme.of(context).colorScheme.error)),
          ],
          if (pending > 0) ...[
            const SizedBox(height: 12),
            Text('Ada $pending order di antrean offline. Bila alamat diganti, order itu akan dikirim ke server yang baru.',
                style: const TextStyle(fontSize: 12, color: SaporeColors.terracotta)),
          ],
          const SizedBox(height: 20),
          OutlinedButton(onPressed: _busy ? null : _test, child: const Text('Uji koneksi')),
          const SizedBox(height: 8),
          FilledButton(onPressed: _busy ? null : _save, child: const Text('Simpan')),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _busy ? null : () => setState(() => _url.text = Env.apiBaseUrl),
            child: const Text('Isi dengan alamat bawaan aplikasi'),
          ),
        ],
      ),
    );
  }
}

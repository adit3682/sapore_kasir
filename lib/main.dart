import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/config/server_url.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  final serverUrl = await loadSavedServerUrl();
  runApp(ProviderScope(
    overrides: [initialServerUrlProvider.overrideWithValue(serverUrl)],
    child: const SaporeKasirApp(),
  ));
}

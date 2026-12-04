import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:pustaka_digital/core/api_client.dart';
import 'package:pustaka_digital/core/app_theme.dart';
import 'package:pustaka_digital/core/network_service.dart';
import 'package:pustaka_digital/providers/auth_provider.dart';
import 'package:pustaka_digital/providers/buku_provider.dart';
import 'package:pustaka_digital/providers/config_provider.dart';
import 'package:pustaka_digital/providers/pengumuman_provider.dart';
import 'package:pustaka_digital/providers/pinjaman_provider.dart';
import 'package:pustaka_digital/screens/home_screen.dart';

http.Response _json(Object body) => http.Response(
  jsonEncode(body),
  200,
  headers: {'content-type': 'application/json'},
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  tearDown(() => ApiClient.testClient = null);

  testWidgets('Beranda menampilkan buku siap diambil, bukan status dipinjam, '
      'dan tetap menampilkan peringatan jatuh tempo', (tester) async {
    ApiClient.testClient = MockClient((req) async {
      final path = req.url.path;
      if (path.endsWith('/buku')) {
        return _json({
          'data': [],
          'meta': {'current_page': 1, 'last_page': 1, 'total': 0},
        });
      }
      if (path.endsWith('/kategori')) return _json({'data': []});
      if (path.endsWith('/pengumuman')) return _json({'data': []});
      if (path.endsWith('/peminjaman')) {
        return _json({
          'data': [
            {
              'id': 1,
              'trx_id': 'TRX-SIAP-1',
              'nis': '000000',
              'nama_peminjam': 'Siswa Uji',
              'buku_id': 1,
              'judul_buku': 'Buku Siap',
              'tanggal_pinjam': '2026-12-01',
              'tanggal_ambil': '2026-12-05',
              'tanggal_jatuh_tempo': '2026-12-08',
              'status': 'booking',
              'status_reservasi': 'siap_diambil',
              'siap_diambil': true,
              'is_booking': false,
              'sisa_hari': 7,
            },
            {
              'id': 2,
              'trx_id': 'TRX-AKTIF-2',
              'nis': '000000',
              'nama_peminjam': 'Siswa Uji',
              'buku_id': 2,
              'judul_buku': 'Buku Aktif',
              'tanggal_pinjam': '2026-12-01',
              'tanggal_jatuh_tempo': '2026-12-04',
              'status': 'dipinjam',
              'sisa_hari': 0,
              'sisa_jam': 3,
              'hampir_tenggat': true,
            },
          ],
        });
      }
      if (path.endsWith('/config')) {
        return _json({
          'data': {'status_layanan': 'aktif'},
        });
      }
      return _json({'data': []});
    });

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => NetworkService()),
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => BukuProvider()),
          ChangeNotifierProvider(create: (_) => PengumumanProvider()),
          ChangeNotifierProvider(create: (_) => ConfigProvider()),
          ChangeNotifierProvider(create: (_) => PinjamanProvider()),
        ],
        child: MaterialApp(theme: AppTheme.build(), home: const HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('BUKU SIAP DIAMBIL'), findsOneWidget);
    expect(find.textContaining("Buku Siap"), findsWidgets);
    expect(
      find.textContaining('Dipinjam:'),
      findsNothing,
      reason: 'buku siap diambil tidak boleh ditampilkan sebagai dipinjam',
    );
    expect(
      find.textContaining('Hampir jatuh tempo'),
      findsOneWidget,
      reason: 'peringatan jatuh tempo tetap tampil meski ada buku siap diambil',
    );
  });
}

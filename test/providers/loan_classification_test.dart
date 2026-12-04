import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:pustaka_digital/core/api_client.dart';
import 'package:pustaka_digital/providers/pinjaman_provider.dart';

http.Response _jsonResponse(Object body) => http.Response(
  jsonEncode(body),
  200,
  headers: {'content-type': 'application/json'},
);

Map<String, dynamic> _pinjaman({
  required int id,
  required String status,
  String? statusReservasi,
}) => {
  'id': id,
  'trx_id': 'TRX-$id',
  'nis': '000000',
  'nama_peminjam': 'Siswa Uji',
  'buku_id': 1,
  'judul_buku': 'Buku Uji $id',
  'tanggal_pinjam': '01 Nov 2026',
  'tanggal_ambil': '04 Nov 2026',
  'tanggal_jatuh_tempo': '08 Nov 2026',
  'status': status,
  'status_reservasi': ?statusReservasi,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  tearDown(() => ApiClient.testClient = null);

  test(
    'klasifikasi memisahkan pengajuan, siap diambil, dipinjam, dan riwayat',
    () async {
      ApiClient.testClient = MockClient(
        (_) async => _jsonResponse({
          'data': [
            _pinjaman(id: 1, status: 'booking', statusReservasi: 'booking'),
            _pinjaman(
              id: 2,
              status: 'booking',
              statusReservasi: 'siap_diambil',
            ),
            _pinjaman(id: 3, status: 'dipinjam', statusReservasi: 'dipinjam'),
            _pinjaman(id: 4, status: 'dikembalikan'),
            _pinjaman(
              id: 5,
              status: 'dibatalkan',
              statusReservasi: 'dibatalkan',
            ),
          ],
        }),
      );

      final provider = PinjamanProvider();
      await provider.fetchApiLoans();

      expect(provider.bookingLoans.map((loan) => loan.id), [1]);
      expect(provider.readyLoans.map((loan) => loan.id), [2]);
      expect(provider.activeLoans.map((loan) => loan.id), [3]);
      expect(provider.historyLoans.map((loan) => loan.id), [4, 5]);
      expect(provider.allActiveLoans, hasLength(3));
      expect(provider.currentLoan?.id, 2);
      expect(provider.hasNotifications, isTrue);

      provider.dispose();
    },
  );
}

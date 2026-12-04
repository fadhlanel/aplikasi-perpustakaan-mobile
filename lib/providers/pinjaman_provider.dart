import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import '../core/api_client.dart';
import '../core/offline_cache.dart';
import '../models/buku.dart';
import '../models/peminjaman.dart';

class PinjamanProvider extends ChangeNotifier with WidgetsBindingObserver {
  PinjamanProvider() {
    WidgetsBinding.instance.addObserver(this);
    _startPolling();
  }

  Timer? _timer;
  static const _pollInterval = Duration(seconds: 3);

  int selectedTab = 0; // 0: Sedang Dipinjam, 1: Riwayat Selesai, 2: Denda & Telat
  bool loading = false;
  String? error;

  List<Peminjaman> activeLoans = <Peminjaman>[];
  List<Peminjaman> historyLoans = <Peminjaman>[];
  List<Peminjaman> dendaLoans = <Peminjaman>[];

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      fetchApiLoans();
      _startPolling();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      _timer?.cancel();
    }
  }

  void _startPolling() {
    _timer?.cancel();
    _timer = Timer.periodic(_pollInterval, (_) => fetchApiLoans());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  void clear() {
    activeLoans = [];
    historyLoans = [];
    dendaLoans = [];
    loading = false;
    error = null;
    selectedTab = 0;
    notifyListeners();
  }

  @override
  void notifyListeners() {
    if (!hasListeners) return;
    super.notifyListeners();
  }

  /*
  void _initDefaultLoans() {
    activeLoans = [
      Peminjaman.dummyUtama(),
    ];

    historyLoans = [
      const Peminjaman(
        id: 11,
        trxId: 'TRX-2024-1080',
        namaPeminjam: 'Muhammad Irsyadul I.',
        nis: '2122.10.490',
        bukuId: 101,
        judulBuku: 'Clean Architecture in Action',
        pengarang: 'Oleh: Robert C. Martin',
        kategoriNama: 'Informatika / 005.1',
        tanggalPinjam: '01 Okt 2024',
        tanggalJatuhTempo: '08 Okt 2024',
        status: 'dikembalikan',
        sisaHari: 0,
        hariBerjalan: 7,
        durasiHariTotal: 7,
        bisaPerpanjang: false,
      ),
      const Peminjaman(
        id: 12,
        trxId: 'TRX-2024-1075',
        namaPeminjam: 'Muhammad Irsyadul I.',
        nis: '2122.10.490',
        bukuId: 102,
        judulBuku: 'Atomic Habits',
        pengarang: 'Oleh: James Clear',
        kategoriNama: 'Psikologi / 158.1',
        tanggalPinjam: '15 Sep 2024',
        tanggalJatuhTempo: '22 Sep 2024',
        status: 'dikembalikan',
        sisaHari: 0,
        hariBerjalan: 7,
        durasiHariTotal: 7,
        bisaPerpanjang: false,
      ),
      const Peminjaman(
        id: 13,
        trxId: 'TRX-2024-1060',
        namaPeminjam: 'Muhammad Irsyadul I.',
        nis: '2122.10.490',
        bukuId: 201,
        judulBuku: 'Machine Learning dengan Python',
        pengarang: 'Oleh: Dr. Indrajit & Tim',
        kategoriNama: 'Informatika / 006.3',
        tanggalPinjam: '01 Sep 2024',
        tanggalJatuhTempo: '08 Sep 2024',
        status: 'dikembalikan',
        sisaHari: 0,
        hariBerjalan: 7,
        durasiHariTotal: 7,
        bisaPerpanjang: false,
      ),
      const Peminjaman(
        id: 14,
        trxId: 'TRX-2024-1052',
        namaPeminjam: 'Muhammad Irsyadul I.',
        nis: '2122.10.490',
        bukuId: 203,
        judulBuku: 'UI/UX Design Praktis',
        pengarang: 'Oleh: Doni Prasetyo',
        kategoriNama: 'Desain / 741.6',
        tanggalPinjam: '12 Agu 2024',
        tanggalJatuhTempo: '19 Agu 2024',
        status: 'dikembalikan',
        sisaHari: 0,
        hariBerjalan: 7,
        durasiHariTotal: 7,
        bisaPerpanjang: false,
      ),
      const Peminjaman(
        id: 15,
        trxId: 'TRX-2024-1044',
        namaPeminjam: 'Muhammad Irsyadul I.',
        nis: '2122.10.490',
        bukuId: 204,
        judulBuku: 'Revolusi Digital RI',
        pengarang: 'Oleh: Hendro Wibowo',
        kategoriNama: 'Sejarah / 959.8',
        tanggalPinjam: '20 Jul 2024',
        tanggalJatuhTempo: '27 Jul 2024',
        status: 'dikembalikan',
        sisaHari: 0,
        hariBerjalan: 7,
        durasiHariTotal: 7,
        bisaPerpanjang: false,
      ),
    ];

    dendaLoans = [];
  }

  */

  void setTab(int tabIndex) {
    selectedTab = tabIndex;
    notifyListeners();
  }

  List<Peminjaman> get hampirTenggatLoans =>
      activeLoans.where((loan) => loan.isHampirTenggat).toList();

  Future<bool> pinjamBuku({
    required Buku buku,
    required String nis,
    required String nama,
    String? tanggalAmbil,
    int durasiHari = 1,
    String mode = 'booking',
  }) async {
    loading = true;
    error = null;
    notifyListeners();

    try {
      final durasi = durasiHari.clamp(1, 7);
      await ApiClient.postJson('/peminjaman', body: {
        'buku_id': buku.id,
        'nis': nis,
        'nama_peminjam': nama,
        'tanggal_ambil': tanggalAmbil,
        'durasi_hari': durasi,
        'mode': mode,
      });
    } on ApiException catch (e) {
      if (!e.isNetworkError) {
        // Error HTTP (4xx/5xx): jangan buat pinjaman lokal, tampilkan pesan.
        loading = false;
        error = e.message;
        notifyListeners();
        return false;
      }
      loading = false;
      error = 'Server tidak dapat dijangkau. Data lokal tidak digunakan.';
      notifyListeners();
      return false;
    } catch (_) {
      loading = false;
      notifyListeners();
      return false;
    }

    final now = DateTime.now();
    final jamStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final jatuhTempoDt = now.add(Duration(days: durasiHari));
    final jatuhTempoStr = '${jatuhTempoDt.day.toString().padLeft(2, '0')}/${jatuhTempoDt.month.toString().padLeft(2, '0')}/${jatuhTempoDt.year}';

    final newLoan = Peminjaman(
      id: DateTime.now().millisecondsSinceEpoch,
      trxId: 'TRX-2024-${1100 + activeLoans.length + 1}',
      namaPeminjam: nama,
      nis: nis,
      bukuId: buku.id,
      judulBuku: buku.judul,
      pengarang: 'Oleh: ${buku.namaPenulis}',
      kategoriNama: 'Informatika / ${buku.namaKategori}',
      tanggalPinjam: tanggalAmbil ?? 'Hari ini ($jamStr WIB)',
      tanggalJatuhTempo: tanggalAmbil ?? jatuhTempoStr,
      status: 'dipinjam',
      sisaHari: durasiHari,
      hariBerjalan: 0,
      durasiHariTotal: durasiHari,
      bisaPerpanjang: true,
      jamPinjam: jamStr,
      sisaJam: durasiHari * 24,
      isHampirTenggat: false,
      statusReservasi: mode == 'booking' ? 'booking' : 'dipinjam',
      isBooking: mode == 'booking',
    );

    activeLoans = [newLoan, ...activeLoans];
    loading = false;
    notifyListeners();
    return true;
  }

  /// Siswa mengembalikan buku mandiri lebih awal dengan bukti foto di perpustakaan.
  /// Foto bukti diunggah ke admin, menunggu konfirmasi sebelum status resmi berubah.
  Future<bool> kembalikanBukuMandiri({
    required int peminjamanId,
    String? fotoPath,
    String? base64Foto,
    String? catatan,
  }) async {
    loading = true;
    notifyListeners();

    try {
      await ApiClient.postJson('/peminjaman/$peminjamanId/upload-bukti', body: {
        if (base64Foto != null && base64Foto.isNotEmpty) 'foto_bukti': base64Foto,
        'catatan': catatan ?? 'Dikembalikan mandiri oleh siswa di perpustakaan',
      });
    } on ApiException catch (e) {
      loading = false;
      error = e.message;
      notifyListeners();
      return false;
    } catch (_) {
      loading = false;
      error = 'Gagal mengunggah bukti pengembalian. Coba lagi.';
      notifyListeners();
      return false;
    }

    // Upload sukses: sinkron state dari server via fetchApiLoans
    // (bukan hanya update lokal) supaya buktiPendingKonfirmasi & foto tidak hilang.
    loading = false;
    error = null;
    await fetchApiLoans();
    return true;
  }

  /// Batalkan bukti kembalikan yang diunggah siswa (bisa unggah ulang/edit).
  Future<bool> batalkanBuktiKembalikan(int peminjamanId) async {
    loading = true;
    notifyListeners();

    try {
      await ApiClient.postJson('/peminjaman/$peminjamanId/batalkan-bukti');
      await fetchApiLoans(); // fetchApiLoans sudah notifyListeners
      loading = false;
      return true;
    } catch (_) {
      loading = false;
      notifyListeners();
      return false;
    }
  }

  /// Siswa membatalkan reservasi booking yang belum diserahkan.
  Future<bool> batalkanReservasi(int peminjamanId) async {
    loading = true;
    notifyListeners();

    try {
      await ApiClient.postJson('/peminjaman/$peminjamanId/batalkan-reservasi');
      await fetchApiLoans();
      loading = false;
      return true;
    } catch (_) {
      loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> perpanjangPinjaman(int peminjamanId, {int days = 1}) async {
    if (!activeLoans.any((item) => item.id == peminjamanId)) {
      return false;
    }
    try {
      final response = await ApiClient.postJson('/peminjaman/$peminjamanId/perpanjang', body: {'durasi_hari': days});
      final data = response['data'];
      if (data is Map<String, dynamic>) {
        final updated = Peminjaman.fromJson(data);
        activeLoans = activeLoans.map((item) => item.id == peminjamanId ? updated : item).toList();
        notifyListeners();
        return true;
      }
    } on ApiException catch (e) {
      if (!e.isNetworkError) {
        // Aturan bisnis ditolak server: jangan fallback lokal, tampilkan pesan.
        error = e.message;
        notifyListeners();
        return false;
      }
      // Jaringan gagal: lanjut fallback lokal di bawah.
    } catch (_) {
      // Error lain: lanjut fallback lokal.
    }

    bool success = false;
    activeLoans = activeLoans.map((loan) {
      if (loan.id == peminjamanId && loan.bisaPerpanjang && days <= 1 && loan.durasiHariTotal < 7) {
        success = true;
        return loan.perpanjangSatuHari();
      }
      return loan;
    }).toList();

    notifyListeners();
    return success;
  }

  Future<bool> submitRating({
    required int peminjamanId,
    required int rating,
    String? komentar,
  }) async {
    try {
      final response = await ApiClient.postJson(
        '/peminjaman/$peminjamanId/rating',
        body: {'rating': rating, if (komentar != null && komentar.trim().isNotEmpty) 'komentar': komentar.trim()},
      );
      final raw = response['data'];
      if (raw is Map<String, dynamic>) {
        final updated = Peminjaman.fromJson(raw);
        historyLoans = historyLoans.map((item) => item.id == peminjamanId ? updated : item).toList();
        notifyListeners();
      }
      return true;
    } catch (e) {
      error = e is ApiException ? e.message : 'Rating gagal disimpan.';
      return false;
    }
  }

  Future<void>? _fetchingLoans;

  // Fingerprint data untuk menghindari notifyListeners() kosong saat data identik
  String _dataFingerprint() {
    final activeIds = activeLoans.map((l) => l.id).toList();
    final histIds = historyLoans.map((l) => l.id).toList();
    final dendaIds = dendaLoans.map((l) => l.id).toList();
    return '$activeIds|$histIds|$dendaIds|${error ?? ''}';
  }

  Future<void> fetchApiLoans() {
    final ongoing = _fetchingLoans;
    if (ongoing != null) return ongoing;
    final future = _fetchApiLoans();
    _fetchingLoans = future;
    future.whenComplete(() => _fetchingLoans = null);
    return future;
  }

  Future<void> _fetchApiLoans() async {
    try {
      final res = await ApiClient.getJson('/peminjaman');
      final list = res['data'];
      if (list is List) {
        await OfflineCache.saveLoans(res);
        final parsed = list
            .whereType<Map<String, dynamic>>()
            .map(Peminjaman.fromJson)
            .toList();

        final newActive = parsed
            .where((p) => !p.sudahDikembalikan && !p.isReservasiTidakAktif)
            .toList();
        final newHistory = parsed
            .where((p) => p.sudahDikembalikan || p.isReservasiTidakAktif)
            .toList();
        final newDenda = <Peminjaman>[];

        // Hanya notify jika data benar-benar berubah
        if (_dataFingerprint() != '$newActive|$newHistory|$newDenda|') {
          activeLoans = newActive;
          historyLoans = newHistory;
          dendaLoans = newDenda;
          notifyListeners();
        }
      }
    } catch (_) {
      // Data lama tetap dipakai saat refresh gagal, termasuk saat polling.
      if (activeLoans.isEmpty && historyLoans.isEmpty) {
        final cached = await OfflineCache.getLoans();
        final list = cached?['data'];
        if (list is List) {
          final parsed = list.whereType<Map<String, dynamic>>().map(Peminjaman.fromJson).toList();
          final newActive = parsed.where((p) => !p.sudahDikembalikan && !p.isReservasiTidakAktif).toList();
          final newHistory = parsed.where((p) => p.sudahDikembalikan || p.isReservasiTidakAktif).toList();
          if (_dataFingerprint() != '$newActive|$newHistory|${error ?? ''}') {
            activeLoans = newActive;
            historyLoans = newHistory;
            notifyListeners();
          }
        }
      } else if (_dataFingerprint() != _dataFingerprint()) {
        // fallback: cek apakah error/message berubah
      }
    }
  }
}

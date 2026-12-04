import 'dart:async';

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

  int selectedTab =
      0; // 0: Dalam Pengajuan, 1: Siap Diambil, 2: Sedang Dipinjam, 3: Riwayat, 4: Denda
  bool loading = false;
  String? error;

  static const int tabPengajuan = 0;
  static const int tabSiapDiambil = 1;
  static const int tabDipinjam = 2;
  static const int tabRiwayat = 3;
  static const int tabDenda = 4;

  List<Peminjaman> bookingLoans = <Peminjaman>[];
  List<Peminjaman> readyLoans = <Peminjaman>[];
  List<Peminjaman> activeLoans = <Peminjaman>[];
  List<Peminjaman> historyLoans = <Peminjaman>[];
  List<Peminjaman> dendaLoans = <Peminjaman>[];

  List<Peminjaman> get allActiveLoans => [
    ...bookingLoans,
    ...readyLoans,
    ...activeLoans,
  ];

  List<Peminjaman> get siapDiambilLoans => readyLoans;

  bool get hasNotifications =>
      readyLoans.isNotEmpty || hampirTenggatLoans.isNotEmpty;

  /// Buku yang ditampilkan pada kartu ringkas Beranda.
  Peminjaman? get currentLoan {
    if (readyLoans.isNotEmpty) return readyLoans.first;
    final nearDue = hampirTenggatLoans;
    if (nearDue.isNotEmpty) return nearDue.first;
    if (activeLoans.isNotEmpty) return activeLoans.first;
    if (bookingLoans.isNotEmpty) return bookingLoans.first;
    return null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      fetchApiLoans();
      _startPolling();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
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
    bookingLoans = [];
    readyLoans = [];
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
      await ApiClient.postJson(
        '/peminjaman',
        body: {
          'buku_id': buku.id,
          'nis': nis,
          'nama_peminjam': nama,
          'tanggal_ambil': tanggalAmbil,
          'durasi_hari': durasi,
          'mode': mode,
        },
      );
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
    final jamStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final jatuhTempoDt = now.add(Duration(days: durasiHari));
    final jatuhTempoStr =
        '${jatuhTempoDt.day.toString().padLeft(2, '0')}/${jatuhTempoDt.month.toString().padLeft(2, '0')}/${jatuhTempoDt.year}';

    final newLoan = Peminjaman(
      id: DateTime.now().millisecondsSinceEpoch,
      trxId: 'TRX-2024-${1100 + allActiveLoans.length + 1}',
      namaPeminjam: nama,
      nis: nis,
      bukuId: buku.id,
      judulBuku: buku.judul,
      pengarang: 'Oleh: ${buku.namaPenulis}',
      kategoriNama: 'Informatika / ${buku.namaKategori}',
      tanggalPinjam: tanggalAmbil ?? 'Hari ini ($jamStr WIB)',
      tanggalJatuhTempo: tanggalAmbil ?? jatuhTempoStr,
      status: mode == 'booking' ? 'booking' : 'dipinjam',
      sisaHari: durasiHari,
      hariBerjalan: 0,
      durasiHariTotal: durasiHari,
      bisaPerpanjang: mode != 'booking',
      jamPinjam: jamStr,
      sisaJam: durasiHari * 24,
      isHampirTenggat: false,
      statusReservasi: mode == 'booking' ? 'booking' : 'dipinjam',
      isBooking: mode == 'booking',
    );

    if (mode == 'booking') {
      bookingLoans = [newLoan, ...bookingLoans];
    } else {
      activeLoans = [newLoan, ...activeLoans];
    }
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
      await ApiClient.postJson(
        '/peminjaman/$peminjamanId/upload-bukti',
        body: {
          if (base64Foto != null && base64Foto.isNotEmpty)
            'foto_bukti': base64Foto,
          'catatan':
              catatan ?? 'Dikembalikan mandiri oleh siswa di perpustakaan',
        },
      );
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
      final response = await ApiClient.postJson(
        '/peminjaman/$peminjamanId/perpanjang',
        body: {'durasi_hari': days},
      );
      final data = response['data'];
      if (data is Map<String, dynamic>) {
        final updated = Peminjaman.fromJson(data);
        activeLoans = activeLoans
            .map((item) => item.id == peminjamanId ? updated : item)
            .toList();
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
      if (loan.id == peminjamanId &&
          loan.bisaPerpanjang &&
          days <= 1 &&
          loan.durasiHariTotal < 7) {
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
        body: {
          'rating': rating,
          if (komentar != null && komentar.trim().isNotEmpty)
            'komentar': komentar.trim(),
        },
      );
      final raw = response['data'];
      if (raw is Map<String, dynamic>) {
        final updated = Peminjaman.fromJson(raw);
        historyLoans = historyLoans
            .map((item) => item.id == peminjamanId ? updated : item)
            .toList();
        notifyListeners();
      }
      return true;
    } catch (e) {
      error = e is ApiException ? e.message : 'Rating gagal disimpan.';
      return false;
    }
  }

  Future<void>? _fetchingLoans;

  static String _ids(List<Peminjaman> loans) =>
      loans.map((loan) => loan.id).join(',');

  // Fingerprint data untuk menghindari notifyListeners() kosong saat data identik
  String _dataFingerprint() =>
      '${_ids(bookingLoans)}|${_ids(readyLoans)}|${_ids(activeLoans)}|'
      '${_ids(historyLoans)}|${_ids(dendaLoans)}|${error ?? ''}';

  String _fingerprintOf(_LoanBuckets buckets) =>
      '${_ids(buckets.pengajuan)}|${_ids(buckets.siapDiambil)}|'
      '${_ids(buckets.dipinjam)}|${_ids(buckets.riwayat)}||';

  _LoanBuckets _classifyLoans(List<Peminjaman> parsed) {
    final pengajuan = <Peminjaman>[];
    final siapDiambil = <Peminjaman>[];
    final dipinjam = <Peminjaman>[];
    final riwayat = <Peminjaman>[];

    for (final loan in parsed) {
      if (loan.sudahDikembalikan || loan.isReservasiTidakAktif) {
        riwayat.add(loan);
      } else if (loan.isBookingSiapDiambil) {
        siapDiambil.add(loan);
      } else if (loan.isDalamPengajuan) {
        pengajuan.add(loan);
      } else {
        dipinjam.add(loan);
      }
    }

    return _LoanBuckets(
      pengajuan: pengajuan,
      siapDiambil: siapDiambil,
      dipinjam: dipinjam,
      riwayat: riwayat,
    );
  }

  void _applyBuckets(_LoanBuckets buckets) {
    bookingLoans = buckets.pengajuan;
    readyLoans = buckets.siapDiambil;
    activeLoans = buckets.dipinjam;
    historyLoans = buckets.riwayat;
    dendaLoans = <Peminjaman>[];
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

        final buckets = _classifyLoans(parsed);
        final target = _fingerprintOf(buckets);
        final changed = _dataFingerprint() != target;
        error = null;
        if (changed) {
          _applyBuckets(buckets);
          notifyListeners();
        }
      }
    } catch (_) {
      // Data lama tetap dipakai saat refresh gagal, termasuk saat polling.
      final hasData =
          bookingLoans.isNotEmpty ||
          readyLoans.isNotEmpty ||
          activeLoans.isNotEmpty ||
          historyLoans.isNotEmpty;
      if (!hasData) {
        final cached = await OfflineCache.getLoans();
        final list = cached?['data'];
        if (list is List) {
          final parsed = list
              .whereType<Map<String, dynamic>>()
              .map(Peminjaman.fromJson)
              .toList();
          final buckets = _classifyLoans(parsed);
          if (_dataFingerprint() != _fingerprintOf(buckets)) {
            _applyBuckets(buckets);
            notifyListeners();
          }
        }
      }
    }
  }
}

class _LoanBuckets {
  const _LoanBuckets({
    required this.pengajuan,
    required this.siapDiambil,
    required this.dipinjam,
    required this.riwayat,
  });

  final List<Peminjaman> pengajuan;
  final List<Peminjaman> siapDiambil;
  final List<Peminjaman> dipinjam;
  final List<Peminjaman> riwayat;
}

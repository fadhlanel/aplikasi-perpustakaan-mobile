import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../core/offline_cache.dart';
import '../models/buku.dart';
import '../models/kategori.dart';

class BukuProvider extends ChangeNotifier {
  BukuProvider();

  List<Buku> items = <Buku>[];
  List<Kategori> kategoris = <Kategori>[];
  Map<int, List<Map<String, dynamic>>> ulasanCache = {}; // bukuId -> list of reviews

  String query = '';
  int? kategoriId;
  String selectedCategoryName = 'Semua';

  int currentPage = 1;
  int lastPage = 1;
  int total = 0;

  bool loading = false;
  bool loadingMore = false;
  String? error;

  bool get hasMore => currentPage < lastPage;

  List<int> kategoriFingerprint = <int>[];

  // Daftar buku khusus untuk Beranda (Figma)
  List<Buku> popularBooks = <Buku>[];
  List<Buku> latestBooks = <Buku>[];

  List<Buku> get filteredPopularBooks => _filterCategory(popularBooks);
  List<Buku> get filteredLatestBooks => _filterCategory(latestBooks);

  List<Buku> _filterCategory(List<Buku> books) {
    if (kategoriId == null) return books;
    return books.where((book) => (book.kategori?['id'] as num?)?.toInt() == kategoriId).toList();
  }

  /*
  void _initDefaultData() {
    // Data default presisi sesuai dengan 6 mockup Figma
    popularBooks = [
      const Buku(
        id: 101,
        judul: 'Clean Architecture',
        deskripsi:
            'A Craftsman\'s Guide to Software Structure and Design oleh Robert C. Martin (Uncle Bob). Memberikan panduan praktis membangun arsitektur perangkat lunak yang modular, teruji, dan mudah dipelihara.',
        tahunTerbit: 2018,
        stok: 5,
        stokTersedia: 3,
        rating: 4.9,
        ulasanCount: 94,
        penulis: {'nama': 'Robert C. Martin'},
        kategori: {'nama': 'RPL & IT'},
      ),
      const Buku(
        id: 102,
        judul: 'Atomic Habits',
        deskripsi:
            'Perubahan Kecil yang Memberikan Hasil Luar Biasa. Panduan mudah dan terbukti untuk membentuk kebiasaan baik dan menghentikan kebiasaan buruk oleh James Clear.',
        tahunTerbit: 2019,
        stok: 4,
        stokTersedia: 0,
        rating: 4.8,
        ulasanCount: 210,
        penulis: {'nama': 'James Clear'},
        kategori: {'nama': 'Pengembangan Diri'},
      ),
      const Buku(
        id: 103,
        judul: 'Clean Code in Dart & Flutter',
        deskripsi: 'Prinsip penulisan kode bersih pada framework Flutter.',
        tahunTerbit: 2023,
        stok: 6,
        stokTersedia: 4,
        rating: 4.9,
        ulasanCount: 68,
        penulis: {'nama': 'Robert C. Martin'},
        kategori: {'nama': 'RPL & IT'},
      ),
    ];

    latestBooks = [
      const Buku(
        id: 201,
        judul: 'Machine Learning dengan Python',
        deskripsi:
            'Dasar-dasar machine learning praktis menggunakan pustaka Scikit-Learn, Pandas, dan TensorFlow.',
        tahunTerbit: 2023,
        stok: 8,
        stokTersedia: 6,
        rating: 4.7,
        ulasanCount: 45,
        penulis: {'nama': 'Dr. Indrajit & Tim'},
        kategori: {'nama': 'RPL & IT'},
      ),
      const Buku(
        id: 202,
        judul: 'Fisika Kuantum Populer',
        deskripsi:
            'Memahami dasar-dasar alam semesta dan mekanika kuantum dalam perspektif fisika modern untuk siswa SMA/SMK.',
        tahunTerbit: 2022,
        stok: 7,
        stokTersedia: 5,
        rating: 4.8,
        ulasanCount: 38,
        penulis: {'nama': 'Prof. Yohanes S.'},
        kategori: {'nama': 'Sains & Fisika'},
      ),
      const Buku(
        id: 203,
        judul: 'UI/UX Design Praktis',
        deskripsi:
            'Panduan langkah demi langkah mendesain antarmuka pengguna & pengalaman pengguna yang efektif menggunakan Figma.',
        tahunTerbit: 2023,
        stok: 10,
        stokTersedia: 8,
        rating: 4.9,
        ulasanCount: 82,
        penulis: {'nama': 'Doni Prasetyo'},
        kategori: {'nama': 'RPL & IT'},
      ),
      const Buku(
        id: 204,
        judul: 'Revolusi Digital RI',
        deskripsi:
            'Menelusuri jejak teknologi dan sejarah transformasi digital dari masa ke masa di Indonesia.',
        tahunTerbit: 2024,
        stok: 5,
        stokTersedia: 4,
        rating: 4.6,
        ulasanCount: 29,
        penulis: {'nama': 'Hendro Wibowo'},
        kategori: {'nama': 'Sejarah & Sosial'},
      ),
    ];

    items = [
      getHeroBook(),
      ...popularBooks,
      ...latestBooks,
    ];
    total = items.length;
  }

  */

  Buku getHeroBook() {
    return const Buku(
      id: 1,
      judul: 'Pemrograman Web & Mobile dengan Flutter',
      deskripsi:
          'Buku komprehensif ini menyajikan fondasi arsitektur pengembangan antarmuka modern multi-platform menggunakan Dart dan Flutter framework. Mulai dari pemahaman State Management (BLoC & Provider), integrasi REST API, caching offline SQLite, hingga pipeline deployment ke Google Playstore dan App Store.\n\nDilengkapi dengan studi kasus aplikasi nyata sistem reservasi akademik terintegrasi yang relevan untuk skripsi dan tugas akhir vokasi informatika.',
      tahunTerbit: 2023,
      isbn: '978-602-05-2345-6',
      stok: 10,
      stokTersedia: 8,
      rating: 4.8,
      ulasanCount: 128,
      penulis: {'nama': 'Dr. Irfan Mahendra, M.Kom.'},
      kategori: {'nama': 'RPL / Software'},
      penerbit: {'nama': 'Informatika Bandung'},
    );
  }

  void selectCategory(Kategori? kategori) {
    kategoriId = kategori?.id;
    selectedCategoryName = kategori?.nama ?? 'Semua';
    notifyListeners();
  }

  void setQuery(String q) {
    query = q;
    currentPage = 1;
    notifyListeners();
    loadFirst();
  }

  void pilihKategori(int? id) {
    kategoriId = id;
    final selected = id == null
        ? null
        : kategoris.where((item) => item.id == id).firstOrNull;
    selectedCategoryName = selected?.nama ?? 'Semua';
    currentPage = 1;
    notifyListeners();
    loadFirst();
  }

  void reset() {
    query = '';
    kategoriId = null;
    selectedCategoryName = 'Semua';
    currentPage = 1;
    notifyListeners();
    loadFirst();
  }

  void decrementStock(int bukuId) {
    Buku update(Buku buku) => buku.id == bukuId && buku.stokTersedia > 0
        ? buku.copyWith(stokTersedia: buku.stokTersedia - 1)
        : buku;

    items = items.map(update).toList();
    popularBooks = popularBooks.map(update).toList();
    latestBooks = latestBooks.map(update).toList();
    notifyListeners();
  }

  void incrementStock(int bukuId) {
    Buku update(Buku buku) => buku.id == bukuId
        ? buku.copyWith(stokTersedia: buku.stokTersedia + 1)
        : buku;

    items = items.map(update).toList();
    popularBooks = popularBooks.map(update).toList();
    latestBooks = latestBooks.map(update).toList();
    notifyListeners();
  }

  String? _currentUserNis;

  Future<void> setCurrentUserNis(String nis) async {
    if (_currentUserNis != nis) {
      _currentUserNis = nis;
      await _loadFavoritesForCurrent();
    }
  }

  Future<void> _loadFavoritesForCurrent() async {
    final nis = _currentUserNis;
    if (nis == null || nis.isEmpty || nis == '-') return;
    
    // Pastikan data buku sudah dimuat agar bookmark bisa diterapkan
    if (items.isEmpty) await _loadFirst(); 

    final favIds = await OfflineCache.getFavorites(nis);
    if (favIds.isEmpty) return;

    Buku apply(Buku buku) => favIds.contains(buku.id) ? buku.copyWith(isBookmarked: true) : buku;

    items = items.map(apply).toList();
    popularBooks = popularBooks.map(apply).toList();
    latestBooks = latestBooks.map(apply).toList();
    notifyListeners();
  }

  Future<void> _persistFavorites() async {
    final nis = _currentUserNis;
    if (nis == null || nis.isEmpty || nis == '-') return;
    
    final favoritedIds = <int>{};
    for (final b in items) {
      if (b.isBookmarked) favoritedIds.add(b.id);
    }
    for (final b in popularBooks) {
      if (b.isBookmarked) favoritedIds.add(b.id);
    }
    for (final b in latestBooks) {
      if (b.isBookmarked) favoritedIds.add(b.id);
    }
    await OfflineCache.saveFavorites(nis, favoritedIds.toList());
  }

  void toggleBookmark(int bukuId) {
    items = items.map((buku) {
      if (buku.id == bukuId) {
        return buku.copyWith(isBookmarked: !buku.isBookmarked);
      }
      return buku;
    }).toList();

    popularBooks = popularBooks.map((buku) {
      if (buku.id == bukuId) {
        return buku.copyWith(isBookmarked: !buku.isBookmarked);
      }
      return buku;
    }).toList();

    latestBooks = latestBooks.map((buku) {
      if (buku.id == bukuId) {
        return buku.copyWith(isBookmarked: !buku.isBookmarked);
      }
      return buku;
    }).toList();

    notifyListeners();
    _persistFavorites();
  }

  Future<void>? _loadingFirst;

  Future<void> loadFirst() {
    final ongoing = _loadingFirst;
    if (ongoing != null) return ongoing;
    final future = _loadFirst();
    _loadingFirst = future;
    future.whenComplete(() => _loadingFirst = null);
    return future;
  }

  Future<void> _loadFirst() async {
    // Refresh silents: data lama tetap tampil sampai respons baru tiba.
    final initialLoad = items.isEmpty;
    final before = _dataFingerprint();
    if (initialLoad) {
      _setLoading(true, error: null);
      notifyListeners();
    }

    try {
      final res = await ApiClient.getJson('/buku', query: {
        'per_page': '20',
        if (query.trim().isNotEmpty) 'search': query.trim(),
        if (kategoriId != null) 'kategori_id': '$kategoriId',
      });
      final apiItems = _parseBukuList(res);
      // Respons API sukses tetap menjadi sumber kebenaran, termasuk saat kosong.
      items = apiItems;
      popularBooks = apiItems.take(3).toList(growable: false);
      latestBooks = apiItems.reversed.take(4).toList(growable: false);
      await _loadFavoritesForCurrent();
      if (apiItems.isNotEmpty) {
        final meta = res['meta'] as Map<String, dynamic>? ?? const {};
        currentPage = (meta['current_page'] as num?)?.toInt() ?? 1;
        lastPage = (meta['last_page'] as num?)?.toInt() ?? 1;
        total = (meta['total'] as num?)?.toInt() ?? items.length;
        // API adalah satu-satunya sumber data production.
      }
      _setLoading(false, error: null);
      // initialLoad harus notify walau data kosong agar spinner hilang.
      if (initialLoad || _dataFingerprint() != before) notifyListeners();
    } catch (e) {
      // HTTP error (4xx/5xx) bukan masalah jaringan: tampilkan pesan,
      // jangan sembunyikan di balik data cache.
      if (e is ApiException && !e.isNetworkError) {
        _setLoading(false, error: e.message);
        notifyListeners();
      } else if (items.isEmpty) {
        final cached = await OfflineCache.getBooks();
        final cachedItems = cached == null ? const <Buku>[] : _parseBukuList(cached);
        items = cachedItems;
        popularBooks = cachedItems.take(3).toList(growable: false);
        latestBooks = cachedItems.reversed.take(4).toList(growable: false);
        total = cachedItems.length;
        _setLoading(false, error: cachedItems.isEmpty ? 'Data buku tidak dapat dimuat dari server.' : 'Menampilkan data terakhir yang tersimpan.');
        if (initialLoad || _dataFingerprint() != before) notifyListeners();
      } else {
        // Gagal refresh: jangan ganti data yang sedang tampil dengan cache.
        _setLoading(false, error: null);
      }
    }
  }

  Future<void> loadMore() async {
    if (!hasMore || loadingMore || loading) return;
    loadingMore = true;
    notifyListeners();

    try {
      final res = await ApiClient.getJson('/buku', query: {
        'per_page': '20',
        'page': '${currentPage + 1}',
        if (query.trim().isNotEmpty) 'search': query.trim(),
        if (kategoriId != null) 'kategori_id': '$kategoriId',
      });
      final tambahan = _parseBukuList(res);
      final idLama = items.map((e) => e.id).toSet();
      items = [
        ...items,
        ...tambahan.where((e) => !idLama.contains(e.id)),
      ];
      final meta = res['meta'] as Map<String, dynamic>? ?? const {};
      currentPage = (meta['current_page'] as num?)?.toInt() ?? currentPage;
      lastPage = (meta['last_page'] as num?)?.toInt() ?? lastPage;
      total = (meta['total'] as num?)?.toInt() ?? total;
    } catch (_) {
      // error loading more; keep data
    } finally {
      loadingMore = false;
    }
  }

  Future<void> loadKategoris() async {
    try {
      final res = await ApiClient.getJson('/kategori', query: {'per_page': '50', 'page': '1'});
      final data = res['data'];
      if (data is List) {
        final newKategoris = data
            .whereType<Map<String, dynamic>>()
            .map(Kategori.fromJson)
            .toList(growable: false);
        final before = kategoriFingerprint.toString();
        kategoriFingerprint = newKategoris.map((k) => k.id).toList();
        if (before != kategoriFingerprint.toString()) {
          kategoris = newKategoris;
          notifyListeners();
        }
      }
    } catch (_) {
      // gagal: pertahankan kategori lama, jangan notify
    }
  }

  Future<Buku> fetchDetail(int id) async {
    try {
      final res = await ApiClient.getJson('/buku/$id');
      final data = res['data'];
      if (data is Map<String, dynamic>) {
        return Buku.fromJson(data);
      }
    } catch (_) {
      // Fallback lokal jika backend tidak aktif
    }

    // Jangan kembalikan mock untuk aksi online; ID mock menyebabkan 404 saat reservasi.
    return Buku.kosong();
  }

  Future<void> enrichBukuWithRatings(Buku buku) async {
    try {
      final res = await ApiClient.getJson('/buku/${buku.id}/rating-stats');
      final data = res['data'];
      if (data is Map<String, dynamic>) {
        final idx = items.indexWhere((b) => b.id == buku.id);
        if (idx >= 0) {
          items[idx] = Buku.fromJson({
            ...items[idx].toJson(),
            'rating_rata_rata': data['rating_rata_rata'],
            'total_rating': data['total_rating'],
          });
          notifyListeners();
        }
      }
    } catch (_) {
      // Fallback: gunakan rating yang sudah ada
    }
  }

  Future<List<Map<String, dynamic>>> fetchUlasan(int bukuId) async {
    // Return cached if available
    if (ulasanCache.containsKey(bukuId)) {
      return ulasanCache[bukuId] ?? [];
    }

    try {
      final res = await ApiClient.getJson('/buku/$bukuId/ulasan');
      final data = res['data'];
      if (data is List) {
        final reviews = data.whereType<Map<String, dynamic>>().toList();
        ulasanCache[bukuId] = reviews;
        
        // Update ulasanCount in items
        final idx = items.indexWhere((b) => b.id == bukuId);
        if (idx >= 0) {
          items[idx] = items[idx].copyWith(ulasanCount: reviews.length);
          notifyListeners();
        }
        
        return reviews;
      }
    } catch (_) {
      // Return empty list on error
    }
    return [];
  }

  // Fingerprint data untuk menghindari notifyListeners() kosong saat data identik
  String _dataFingerprint() {
    final dataIds = items.map((e) => e.id).toList();
    final popularIds = popularBooks.map((e) => e.id).toList();
    final latestIds = latestBooks.map((e) => e.id).toList();
    final kategoriIds = kategoriId != null ? [kategoriId!] : [];
    final queryHash = query.hashCode;
    return '$dataIds|$popularIds|$latestIds|$kategoriIds|$queryHash|$loading|$error';
  }

  void _setLoading(bool value, {String? error}) {
    loading = value;
    this.error = error;
  }

  List<Buku> _parseBukuList(Map<String, dynamic> res) {
    final list = res['data'];
    if (list is! List) return const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(Buku.fromJson)
        .toList(growable: false);
  }
}

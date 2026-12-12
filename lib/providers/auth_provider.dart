import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api_client.dart';
import '../core/app_constants.dart';
import '../core/offline_cache.dart';
import '../models/user_profile.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider() {
    initSession();
  }

  static const String _keyIsLoggedIn = 'is_logged_in';
  static const String _keyNis = 'student_nis';
  static const String _keyName = 'student_name';
  static const String _keyKelas = 'student_kelas';
  static const String _keySekolah = 'student_sekolah';
  static const String _keyToken = 'auth_token';

  bool _isLoggedIn = false;
  bool _isLoading = true;
  String? _errorMessage;
  UserProfile _profile = const UserProfile(
    nama: 'Tamu Perpustakaan',
    nis: '-',
    kelas: '-',
    sekolah: AppConstants.schoolName,
    isVerified: false,
    badge: 'Anggota Baru',
    bukuDibacaCount: 0,
    bukuAktifCount: 0,
    dendaCount: 0,
  );

  bool get isLoggedIn => _isLoggedIn;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  UserProfile get profile => _profile;
  bool get isPendingApproval => _profile.status == 'pending_approval';

  Future<void> initSession() async {
    _isLoading = true;
    notifyListeners();
    ApiClient.onUnauthorized = _onUnauthorized;
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(_keyToken);
      final nis = prefs.getString(_keyNis);
      final name = prefs.getString(_keyName);
      final kelas = prefs.getString(_keyKelas);
      _isLoggedIn =
          prefs.getBool(_keyIsLoggedIn) == true &&
          token != null &&
          token.isNotEmpty &&
          nis != null &&
          nis.isNotEmpty &&
          name != null &&
          name.isNotEmpty;
      if (!_isLoggedIn) {
        // Sesi tanpa token berasal dari login lama yang tidak lolos backend;
        // paksa login ulang agar data siswa selalu sinkron dengan database.
        for (final key in [
          _keyIsLoggedIn,
          _keyNis,
          _keyName,
          _keyKelas,
          _keySekolah,
        ]) {
          await prefs.remove(key);
        }
      } else {
        ApiClient.authToken = token;
        _profile = UserProfile(
          nis: nis!,
          nama: name!,
          kelas: kelas ?? '-',
          sekolah: prefs.getString(_keySekolah) ?? AppConstants.schoolName,
        );
        await _refreshProfile();
      }
    } catch (_) {
      _isLoggedIn = false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Validasi sesi tersimpan ke backend: data terbaru dipakai, token mati
  /// (401) menghapus sesi, dan kegagalan jaringan membiarkan sesi offline.
  Future<void> _refreshProfile() async {
    try {
      final response = await ApiClient.getJson('/profile');
      final raw = response['data'] is Map ? response['data'] : response;
      final member = raw['siswa'] is Map ? raw['siswa'] : raw;
      _profile = UserProfile(
        nis: _text(member['nis'], fallback: _profile.nis),
        nama: _text(member['nama'], fallback: _profile.nama),
        kelas: _text(member['kelas'], fallback: '-'),
        sekolah: _text(member['sekolah'], fallback: AppConstants.schoolName),
        email: _nullableText(member['email']),
        telepon: _nullableText(member['telepon']),
        isVerified: member['email_verified_at'] != null,
        status: _text(member['status'], fallback: _profile.status),
        bukuDibacaCount: _number(
          member['buku_dibaca'] ?? member['bukuDibacaCount'],
        ),
        bukuAktifCount: _number(
          member['buku_aktif'] ?? member['bukuAktifCount'],
        ),
        dendaCount: _number(member['denda'] ?? member['dendaCount']),
      );
      await _saveSession();
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        _onUnauthorized();
      }
    }
  }

  Future<bool> login({
    required String nis,
    required String password,
    bool rememberMe = true,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final response = await ApiClient.postJson(
        '/login',
        body: {'nis': nis.trim(), 'password': password.trim()},
      );
      final raw = response['data'] is Map ? response['data'] : response;
      final token = _text(raw['token']);
      final member = raw['siswa'] is Map
          ? raw['siswa']
          : raw['anggota'] is Map
          ? raw['anggota']
          : raw['user'] is Map
          ? raw['user']
          : raw;
      if (token.isEmpty) {
        throw ApiException('Respons login siswa tidak valid.');
      }
      if (member is! Map ||
          _text(member['nis']).isEmpty ||
          _text(member['nama']).isEmpty) {
        throw ApiException('Respons login siswa tidak valid.');
      }
      _profile = UserProfile(
        nis: _text(member['nis']),
        nama: _text(member['nama']),
        kelas: _text(member['kelas'], fallback: '-'),
        sekolah: _text(member['sekolah'], fallback: AppConstants.schoolName),
        email: _nullableText(member['email']),
        isVerified: member['email_verified_at'] != null,
        status: _text(member['status'], fallback: 'active'),
        bukuDibacaCount: _number(
          member['buku_dibaca'] ?? member['bukuDibacaCount'],
        ),
        bukuAktifCount: _number(
          member['buku_aktif'] ?? member['bukuAktifCount'],
        ),
        dendaCount: _number(member['denda'] ?? member['dendaCount']),
      );
      _isLoggedIn = true;
      ApiClient.authToken = token;
      if (rememberMe) {
        await _saveSession();
      } else {
        final prefs = await SharedPreferences.getInstance();
        for (final key in [
          _keyIsLoggedIn,
          _keyNis,
          _keyName,
          _keyKelas,
          _keySekolah,
        ]) {
          await prefs.remove(key);
        }
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _isLoggedIn = false;
      _errorMessage = e.isNetworkError
          ? 'Tidak dapat terhubung ke server. Periksa koneksi internet.'
          : e.message;
    } catch (_) {
      _isLoggedIn = false;
      _errorMessage = 'Login gagal. Coba lagi.';
    }
    _isLoading = false;
    notifyListeners();
    return false;
  }

  String? _registrationToken;

  String get registrationToken => _registrationToken ?? '';

  Future<Map<String, dynamic>?> checkNis(String nis) async {
    final response = await ApiClient.getJson('/register/check-nis', query: {'nis': nis});
    final data = response['data'];
    return data is Map<String, dynamic> ? data : null;
  }

  Future<bool> registerStart({
    required String nama,
    required String nis,
    required String email,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final response = await ApiClient.postJson(
        '/register',
        body: {
          'nama': nama.trim(),
          'nis': nis.trim(),
          'email': email.trim(),
        },
      );
      final raw = response['data'];
      _registrationToken = raw is Map ? _text(raw['registration_token']) : null;
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Registrasi gagal. Coba lagi.';
    }
    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<bool> verifyOtp({
    required String email,
    required String otp,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await ApiClient.postJson(
        '/register/verify-staged',
        body: {'email': email.trim(), 'otp': otp.trim()},
      );
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Verifikasi OTP gagal. Coba lagi.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    return false;
  }

  Future<bool> completeRegistration({
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final response = await ApiClient.postJson(
        '/register/complete',
        body: {
          'email': email.trim(),
          'password': password,
          'password_confirmation': passwordConfirmation,
        },
      );
      final raw = response['data'] is Map ? response['data'] : response;
      final token = _text(raw['token']);
      final member = raw['siswa'];
      if (token.isEmpty || member is! Map) {
        throw ApiException('Pendaftaran akun gagal.');
      }
      _profile = UserProfile(
        nis: _text(member['nis']),
        nama: _text(member['nama']),
        kelas: _text(member['kelas'], fallback: '-'),
        sekolah: _text(member['sekolah'], fallback: AppConstants.schoolName),
        email: _nullableText(member['email']),
        isVerified: true,
        status: _text(member['status'], fallback: 'pending_approval'),
      );
      _isLoggedIn = true;
      ApiClient.authToken = token;
      await _saveSession();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Pendaftaran akun gagal. Coba lagi.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    return false;
  }

  Future<bool> resendOtp(String email) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      if (_registrationToken != null) {
        await ApiClient.postJson(
          '/register/resend',
          body: {'registration_token': _registrationToken!},
        );
      } else {
        await ApiClient.postJson(
          '/register/resend',
          body: {'email': email.trim()},
        );
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Gagal mengirim ulang OTP.';
    }
    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<void> _saveSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsLoggedIn, true);
    await prefs.setString(_keyNis, _profile.nis);
    await prefs.setString(_keyName, _profile.nama);
    await prefs.setString(_keyKelas, _profile.kelas);
    await prefs.setString(_keySekolah, _profile.sekolah);
    final token = ApiClient.authToken;
    if (token != null) {
      await prefs.setString(_keyToken, token);
    }
  }

  Future<void> refreshProfile() => _refreshProfile();

  Future<bool> updateProfile({
    String? nama,
    String? nis,
    String? kelas,
    String? email,
    String? telepon,
  }) async {
    try {
      final body = <String, dynamic>{
        if (nama != null) 'nama': nama.trim(),
        if (nis != null) 'nis': nis.trim(),
        if (kelas != null) 'kelas': kelas.trim(),
        if (email != null) 'email': email.trim(),
        if (telepon != null) 'telepon': telepon.trim(),
      };
      final res = await ApiClient.putJson('/profile', body: body);
      final raw = res['data'] is Map ? res['data'] : res;
      final member = raw['siswa'] is Map ? raw['siswa'] : raw;
      if (member is Map) {
        _profile = UserProfile(
          nis: _text(member['nis'], fallback: _profile.nis),
          nama: _text(member['nama'], fallback: _profile.nama),
          kelas: _text(member['kelas'], fallback: _profile.kelas),
          sekolah: _profile.sekolah,
          isVerified: _profile.isVerified,
          bukuDibacaCount: _profile.bukuDibacaCount,
          bukuAktifCount: _profile.bukuAktifCount,
          dendaCount: _profile.dendaCount,
        );
        await _saveSession();
        notifyListeners();
        return true;
      }
    } catch (_) {}
    return false;
  }

  Future<bool> forgotPassword(String nis) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await ApiClient.postJson(
        '/forgot-password',
        body: {'nis': nis.trim()},
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Gagal mengirim reset password.';
    }
    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<bool> resetPassword({
    required String token,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await ApiClient.postJson(
        '/reset-password',
        body: {'token': token, 'email': email, 'password': password.trim(), 'password_confirmation': passwordConfirmation.trim()},
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Gagal mereset password.';
    }
    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<bool> changePassword(String oldPassword, String newPassword) async {
    try {
      await ApiClient.putJson(
        '/profile/password',
        body: {'old_password': oldPassword, 'password': newPassword},
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> logout() async {
    _isLoggedIn = false;
    _registrationToken = null;
    ApiClient.authToken = null;
    _profile = const UserProfile(
      nama: 'Tamu Perpustakaan',
      nis: '-',
      kelas: '-',
      sekolah: AppConstants.schoolName,
      isVerified: false,
      badge: 'Anggota Baru',
      bukuDibacaCount: 0,
      bukuAktifCount: 0,
      dendaCount: 0,
    );
    final prefs = await SharedPreferences.getInstance();
    for (final key in [
      _keyIsLoggedIn,
      _keyNis,
      _keyName,
      _keyKelas,
      _keySekolah,
      _keyToken,
    ]) {
      await prefs.remove(key);
    }
    await OfflineCache.clearCache();
    notifyListeners();
  }

  void _onUnauthorized() {
    _isLoggedIn = false;
    _registrationToken = null;
    ApiClient.authToken = null;
    _profile = const UserProfile(
      nama: 'Tamu Perpustakaan',
      nis: '-',
      kelas: '-',
      sekolah: AppConstants.schoolName,
      isVerified: false,
      badge: 'Anggota Baru',
      bukuDibacaCount: 0,
      bukuAktifCount: 0,
      dendaCount: 0,
    );
    _clearSession();
    notifyListeners();
  }

  Future<void> _clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in [
      _keyIsLoggedIn,
      _keyNis,
      _keyName,
      _keyKelas,
      _keySekolah,
      _keyToken,
    ]) {
      await prefs.remove(key);
    }
  }

  static String _text(dynamic value, {String fallback = ''}) =>
      value?.toString().trim().isNotEmpty == true
      ? value.toString().trim()
      : fallback;
  static String? _nullableText(dynamic value) =>
      value?.toString().trim().isNotEmpty == true
      ? value.toString().trim()
      : null;
  static int _number(dynamic value) =>
      value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? 0;
}

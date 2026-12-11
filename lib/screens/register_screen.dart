import 'package:flutter/material.dart';
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../providers/auth_provider.dart';
import 'otp_verification_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _nisController = TextEditingController();
  Timer? _nisDebounce;
  bool _nisChecking = false;
  bool _nisAvailable = false;
  String? _nisError;
  bool _autoFilledNama = false;
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordConfirmationController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscurePasswordConfirmation = true;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _namaController.dispose();
    _nisController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _passwordConfirmationController.dispose();
    _nisDebounce?.cancel();
    super.dispose();
  }

  Future<void> _checkNis(String nis) async {
    if (nis.isEmpty || !RegExp(r'^[0-9]+$').hasMatch(nis)) {
      setState(() {
        _nisAvailable = false;
        _nisError = 'NIS berisi angka saja';
        _nisChecking = false;
      });
      return;
    }
    setState(() => _nisChecking = true);
    try {
      final auth = context.read<AuthProvider>();
      final result = await auth.checkNis(nis);
      if (!mounted) return;
      setState(() {
        _nisChecking = false;
        _nisError = result == null ? 'Gagal memeriksa NIS.' : null;
        _nisAvailable = result != null;
        if (result != null && _nisAvailable) {
          _namaController.text = _stringValue(result['nama']);
          _autoFilledNama = true;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _nisChecking = false;
        _nisAvailable = false;
        _nisError = 'NIS belum terdaftar.';
      });
    }
  }

  String _stringValue(dynamic value) => value?.toString() ?? '';

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;
    if (_nisController.text.isNotEmpty && !_nisAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Periksa dan verifikasi NIS terlebih dahulu.'), backgroundColor: AppTheme.dangerRed),
      );
      return;
    }
    setState(() => _isSubmitting = true);
    final auth = context.read<AuthProvider>();
    final ok = await auth.register(
      nama: _namaController.text.trim(),
      nis: _nisController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
      passwordConfirmation: _passwordConfirmationController.text,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (ok) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OtpVerificationScreen(email: _emailController.text.trim()),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.errorMessage ?? 'Registrasi gagal.'),
          backgroundColor: AppTheme.dangerRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: AppTheme.primaryNavy,
        title: const Text('Daftar Akun', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Buat akun perpustakaan',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.primaryNavy),
              ),
              const SizedBox(height: 6),
              const Text(
                'Gunakan NIS terdaftar. Jika NIS baru, akun akan ditinjau admin setelah verifikasi email.',
                style: TextStyle(fontSize: 13, color: AppTheme.textMuted, height: 1.4),
              ),
              const SizedBox(height: 24),
              const Text('Nama Lengkap', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textDark)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _namaController,
                decoration: const InputDecoration(
                  hintText: 'Nama sesuai data sekolah',
                  prefixIcon: Icon(Icons.person_outline_rounded, color: AppTheme.textMuted),
                  fillColor: Color(0xFFF8FAFC),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
              ),
              const SizedBox(height: 16),
              const Text('NIS', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textDark)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nisController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
                onChanged: (value) {
                  if (_nisDebounce?.isActive ?? false) _nisDebounce!.cancel();
                  if (value.trim().isEmpty || !RegExp(r'^[0-9]{4,}$').hasMatch(value.trim())) {
                    setState(() {
                      _nisAvailable = false;
                      _nisError = null;
                      _autoFilledNama = false;
                    });
                    return;
                  }
                  _nisDebounce = Timer(const Duration(milliseconds: 500), () => _checkNis(value.trim()));
                },
                decoration: InputDecoration(
                  hintText: 'Contoh: 212210490',
                  prefixIcon: const Icon(Icons.badge_outlined, color: AppTheme.textMuted),
                  suffixIcon: _nisChecking
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : _nisAvailable
                          ? const Icon(Icons.check_circle, color: Color(0xFF047857))
                          : (_nisError != null
                              ? const Icon(Icons.error, color: AppTheme.dangerRed)
                              : const SizedBox(width: 24, height: 24)),
                  fillColor: const Color(0xFFF8FAFC),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'NIS wajib diisi';
                  if (!RegExp(r'^[0-9]{4,}$').hasMatch(v.trim())) return 'NIS berisi angka saja';
                  if (_nisAvailable == false) return 'NIS belum terdaftar';
                  return null;
                },
              ),
              if (_nisError != null || _nisAvailable)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    _nisAvailable ? 'NIS terverifikasi ✓' : _nisError!,
                    style: TextStyle(
                      fontSize: 11,
                      color: _nisAvailable ? const Color(0xFF047857) : AppTheme.dangerRed,
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              const Text('Email', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textDark)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  hintText: 'nama@gmail.com',
                  prefixIcon: Icon(Icons.email_outlined, color: AppTheme.textMuted),
                  fillColor: Color(0xFFF8FAFC),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Email wajib diisi';
                  if (!v.contains('@')) return 'Format email tidak valid';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              const Text('Password', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textDark)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  hintText: 'Minimal 8 karakter',
                  prefixIcon: const Icon(Icons.lock_outline_rounded, color: AppTheme.textMuted),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      color: AppTheme.textMuted,
                    ),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                  fillColor: const Color(0xFFF8FAFC),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Password wajib diisi';
                  if (v.length < 8) return 'Password minimal 8 karakter';
                  if (v.length > 25) return 'Password maksimal 25 karakter';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              const Text('Konfirmasi Password', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textDark)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _passwordConfirmationController,
                obscureText: _obscurePasswordConfirmation,
                decoration: InputDecoration(
                  hintText: 'Ulangi password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded, color: AppTheme.textMuted),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePasswordConfirmation ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      color: AppTheme.textMuted,
                    ),
                    onPressed: () => setState(() => _obscurePasswordConfirmation = !_obscurePasswordConfirmation),
                  ),
                  fillColor: const Color(0xFFF8FAFC),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Konfirmasi password wajib diisi';
                  if (v != _passwordController.text) return 'Konfirmasi password tidak cocok';
                  return null;
                },
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _handleRegister,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryNavy,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                      : const Text('Daftar & Kirim OTP', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

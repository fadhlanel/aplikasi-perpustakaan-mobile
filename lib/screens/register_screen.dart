import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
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
  final _emailController = TextEditingController();
  final _emailFocusNode = FocusNode();
  Timer? _nisDebounce;
  bool _nisChecking = false;
  bool _nisFound = false;
  int _nisRequestId = 0;
  int _step = 1;

  @override
  void dispose() {
    _namaController.dispose();
    _nisController.dispose();
    _emailController.dispose();
    _emailFocusNode.dispose();
    _nisDebounce?.cancel();
    super.dispose();
  }

  Future<void> _checkNis(String nis) async {
    if (!RegExp(r'^\d{4,}$').hasMatch(nis)) {
      return;
    }
    final requestId = ++_nisRequestId;
    setState(() => _nisChecking = true);
    try {
      final result = await context.read<AuthProvider>().checkNis(nis);
      if (!mounted || requestId != _nisRequestId) return;
      setState(() {
        _nisFound = result != null;
        if (result != null) _namaController.text = '${result['nama'] ?? ''}';
      });
      if (result == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('NIS tidak terdaftar. Periksa kembali NIS Anda.'),
          backgroundColor: AppTheme.dangerRed,
        ));
      }
    } on ApiException catch (error) {
      if (!mounted || requestId != _nisRequestId) return;
      setState(() => _nisFound = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(error.statusCode == 404
            ? 'NIS tidak terdaftar. Periksa kembali NIS Anda.'
            : error.message),
        backgroundColor: AppTheme.dangerRed,
      ));
    } catch (_) {
      if (mounted && requestId == _nisRequestId) setState(() => _nisFound = false);
    } finally {
      if (mounted && requestId == _nisRequestId) {
        setState(() => _nisChecking = false);
      }
    }
  }

  Future<void> _next() async {
    if (!_formKey.currentState!.validate()) return;
    if (_step == 1) {
      FocusScope.of(context).unfocus();
      setState(() => _step = 2);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _emailFocusNode.requestFocus();
      });
      return;
    }
    final auth = context.read<AuthProvider>();
    final ok = await auth.registerStart(
      nama: _namaController.text.trim(),
      nis: _nisController.text.trim(),
      email: _emailController.text.trim(),
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => OtpVerificationScreen(email: _emailController.text.trim()),
      ));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(auth.errorMessage ?? 'Registrasi gagal.'),
      backgroundColor: AppTheme.dangerRed,
    ));
  }

  InputDecoration _decoration(String hint, IconData icon) => InputDecoration(
    hintText: hint,
    prefixIcon: Icon(icon, color: AppTheme.textMuted),
    fillColor: AppTheme.surfaceWhite,
  );

  @override
  Widget build(BuildContext context) {
    final identityStep = _step == 1;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.primaryNavy,
        elevation: 0,
        title: _step == 1
            ? const Text('Data Siswa', style: TextStyle(fontWeight: FontWeight.bold))
            : const Text('Verifikasi Email', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Form(
          key: _formKey,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              identityStep ? 'Data siswa' : 'Verifikasi email',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.primaryNavy),
            ),
            const SizedBox(height: 8),
            Text(
              identityStep
                  ? 'NIS terdaftar mengisi nama otomatis. NIS baru tetap dapat memakai nama manual.'
                  : 'Kode OTP dikirim ke Gmail ini. Akun belum dibuat sampai email terverifikasi dan password disimpan.',
              style: const TextStyle(fontSize: 13, height: 1.4, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 24),
            if (identityStep) ...[
              const Text('NIS', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nisController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (value) {
                  _nisDebounce?.cancel();
                  if (RegExp(r'^\d{4,}$').hasMatch(value)) {
                    _nisDebounce = Timer(const Duration(milliseconds: 500), () => _checkNis(value));
                  }
                },
                decoration: _decoration('Contoh: 212210490', Icons.badge_outlined).copyWith(
                  suffixIcon: _nisChecking
                      ? const Padding(padding: EdgeInsets.all(14), child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)))
                      : _nisFound
                          ? const Icon(Icons.check_circle, color: AppTheme.mintGreen)
                          : null,
                ),
                validator: (value) {
                  final cleaned = value?.trim() ?? '';
                  if (RegExp(r'^\d{4,}$').hasMatch(cleaned)) return null;
                  return 'NIS harus berisi minimal 4 angka';
                },
              ),
              const SizedBox(height: 16),
              const Text('Nama Lengkap', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _namaController,
                decoration: _decoration('Nama sesuai data sekolah', Icons.person_outline),
                validator: (value) => (value?.trim().length ?? 0) >= 3 ? null : 'Nama minimal 3 karakter',
              ),
            ] else ...[
              const Text('Gmail', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _emailController,
                focusNode: _emailFocusNode,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.email],
                decoration: _decoration('nama@gmail.com', Icons.email_outlined),
                validator: (value) {
                  final cleaned = value?.trim() ?? '';
                  if (RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(cleaned)) return null;
                  return 'Format email tidak valid';
                },
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: context.watch<AuthProvider>().isLoading ? null : _next,
                child: context.watch<AuthProvider>().isLoading
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : Text(identityStep ? 'Selanjutnya' : 'Kirim Kode Verifikasi'),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../providers/auth_provider.dart';
import 'main_navigation.dart';

class OtpVerificationScreen extends StatefulWidget {
  const OtpVerificationScreen({super.key, required this.email, this.isPasswordReset = false});
  final String email;
  final bool isPasswordReset;

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final _otpController = TextEditingController();
  bool _isSubmitting = false;
  bool _isResending = false;
  int _resendSeconds = 0;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _startResendCountdown();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  void _startResendCountdown() {
    _countdownTimer?.cancel();
    _resendSeconds = 60;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        timer.cancel();
        setState(() => _resendSeconds = 0);
        return;
      }
      setState(() => _resendSeconds--);
    });
  }

  void _notify(String message, {bool isError = true}) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: isError ? AppTheme.dangerRed : AppTheme.mintGreen,
    ),
  );

  Future<void> _verify() async {
    final otp = _otpController.text.trim();
    if (otp.length < 6) {
      _notify('Masukkan kode OTP 6 digit.');
      return;
    }
    setState(() => _isSubmitting = true);
    final auth = context.read<AuthProvider>();
    final ok = await auth.verifyOtp(email: widget.email, otp: otp);
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (ok) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => RegistrationPasswordScreen(email: widget.email)));
    } else {
      _notify(auth.errorMessage ?? 'OTP tidak valid.');
    }
  }

  Future<void> _resend() async {
    if (_isResending || _resendSeconds > 0) return;
    final auth = context.read<AuthProvider>();
    setState(() => _isResending = true);
    final ok = await auth.resendOtp(widget.email);
    if (!mounted) return;
    setState(() => _isResending = false);
    if (ok) {
      _startResendCountdown();
      _notify('OTP baru telah dikirim.', isError: false);
    } else {
      _notify(auth.errorMessage ?? 'Gagal mengirim OTP.');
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
        title: const Text('Verifikasi Email', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Masukkan kode OTP', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.primaryNavy)),
            const SizedBox(height: 8),
            Text(
              'Kode 6 digit dikirim ke ${widget.email}. Cek inbox atau folder spam.',
              style: const TextStyle(fontSize: 13, color: AppTheme.textMuted, height: 1.4),
            ),
            const SizedBox(height: 28),
            TextField(
              controller: _otpController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: const InputDecoration(
                hintText: '000000',
                counterText: '',
                prefixIcon: Icon(Icons.password_rounded, color: AppTheme.textMuted),
                fillColor: AppTheme.surfaceWhite,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _verify,
                child: _isSubmitting
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : const Text('Verifikasi', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: TextButton(
                onPressed: _resendSeconds > 0 ? null : _resend,
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.primaryBlue,
                  textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                child: Text(
                  _resendSeconds > 0 ? 'Kirim ulang dalam ${_resendSeconds}s' : 'Kirim ulang kode OTP',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RegistrationPasswordScreen extends StatefulWidget {
  const RegistrationPasswordScreen({super.key, required this.email});
  final String email;

  @override
  State<RegistrationPasswordScreen> createState() => _RegistrationPasswordScreenState();
}

class _RegistrationPasswordScreenState extends State<RegistrationPasswordScreen> {
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _loading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmation = true;

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _notify(String message, {bool isError = true}) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: isError ? AppTheme.dangerRed : AppTheme.mintGreen,
    ),
  );

  Future<void> _complete() async {
    if (_password.text.length < 8 || _password.text.length > 25) {
      _notify('Password harus 8 sampai 25 karakter.');
      return;
    }
    if (_password.text != _confirmation.text) {
      _notify('Konfirmasi password tidak cocok.');
      return;
    }
    setState(() => _loading = true);
    final auth = context.read<AuthProvider>();
    final ok = await auth.completeRegistration(email: widget.email, password: _password.text, passwordConfirmation: _confirmation.text);
    if (!mounted) return;
    setState(() => _loading = false);
    if (ok) {
      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const MainNavigation()), (_) => false);
    } else {
      _notify(auth.errorMessage ?? 'Pendaftaran akun gagal.');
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
        title: const Text('Buat Password', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Buat password akun', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.primaryNavy)),
            const SizedBox(height: 8),
            const Text('Minimal 8 karakter, maksimal 25 karakter.', style: TextStyle(fontSize: 13, color: AppTheme.textMuted, height: 1.4)),
            const SizedBox(height: 24),
            TextField(
              controller: _password,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: 'Password',
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _confirmation,
              obscureText: _obscureConfirmation,
              decoration: InputDecoration(
                labelText: 'Konfirmasi password',
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _obscureConfirmation = !_obscureConfirmation),
                  icon: Icon(_obscureConfirmation ? Icons.visibility : Icons.visibility_off),
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _loading ? null : _complete,
                child: _loading
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : const Text('Daftarkan Akun', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

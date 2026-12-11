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

  @override
  void initState() {
    super.initState();
    final auth = Provider.of<AuthProvider>(context, listen: false);
    _resendCountdown();
  }

  void _resendCountdown() {
    setState(() => _resendSeconds = 60);
    Future.delayed(const Duration(seconds: 1), () {
      if (!mounted) return;
      setState(() => _resendSeconds = (_resendSeconds - 1).clamp(0, 60));
      if (_resendSeconds > 0) _resendCountdown();
    });
  }

  Future<void> _verify() async {
    final otp = _otpController.text.trim();
    if (otp.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan kode OTP 6 digit.'), backgroundColor: AppTheme.dangerRed),
      );
      return;
    }
    setState(() => _isSubmitting = true);
    final auth = context.read<AuthProvider>();
    final ok = await auth.verifyOtp(email: widget.email, otp: otp);
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (ok) {
      final msg = auth.isPendingApproval
          ? 'Email terverifikasi. Akun Anda menunggu persetujuan admin sebelum bisa meminjam buku.'
          : 'Email terverifikasi. Selamat datang!';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: const Color(0xFF047857)),
      );
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainNavigation()),
        (r) => false,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.errorMessage ?? 'OTP tidak valid.'), backgroundColor: AppTheme.dangerRed),
      );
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
      setState(() => _resendSeconds = 60);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('OTP baru telah dikirim.'), backgroundColor: const Color(0xFF047857)),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.errorMessage ?? 'Gagal mengirim OTP.'), backgroundColor: AppTheme.dangerRed),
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
        title: const Text('Verifikasi Email', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Padding(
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
                fillColor: Color(0xFFF8FAFC),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _verify,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryNavy,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: _isSubmitting
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : const Text('Verifikasi', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: TextButton(
                onPressed: _resendSeconds > 0 ? null : _resend,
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

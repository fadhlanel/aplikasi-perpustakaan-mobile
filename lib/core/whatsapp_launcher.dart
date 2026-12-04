import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../providers/auth_provider.dart';
import '../providers/config_provider.dart';

/// Nomor contoh bawaan. Jika konfigurasi masih memakai nilai ini, nomor
/// dianggap belum diatur oleh admin.
const String _defaultWhatsAppNumber = '081234567890';

/// Mengubah nomor Indonesia menjadi format internasional tanpa tanda baca.
/// Mengembalikan `null` jika nomor tidak valid.
String? normalizeWhatsAppNumber(String raw) {
  var digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return null;

  if (digits.startsWith('0')) {
    digits = '62${digits.substring(1)}';
  } else if (digits.startsWith('8')) {
    digits = '62$digits';
  } else if (digits.startsWith('620')) {
    digits = '62${digits.substring(3)}';
  }

  if (digits.length < 10 || digits.length > 15) return null;
  return digits;
}

/// Membuka WhatsApp pustakawan memakai nomor dan template dari
/// `GET /api/v1/config`, dengan identitas siswa yang sedang login.
Future<void> openLibraryWhatsApp(BuildContext context) async {
  final config = context.read<ConfigProvider>();
  final profile = context.read<AuthProvider>().profile;

  var rawNumber = config.whatsappNomor.trim();
  final defaultNumber = normalizeWhatsAppNumber(_defaultWhatsAppNumber);

  // Konfigurasi bisa belum termuat saat tombol ditekan. Muat ulang sekali
  // sebelum memakai nomor placeholder.
  if (rawNumber.isEmpty ||
      normalizeWhatsAppNumber(rawNumber) == defaultNumber) {
    await config.load();
    rawNumber = config.whatsappNomor.trim();
  }

  final phone = normalizeWhatsAppNumber(rawNumber);
  if (phone == null || phone == defaultNumber) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Nomor WhatsApp pustakawan belum diatur. Silakan hubungi admin perpustakaan.',
          ),
        ),
      );
    }
    return;
  }

  final message = config.whatsappTemplate
      .replaceAll('{nama}', profile.nama)
      .replaceAll('{nis}', profile.nis)
      .replaceAll('{kelas}', profile.kelas);
  final encodedMessage = Uri.encodeComponent(message);

  // Coba aplikasi WhatsApp langsung, lalu fallback ke tautan web.
  final appUri = Uri.parse('whatsapp://send?phone=$phone&text=$encodedMessage');
  final webUri = Uri.parse('https://wa.me/$phone?text=$encodedMessage');

  if (await _tryLaunch(appUri)) return;
  if (await _tryLaunch(webUri)) return;

  await Clipboard.setData(ClipboardData(text: message));
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'WhatsApp tidak dapat dibuka. Pesan sudah disalin; hubungi $phone.',
        ),
      ),
    );
  }
}

Future<bool> _tryLaunch(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

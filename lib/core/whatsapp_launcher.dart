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

/// Membangun URL resmi "Click to Chat" WhatsApp.
///
/// WhatsApp mendokumentasikan `https://wa.me/<nomor>?text=...` sebagai
/// universal link yang Preferred. Format ini membuka aplikasi WhatsApp
/// langsung bila WhatsApp terpasang, dan tetap menjadi halaman konfirmasi
/// "Continue to Chat" bila tidak terpasang.
///
/// Parameter query dibangun manual memakai [Uri.encodeComponent] karena
/// [Uri] menyandikan spasi query menjadi `+` untuk scheme non-HTTP, yang
/// tidak Always ditafsirkan WhatsApp sebagai spasi.
Uri buildWhatsAppWebUri(String phone, String message) {
  return Uri.parse(
    'https://wa.me/$phone?text=${Uri.encodeComponent(message)}',
  );
}

/// Membangun URL scheme aplikasi `whatsapp://` sebagai fallback.
Uri buildWhatsAppAppUri(String phone, String message) {
  return Uri.parse(
    'whatsapp://send?phone=$phone&text=${Uri.encodeComponent(message)}',
  );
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
    print('[DEBUG-a4f2] phone == null or defaultNumber, defaultNumber: $defaultNumber, rawNumber: $rawNumber');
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

  print('[DEBUG-a4f2] phone: $phone, message: "$message"');

  // Urutan percobaan:
  // 1. `https://wa.me/...` - universal link resmi WhatsApp. Dipakai FIRST
  //    karena scheme `whatsapp://` tidak terdaftar di sebagian perangkat
  //    Android sehingga launchUrl mengembalikan false.
  // 2. `whatsapp://send?...` - fallback untuk membuka aplikasi langsung.
  // 3. `https://api.whatsapp.com/send?...` - fallback terakhir via browser.
  final uris = <Uri>[
    buildWhatsAppWebUri(phone, message),
    buildWhatsAppAppUri(phone, message),
    Uri.parse(
      'https://api.whatsapp.com/send?phone=$phone'
      '&text=${Uri.encodeComponent(message)}',
    ),
  ];
  
  print('[DEBUG-a4f2] URIs to try:');
  for (final uri in uris) {
    print('[DEBUG-a4f2]   ${uri.toString()}');
  }

  for (final uri in uris) {
    if (await _tryLaunch(uri)) {
      print('[DEBUG-a4f2] launch succeeded for ${uri.toString()}');
      return;
    }
  }

  print('[DEBUG-a4f2] all launch attempts failed, showing snackbar');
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

/// Mel.launch URL dan mengembalikan `true` bila berhasil.
///
/// Mode `externalApplication` dipakai agar URL diserahkan ke aplikasi lain
/// (bukan WebView in-app). Mode `externalNonBrowserApplication` dicoba
/// berikutnya untuk scheme non-HTTP seperti `whatsapp://`.
Future<bool> _tryLaunch(Uri uri) async {
  print('[DEBUG-a4f2] tryLaunch: ${uri.toString()}');
  
  try {
    if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      print('[DEBUG-a4f2] launchUrl(externalApplication) success');
      return true;
    }
    print('[DEBUG-a4f2] launchUrl(externalApplication) returned false');
  } catch (e) {
    print('[DEBUG-a4f2] launchUrl(externalApplication) exception: $e');
  }

  if (uri.scheme != 'http' && uri.scheme != 'https') {
    try {
      final result = await launchUrl(
        uri,
        mode: LaunchMode.externalNonBrowserApplication,
      );
      print('[DEBUG-a4f2] launchUrl(externalNonBrowserApplication) returned: $result');
      return result;
    } catch (e) {
      print('[DEBUG-a4f2] launchUrl(externalNonBrowserApplication) exception: $e');
      return false;
    }
  }

  return false;
}

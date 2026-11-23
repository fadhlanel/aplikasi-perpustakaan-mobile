import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../providers/auth_provider.dart';
import '../providers/config_provider.dart';

/// Membuka WhatsApp pustakawan memakai nomor dan template dari
/// `GET /api/v1/config`, dengan identitas siswa yang sedang login.
Future<void> openLibraryWhatsApp(BuildContext context) async {
  final config = context.read<ConfigProvider>();
  final profile = context.read<AuthProvider>().profile;

  var phone = config.whatsappNomor.replaceAll(RegExp(r'[^0-9]'), '');
  if (phone.startsWith('0')) {
    phone = '62${phone.substring(1)}';
  } else if (phone.startsWith('8')) {
    phone = '62$phone';
  }

  final message = config.whatsappTemplate
      .replaceAll('{nama}', profile.nama)
      .replaceAll('{nis}', profile.nis)
      .replaceAll('{kelas}', profile.kelas);

  final uri = Uri.parse(
    'https://wa.me/$phone?text=${Uri.encodeComponent(message)}',
  );

  if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
      context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('WhatsApp tidak dapat dibuka.')),
    );
  }
}

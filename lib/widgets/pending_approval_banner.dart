import 'package:flutter/material.dart';

/// Peringatan akun yang belum disetujui admin: hanya boleh melihat katalog,
/// menandai buku, mengubah profil, dan mengganti password.
class PendingApprovalBanner extends StatelessWidget {
  const PendingApprovalBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.do_not_disturb_on_rounded,
            color: Color(0xFFB45309),
            size: 20,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Akun anda belum di aktifkan, menunggu persetujuan Admin. '
              'Sementara ini hanya katalog, pencarian, simpan buku, edit profil, '
              'dan ganti password yang tersedia.',
              style: TextStyle(
                fontSize: 11.5,
                height: 1.35,
                fontWeight: FontWeight.w600,
                color: Color(0xFF92400E),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

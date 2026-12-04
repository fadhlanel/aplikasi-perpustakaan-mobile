/// Data konstanta default dan konfigurasi aplikasi
class AppConstants {
  AppConstants._();

  static const String appName = 'Pustaka Digital';
  static const String appTagline = 'Sistem Perpustakaan Pintar SMK / SMA';
  static const String schoolName = 'SMK Negeri 6 Jember';

  // Default Student Data (Sesuai Desain Figma)
  static const String defaultStudentName = 'Muhammad Irsyadul I.';
  static const String defaultNis = '2122.10.490';
  static const String defaultKelas = 'XII RPL 3';
  static const String defaultStatus = 'Anggota Aktif';
  static const String defaultPin = '123456';

  // Kebijakan Peminjaman
  static const int maxLoanQuota = 3;
  static const int loanDurationDays = 7;
  static const String loanPolicyText =
      'Maksimal 3 buku aktif. Durasi peminjaman 1-7 hari, user bisa memilih durasi. Perpanjangan maksimal 1 kali, 1 hari.';
}

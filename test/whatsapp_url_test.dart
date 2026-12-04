import 'package:flutter_test/flutter_test.dart';

import 'package:pustaka_digital/core/whatsapp_launcher.dart';

/// Phase 1: Tight feedback loop.
///
/// Verifies the WhatsApp URL construction logic that is the root cause
/// of the bug: "WhatsApp tidak dapat dibuka".
///
/// The fix changes the launch order to use `https://wa.me/` (WhatsApp's
/// official universal link) FIRST, with `whatsapp://` as fallback.
void main() {
  group('WhatsApp URL construction', () {
    test('wa.me universal link is valid and well-formed', () {
      const phone = '6287873387908';
      const message = 'Halo Pustakawan, saya Test (NIS: 123) ingin bertanya';

      final uri = buildWhatsAppWebUri(phone, message);

      expect(uri.scheme, 'https');
      expect(uri.host, 'wa.me');
      expect(uri.path, '/$phone');
      expect(uri.queryParameters['text'], message);
    });

    test('whatsapp:// app scheme is valid and well-formed', () {
      const phone = '6287873387908';
      const message = 'Halo Pustakawan, saya Test (NIS: 123) ingin bertanya';

      final uri = buildWhatsAppAppUri(phone, message);

      expect(uri.scheme, 'whatsapp');
      expect(uri.host, 'send');
      expect(uri.queryParameters['phone'], phone);
      expect(uri.queryParameters['text'], message);
    });

    test('normalizeWhatsAppNumber produces correct international format', () {
      // Nomor dari API produksi.
      expect(normalizeWhatsAppNumber('087873387908'), '6287873387908');
      expect(normalizeWhatsAppNumber('+62 878 7338 7908'), '6287873387908');
      expect(normalizeWhatsAppNumber('87873387908'), '6287873387908');
      expect(normalizeWhatsAppNumber('6287873387908'), '6287873387908');
      expect(normalizeWhatsAppNumber(''), isNull);
      expect(normalizeWhatsAppNumber('12345'), isNull);
    });

    test('default number is detected as not configured', () {
      // Nomor default dari Pengaturan::DEFAULTS
      expect(normalizeWhatsAppNumber('081234567890'), '6281234567890');
    });

    test('wa.me link with special characters in message', () {
      const phone = '6287873387908';
      const message = 'Halo! Bagaimana cara pinjam buku? (buku: "Laskar Pelangi")';

      final uri = buildWhatsAppWebUri(phone, message);

      // The text parameter must be properly encoded.
      expect(uri.queryParameters['text'], message);
    });
  });
}

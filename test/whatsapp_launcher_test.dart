import 'package:flutter_test/flutter_test.dart';

import 'package:pustaka_digital/core/whatsapp_launcher.dart';

void main() {
  test('normalisasi nomor WhatsApp Indonesia', () {
    expect(normalizeWhatsAppNumber('0878-7338-7908'), '6287873387908');
    expect(normalizeWhatsAppNumber('+62 878 7338 7908'), '6287873387908');
    expect(normalizeWhatsAppNumber('87873387908'), '6287873387908');
    expect(normalizeWhatsAppNumber('6287873387908'), '6287873387908');
    expect(normalizeWhatsAppNumber(''), isNull);
    expect(normalizeWhatsAppNumber('12345'), isNull);
  });
}

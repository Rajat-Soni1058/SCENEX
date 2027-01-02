import 'dart:convert';

import 'package:client/services/QRservice.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('QR data contains the visitor id and current activity', () {
    final payload = base64Url
        .encode(utf8.encode(jsonEncode({'id': 'visitor-123'})))
        .replaceAll('=', '');
    final timestamp = DateTime.utc(2026, 12, 24);

    final qrData = Qrservice.generateQrData(
      'header.$payload.signature',
      1,
      42,
      timestamp,
    );
    final decoded = jsonDecode(qrData) as Map<String, dynamic>;

    expect(decoded['uid'], 'visitor-123');
    expect(decoded['entry'], 1);
    expect(decoded['nonce'], 42);
    expect(decoded['dateTime'], timestamp.toIso8601String());
  });

  test('QR data rejects a token without a visitor id', () {
    final payload = base64Url
        .encode(utf8.encode(jsonEncode({'role': 'visitor'})))
        .replaceAll('=', '');

    expect(
      () => Qrservice.generateQrData(
        'header.$payload.signature',
        1,
        42,
        DateTime.utc(2026, 12, 24),
      ),
      throwsFormatException,
    );
  });
}

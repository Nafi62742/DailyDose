import 'package:dailydose/core/utils/join_code.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('QR value round-trips to the code', () {
    expect(JoinCode.toQr('abc234'), 'dailydose://join/ABC234');
    expect(JoinCode.parse(JoinCode.toQr('ABC234')), 'ABC234');
  });

  test('accepts a bare code and tidies it', () {
    expect(JoinCode.parse(' abc234 '), 'ABC234');
    expect(JoinCode.parse('DAILYDOSE://JOIN/XYZ789/'), 'XYZ789');
  });

  test('rejects anything that is not an invite', () {
    for (final raw in [null, '', 'ABC23', 'ABC2345', 'https://example.com', 'dailydose://join/AB-234']) {
      expect(JoinCode.parse(raw), isNull, reason: '$raw');
    }
  });
}

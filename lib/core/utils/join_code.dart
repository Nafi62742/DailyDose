/// What a family invite QR code holds, and how a scanned value is read back.
///
/// The QR holds `dailydose://join/ABC123`, so a phone camera app shows it as a
/// DailyDose link rather than a bare word. The scanner also accepts a QR that
/// holds just the 6-letter code.
abstract class JoinCode {
  static const length = 6;
  static const _prefix = 'dailydose://join/';
  static final _code = RegExp(r'^[A-Z0-9]{6}$');

  static String toQr(String code) => '$_prefix${code.toUpperCase()}';

  /// The family code in [raw], or null when it is not a DailyDose invite.
  static String? parse(String? raw) {
    if (raw == null) return null;
    var value = raw.trim();
    if (value.toLowerCase().startsWith(_prefix)) value = value.substring(_prefix.length);
    value = value.replaceAll('/', '').toUpperCase();
    return _code.hasMatch(value) ? value : null;
  }
}

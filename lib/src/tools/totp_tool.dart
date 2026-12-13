import 'package:auth_totp/auth_totp.dart';
import 'package:qr/qr.dart';

/// Genera códigos TOTP compatibles con `pyotp`, el validador del backend.
///
/// El backend valida los 6 dígitos con `pyotp.TOTP(secret).verify(code)`, cuyos
/// valores por defecto son SHA1, 6 dígitos y una ventana de 30 segundos.
///
/// Se usa [AuthTOTP.generateHOTPCode] con el contador derivado del tiempo (en
/// lugar de `generateTOTPCode`, que lee `DateTime.now()` por dentro) para poder
/// inyectar la fecha en las pruebas. El resultado es idéntico: TOTP es HOTP con
/// `counter = unixSeconds ~/ 30`.
class TotpTool {
  const TotpTool._();

  static const int period = 30;
  static const int digits = 6;

  static final RegExp _validSecret = RegExp(r'^[A-Z2-7]{16,}$');
  static final RegExp _separators = RegExp(r'[\s-]');

  /// Devuelve el código de 6 dígitos o `null` si el secreto no es Base32 válido.
  static String? generate(String secret, {DateTime? at}) {
    final normalized = _normalizeSecret(secret);
    if (normalized == null) return null;

    final epochSeconds = (at ?? DateTime.now()).millisecondsSinceEpoch ~/ 1000;
    return AuthTOTP.generateHOTPCode(
      secretKey: normalized,
      counter: epochSeconds ~/ period,
      digits: digits,
      algorithm: OTPAlgorithm.sha1,
    );
  }

  /// Segundos que le quedan al código actual, en el rango 1..[period].
  static int secondsRemaining({DateTime? at}) {
    final epochSeconds = (at ?? DateTime.now()).millisecondsSinceEpoch ~/ 1000;
    return period - (epochSeconds % period);
  }

  /// Agrupa el código para mostrarlo: `123456` -> `123 456`.
  static String formatCode(String code) {
    if (code.length != digits) return code;
    return '${code.substring(0, 3)} ${code.substring(3)}';
  }

  /// Construye el URI `otpauth://` estándar para importar el secreto en una app
  /// de autenticación. Devuelve `null` si el secreto no es Base32 válido.
  static Uri? buildOtpAuthUri({
    required String issuer,
    required String nickname,
    required String secret,
  }) {
    final normalized = _normalizeSecret(secret);
    if (normalized == null) return null;

    return Uri(
      scheme: 'otpauth',
      host: 'totp',
      path: '/$issuer:$nickname',
      queryParameters: {
        'secret': normalized,
        'issuer': issuer,
        'algorithm': 'SHA1',
        'digits': '$digits',
        'period': '$period',
      },
    );
  }

  /// Genera la matriz QR (offline, sin servicios externos) para el URI TOTP.
  static QrImage? buildQrImage({
    required String issuer,
    required String nickname,
    required String secret,
  }) {
    final uri = buildOtpAuthUri(issuer: issuer, nickname: nickname, secret: secret);
    if (uri == null) return null;

    return QrImage(
      QrCode.fromData(
        data: uri.toString(),
        errorCorrectLevel: QrErrorCorrectLevel.M,
      ),
    );
  }

  static String? _normalizeSecret(String secret) {
    final normalized = secret.replaceAll(_separators, '').toUpperCase();
    return _validSecret.hasMatch(normalized) ? normalized : null;
  }
}

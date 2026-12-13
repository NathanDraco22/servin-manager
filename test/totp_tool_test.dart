import 'package:flutter_test/flutter_test.dart';
import 'package:service_manager_front/src/tools/totp_tool.dart';

void main() {
  // Base32 de "12345678901234567890", el secreto de los vectores RFC 4226/6238.
  const secret = 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ';

  group('TotpTool.generate', () {
    test('coincide con los vectores RFC 6238 (SHA1, 6 dígitos)', () {
      expect(TotpTool.generate(secret, at: _at(59)), '287082');
      expect(TotpTool.generate(secret, at: _at(1111111109)), '081804');
      expect(TotpTool.generate(secret, at: _at(1111111111)), '050471');
      expect(TotpTool.generate(secret, at: _at(1234567890)), '005924');
      expect(TotpTool.generate(secret, at: _at(2000000000)), '279037');
      expect(TotpTool.generate(secret, at: _at(20000000000)), '353130');
    });

    test('mantiene el código dentro de la misma ventana de 30 s', () {
      expect(TotpTool.generate(secret, at: _at(30)), '287082');
      expect(TotpTool.generate(secret, at: _at(59)), '287082');
    });

    test('cambia el código al cruzar la ventana de 30 s', () {
      expect(TotpTool.generate(secret, at: _at(29)), '755224');
      expect(TotpTool.generate(secret, at: _at(30)), '287082');
    });

    test('normaliza secretos en minúsculas y con separadores', () {
      expect(TotpTool.generate(secret.toLowerCase(), at: _at(59)), '287082');
      expect(TotpTool.generate('GEZD GNBV GY3T QOJQ GEZD GNBV GY3T QOJQ', at: _at(59)), '287082');
    });

    test('devuelve null si el secreto no es Base32 válido', () {
      expect(TotpTool.generate('', at: _at(59)), isNull);
      expect(TotpTool.generate('NO-ES-BASE32!!!', at: _at(59)), isNull);
      expect(TotpTool.generate('ABCDEFGHIJKLM', at: _at(59)), isNull);
      expect(TotpTool.generate('ABCDEFGHIJKLMN0P', at: _at(59)), isNull);
    });
  });

  group('TotpTool.secondsRemaining', () {
    test('calcula la ventana de 30 segundos', () {
      expect(TotpTool.secondsRemaining(at: _at(0)), 30);
      expect(TotpTool.secondsRemaining(at: _at(29)), 1);
      expect(TotpTool.secondsRemaining(at: _at(30)), 30);
      expect(TotpTool.secondsRemaining(at: _at(59)), 1);
    });
  });

  group('TotpTool.buildOtpAuthUri', () {
    test('construye un otpauth compatible con Google Authenticator', () {
      final uri = TotpTool.buildOtpAuthUri(
        issuer: 'Neptuno',
        nickname: 'mi-establecimiento',
        secret: secret,
      );

      expect(uri, isNotNull);
      expect(uri!.scheme, 'otpauth');
      expect(uri.host, 'totp');
      expect(uri.path, '/Neptuno:mi-establecimiento');
      expect(uri.queryParameters['secret'], secret);
      expect(uri.queryParameters['issuer'], 'Neptuno');
      expect(uri.queryParameters['algorithm'], 'SHA1');
      expect(uri.queryParameters['digits'], '6');
      expect(uri.queryParameters['period'], '30');
    });

    test('codifica espacios en la etiqueta', () {
      final uri = TotpTool.buildOtpAuthUri(
        issuer: 'Serum',
        nickname: 'mi local',
        secret: secret,
      );

      expect(uri, isNotNull);
      expect(uri!.toString(), contains('Serum:mi%20local'));
      expect(uri.queryParameters['issuer'], 'Serum');
    });

    test('normaliza el secreto antes de incluirlo', () {
      final uri = TotpTool.buildOtpAuthUri(
        issuer: 'Mercury',
        nickname: 'demo',
        secret: secret.toLowerCase(),
      );

      expect(uri?.queryParameters['secret'], secret);
    });

    test('devuelve null si el secreto no es Base32 válido', () {
      expect(
        TotpTool.buildOtpAuthUri(issuer: 'Neptuno', nickname: 'demo', secret: 'NO-ES-BASE32'),
        isNull,
      );
    });
  });

  group('TotpTool.buildQrImage', () {
    test('genera la matriz QR del URI', () {
      final qrImage = TotpTool.buildQrImage(
        issuer: 'Cometabox',
        nickname: 'clinica-cometa',
        secret: secret,
      );

      expect(qrImage, isNotNull);
      expect(qrImage!.moduleCount, greaterThan(0));
      expect(qrImage.isDark(0, 0), isTrue);
    });

    test('devuelve null si el secreto no es Base32 válido', () {
      expect(
        TotpTool.buildQrImage(issuer: 'Neptuno', nickname: 'demo', secret: 'NO-ES-BASE32'),
        isNull,
      );
    });
  });

  test('formatCode agrupa en bloques de 3 + 3', () {
    expect(TotpTool.formatCode('123456'), '123 456');
    expect(TotpTool.formatCode('12345'), '12345');
  });
}

DateTime _at(int epochSeconds) => DateTime.fromMillisecondsSinceEpoch(epochSeconds * 1000, isUtc: true);

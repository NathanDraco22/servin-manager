import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';
import 'package:service_manager_front/src/modules/servin/view/widgets/qr_matrix_view.dart';
import 'package:service_manager_front/src/tools/totp_tool.dart';
import 'package:service_manager_front/widgets/dialogs/dialog_manager.dart';
import 'package:share_plus/share_plus.dart';

Future<void> showTotpQrDialog(
  BuildContext context, {
  required String issuer,
  required String nickname,
  required String secret,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => TotpQrDialog(
      issuer: issuer,
      nickname: nickname,
      secret: secret,
    ),
  );
}

/// Diálogo con el QR `otpauth://` del Servin para importarlo en Google
/// Authenticator, con opción de compartirlo como imagen PNG.
class TotpQrDialog extends StatefulWidget {
  const TotpQrDialog({
    super.key,
    required this.issuer,
    required this.nickname,
    required this.secret,
  });

  final String issuer;
  final String nickname;
  final String secret;

  @override
  State<TotpQrDialog> createState() => _TotpQrDialogState();
}

class _TotpQrDialogState extends State<TotpQrDialog> {
  final GlobalKey _qrKey = GlobalKey();
  late final QrImage? _qrImage;
  bool _isSharing = false;

  @override
  void initState() {
    super.initState();
    _qrImage = TotpTool.buildQrImage(
      issuer: widget.issuer,
      nickname: widget.nickname,
      secret: widget.secret,
    );
  }

  Future<void> _shareQrImage() async {
    setState(() => _isSharing = true);
    try {
      final boundary = _qrKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        throw Exception('No se pudo encontrar el código QR');
      }

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw Exception('No se pudieron obtener los bytes de la imagen');
      }

      final safeNickname = widget.nickname.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final xFile = XFile.fromData(
        byteData.buffer.asUint8List(),
        mimeType: 'image/png',
        name: 'totp_${safeNickname.isEmpty ? 'servin' : safeNickname}.png',
      );

      await SharePlus.instance.share(
        ShareParams(
          files: [xFile],
          text: 'Código TOTP - ${widget.issuer} (${widget.nickname})',
          subject: 'Código TOTP - ${widget.nickname}',
        ),
      );
    } catch (e) {
      if (mounted) {
        await DialogManager.showErrorDialog(
          context,
          'No se pudo compartir el QR: $e',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSharing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final qrImage = _qrImage;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.qr_code_2_rounded, size: 24),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Escanear en Google Authenticator',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: 'Cerrar',
                    onPressed: _isSharing ? null : () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (qrImage == null)
                Text(
                  'No se pudo generar el código QR: el secreto del Servin no es Base32 válido.',
                  style: TextStyle(color: Colors.red.shade700, fontSize: 12),
                )
              else ...[
                RepaintBoundary(
                  key: _qrKey,
                  child: Container(
                    color: Colors.white,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        QrMatrixView(qrImage: qrImage, size: 220),
                        const SizedBox(height: 10),
                        Text(
                          '${widget.issuer} · ${widget.nickname}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  '1. Abre Google Authenticator (o tu app de autenticación).\n'
                  '2. Toca "+" y elige "Escanear código QR".\n'
                  '3. Apunta la cámara a este código.',
                  style: TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFDBA74)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.warning_amber_rounded, size: 18, color: Color(0xFFC2410C)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Este QR contiene el secreto del Servin. Quien lo escanee podrá generar códigos de activación. Compártelo solo con el propietario.',
                          style: TextStyle(fontSize: 11, color: Colors.orange.shade900),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _isSharing ? null : _shareQrImage,
                  icon: _isSharing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.share_rounded, size: 18),
                  label: Text(_isSharing ? 'Generando imagen...' : 'Compartir imagen'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

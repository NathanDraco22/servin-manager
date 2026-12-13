import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

/// Pinta una matriz [QrImage] en blanco y negro, incluyendo la zona de silencio
/// necesaria para que los lectores QR la reconozcan.
class QrMatrixView extends StatelessWidget {
  const QrMatrixView({
    super.key,
    required this.qrImage,
    this.size = 220,
    this.quietZone = 4,
  });

  final QrImage qrImage;
  final double size;
  final int quietZone;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Código QR de autenticación',
      image: true,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _QrMatrixPainter(qrImage: qrImage, quietZone: quietZone),
        ),
      ),
    );
  }
}

class _QrMatrixPainter extends CustomPainter {
  _QrMatrixPainter({required this.qrImage, required this.quietZone});

  final QrImage qrImage;
  final int quietZone;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);

    final totalModules = qrImage.moduleCount + quietZone * 2;
    final moduleSize = math.min(size.width, size.height) / totalModules;
    final offsetX = (size.width - moduleSize * totalModules) / 2;
    final offsetY = (size.height - moduleSize * totalModules) / 2;
    final foreground = Paint()
      ..color = Colors.black
      ..isAntiAlias = false;

    for (var row = 0; row < qrImage.moduleCount; row++) {
      for (var col = 0; col < qrImage.moduleCount; col++) {
        if (!qrImage.isDark(row, col)) continue;
        canvas.drawRect(
          Rect.fromLTWH(
            offsetX + (col + quietZone) * moduleSize,
            offsetY + (row + quietZone) * moduleSize,
            moduleSize,
            moduleSize,
          ),
          foreground,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrMatrixPainter oldDelegate) =>
      oldDelegate.qrImage != qrImage || oldDelegate.quietZone != quietZone;
}

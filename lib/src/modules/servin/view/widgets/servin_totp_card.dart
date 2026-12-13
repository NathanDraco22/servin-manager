import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:service_manager_front/src/domain/models/servins.dart';
import 'package:service_manager_front/src/modules/servin/view/dialogs/totp_qr_dialog.dart';
import 'package:service_manager_front/src/modules/servin/view/servin_type_visuals.dart';
import 'package:service_manager_front/src/tools/totp_tool.dart';

/// Tarjeta que muestra el código TOTP de activación de un Servin con su
/// cuenta atrás, imitando el comportamiento de Google Authenticator.
class ServinTotpCard extends StatefulWidget {
  const ServinTotpCard({
    super.key,
    required this.secret,
    required this.nickname,
    required this.type,
  });

  /// Secreto Base32 del Servin (`servin.apiKey`).
  final String secret;

  /// Identificador del Servin, usado como cuenta en el QR TOTP.
  final String nickname;

  /// Tipo de Servin, usado como emisor del QR TOTP.
  final ServinType type;

  @override
  State<ServinTotpCard> createState() => _ServinTotpCardState();
}

class _ServinTotpCardState extends State<ServinTotpCard> {
  Timer? _timer;
  String? _code;
  int _secondsRemaining = TotpTool.period;

  @override
  void initState() {
    super.initState();
    _code = TotpTool.generate(widget.secret);
    _secondsRemaining = TotpTool.secondsRemaining();
    _scheduleNextTick();
  }

  @override
  void didUpdateWidget(covariant ServinTotpCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.secret != widget.secret) {
      _code = TotpTool.generate(widget.secret);
      _secondsRemaining = TotpTool.secondsRemaining();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Programa el siguiente refresco justo al cruzar el segundo, de modo que la
  /// cuenta atrás y el cambio de código coincidan con el reloj (como Google
  /// Authenticator) y no acumulen deriva.
  void _scheduleNextTick() {
    _timer?.cancel();
    final now = DateTime.now();
    final wait = Duration(milliseconds: 1000 - now.millisecond);
    _timer = Timer(wait, () {
      _refresh();
      _scheduleNextTick();
    });
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {
      _code = TotpTool.generate(widget.secret);
      _secondsRemaining = TotpTool.secondsRemaining();
    });
  }

  Future<void> _copyCode() async {
    final code = _code;
    if (code == null) return;
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Código $code copiado al portapapeles.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openQrDialog() {
    if (_code == null) return;
    showTotpQrDialog(
      context,
      issuer: widget.type.displayName,
      nickname: widget.nickname,
      secret: widget.secret,
    );
  }

  Color get _timerColor {
    if (_secondsRemaining <= 5) return Colors.red;
    if (_secondsRemaining <= 10) return Colors.orange;
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    final code = _code;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.shield_outlined,
                size: 20,
                color: Color(0xFF0F766E),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Código de Activación (TOTP)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Color(0xFF0F766E),
                  ),
                ),
              ),
              if (code != null) ...[
                IconButton(
                  icon: const Icon(Icons.qr_code_2_rounded, size: 20),
                  tooltip: 'Ver código QR',
                  onPressed: _openQrDialog,
                ),
                IconButton(
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  tooltip: 'Copiar código',
                  onPressed: _copyCode,
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          if (code == null)
            Text(
              'El secreto almacenado no es un Base32 válido para TOTP.',
              style: TextStyle(fontSize: 12, color: Colors.red.shade700),
            )
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  TotpTool.formatCode(code),
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(width: 12),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    '$_secondsRemaining s',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: _timerColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: _secondsRemaining / TotpTool.period,
                minHeight: 6,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation<Color>(_timerColor),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Vence en $_secondsRemaining s. El código se renueva automáticamente.',
              style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade600),
            ),
          ],
        ],
      ),
    );
  }
}

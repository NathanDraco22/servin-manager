import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:service_manager_front/src/domain/models/servins.dart';
import 'package:service_manager_front/src/domain/repository/repository.dart';
import 'package:service_manager_front/src/modules/receipt/view/dialogs/receipt_editor_dialog.dart';
import 'package:service_manager_front/src/modules/servin/view/servin_type_visuals.dart';
import 'package:service_manager_front/src/modules/servin/view/widgets/servin_totp_card.dart';
import 'package:service_manager_front/src/modules/virtual_catalog_api_key/view/virtual_catalog_api_key_screen.dart';
import 'package:share_plus/share_plus.dart';

// Función para navegar a la pantalla del visor
Future<void> showServinViewerScreen(
  BuildContext context, {
  required ServinInDb servin,
  bool isCurrentDemo = false,
  VoidCallback? onDemoStatusChanged,
  VoidCallback? onReceiptCreated,
}) async {
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => ServinViewerScreen(
        servin: servin,
        isCurrentDemo: isCurrentDemo,
        onDemoStatusChanged: onDemoStatusChanged,
        onReceiptCreated: onReceiptCreated,
      ),
    ),
  );
}

class ServinViewerScreen extends StatefulWidget {
  const ServinViewerScreen({
    super.key,
    required this.servin,
    this.isCurrentDemo = false,
    this.onDemoStatusChanged,
    this.onReceiptCreated,
  });

  final ServinInDb servin;
  final bool isCurrentDemo;
  final VoidCallback? onDemoStatusChanged;
  final VoidCallback? onReceiptCreated;

  @override
  State<ServinViewerScreen> createState() => _ServinViewerScreenState();
}

class _ServinViewerScreenState extends State<ServinViewerScreen> {
  late ServinInDb _servin;
  late bool _isCurrentDemo;
  bool _isSettingDemo = false;

  @override
  void initState() {
    super.initState();
    _servin = widget.servin;
    _isCurrentDemo = widget.isCurrentDemo;
  }

  Future<void> _createReceipt() async {
    await showReceiptEditorDialog(context, initialServin: _servin);
    widget.onReceiptCreated?.call();
    if (!mounted) return;
    try {
      final updated = await context.read<ServinsRepository>().getServinById(_servin.id);
      if (updated != null && mounted) {
        setState(() => _servin = updated);
      }
    } catch (_) {}
  }

  Future<void> _setAsCurrentDemo() async {
    setState(() => _isSettingDemo = true);
    try {
      final repo = context.read<ServinsRepository>();
      await repo.setCurrentDemoServin(widget.servin.id);
      if (mounted) {
        setState(() {
          _isCurrentDemo = true;
          _isSettingDemo = false;
        });
        widget.onDemoStatusChanged?.call();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${widget.servin.name} fijado como Demo Actual del sistema.'),
            backgroundColor: const Color(0xFFD97706),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSettingDemo = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al establecer demo: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final servin = _servin;
    return Scaffold(
      floatingActionButton: !servin.isDemo
          ? FloatingActionButton.extended(
              onPressed: _createReceipt,
              icon: const Icon(Icons.receipt_long_rounded),
              label: const Text('Crear Recibo'),
            )
          : null,
      appBar: AppBar(
        title: Text(servin.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.vpn_key_rounded),
            tooltip: "API Keys (Virtual Catalog)",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => VirtualCatalogApiKeyScreen(
                    initialServin: _servin,
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: "Compartir",
            onPressed: () {
              final String textToShare =
                  "Nombre: ${servin.name}\n"
                  "Alias: ${servin.nickname}\n"
                  "API Key: ${servin.apiKey}";

              SharePlus.instance.share(
                ShareParams(
                  text: textToShare,
                  subject: "Servin Information",
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _InfoRow(title: 'Nombre', value: servin.name),
              const Divider(),
              _InfoRow(title: 'Apodo o Alias', value: servin.nickname),
              const Divider(),
              _InfoRow(
                title: 'Tipo',
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: servin.type.backgroundColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.circle,
                          size: 8,
                          color: servin.type.color,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          servin.type.name.toUpperCase(),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: servin.type.darkTextColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Divider(),
              _InfoRow(title: 'Api Key', value: servin.apiKey),
              const SizedBox(height: 4),
              ServinTotpCard(
                secret: servin.apiKey,
                nickname: servin.nickname,
                type: servin.type,
              ),
              const Divider(),
              _InfoRow(title: 'Nombre del Propietario', value: servin.ownerName),
              const Divider(),
              _InfoRow(title: 'URL', value: servin.url, isLink: true),
              const Divider(),
              _InfoRow(title: 'Precio', value: '\$${servin.price}'),
              const Divider(),
              _InfoRow(
                title: 'Día de Pago Mensual',
                value: servin.paymentDate != null ? 'Día ${servin.paymentDate} de cada mes' : 'Predeterminado (Día 1)',
              ),
              const Divider(),
              _InfoRow(
                title: 'Ciclo de Facturación',
                value: servin.billingCycle == ServinBillingCycle.annual ? 'Anual' : 'Mensual',
              ),
              const Divider(),
              _InfoRow(
                title: 'Próximo Pago',
                value: servin.nextPayment != null
                    ? '${servin.nextPayment!.day.toString().padLeft(2, '0')}/${servin.nextPayment!.month.toString().padLeft(2, '0')}/${servin.nextPayment!.year} (${formatDaysUntilPayment(servin.nextPayment!)})'
                    : 'Sin fecha registrada',
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Cuenta Demo / Prueba'),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: servin.isDemo ? Colors.orange.shade50 : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: servin.isDemo ? Colors.orange.shade300 : Colors.grey.shade300,
                    ),
                  ),
                  child: Text(
                    servin.isDemo ? 'DEMO' : 'CLIENTE REAL',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: servin.isDemo ? Colors.orange.shade900 : Colors.grey.shade700,
                    ),
                  ),
                ),
              ),
              if (servin.isDemo) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _isCurrentDemo ? const Color(0xFFFEF3C7) : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _isCurrentDemo ? const Color(0xFFF59E0B) : const Color(0xFFE2E8F0),
                      width: _isCurrentDemo ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _isCurrentDemo ? Icons.stars_rounded : Icons.science_outlined,
                            color: _isCurrentDemo ? const Color(0xFFD97706) : Colors.blueGrey,
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _isCurrentDemo ? 'Servin Demo Actual del Sistema' : 'Servin Demo Disponible',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: _isCurrentDemo ? const Color(0xFF92400E) : Colors.blueGrey.shade800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _isCurrentDemo
                            ? 'Este es el Servin activo que recibirán automáticamente los clientes que pulsen "Probar Versión Demo" en Neptuno.'
                            : 'Puedes establecer este Servin como el demo activo para que los nuevos clientes de Neptuno ingresen directamente a él.',
                        style: TextStyle(
                          fontSize: 12,
                          color: _isCurrentDemo ? const Color(0xFFB45309) : Colors.blueGrey.shade600,
                        ),
                      ),
                      if (!_isCurrentDemo) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _isSettingDemo ? null : _setAsCurrentDemo,
                            icon: _isSettingDemo
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Icon(Icons.star_rounded, size: 18),
                            label: Text(
                              _isSettingDemo ? 'Asignando...' : 'Establecer como Demo Actual',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFD97706),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Multi-Sucursal'),
                trailing: Icon(
                  servin.isMultiBranch ? Icons.check_circle : Icons.cancel,
                  color: servin.isMultiBranch ? Colors.green : Colors.red,
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('¿Usa Fecha de Expiración?'),
                trailing: Icon(
                  servin.isUsingExpirationDate ? Icons.check_circle : Icons.cancel,
                  color: servin.isUsingExpirationDate ? Colors.green : Colors.red,
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Activo'),
                trailing: Icon(
                  servin.isActive ? Icons.check_circle : Icons.cancel,
                  color: servin.isActive ? Colors.green : Colors.red,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Widget auxiliar para mostrar la información de forma consistente
class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.title,
    this.value = '',
    this.isLink = false,
    this.child,
  });

  final String title;
  final String value;
  final bool isLink;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 4),
          child ??
              SelectableText(
                value,
                style: TextStyle(
                  fontSize: 16,
                  color: isLink ? Colors.blue : null,
                  decoration: isLink ? TextDecoration.underline : null,
                ),
              ),
        ],
      ),
    );
  }
}

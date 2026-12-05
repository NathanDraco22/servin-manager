import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';
import 'package:service_manager_front/src/domain/models/receipts.dart';
import 'package:service_manager_front/src/domain/models/servins.dart';
import 'package:service_manager_front/src/domain/repository/repository.dart';
import 'package:service_manager_front/src/modules/receipt/cubit/write_receipt_cubit.dart';
import 'package:service_manager_front/src/modules/receipt/view/dialogs/receipt_editor_dialog.dart';
import 'package:service_manager_front/src/modules/receipt/view/receipt_screen.dart';
import 'package:service_manager_front/src/modules/servin/cubit/read_servin_cubit.dart';
import 'package:service_manager_front/src/modules/servin/cubit/write_servin_cubit.dart';
import 'package:service_manager_front/src/modules/servin/view/dialogs/servin_editor_dialog.dart';
import 'package:service_manager_front/src/modules/servin/view/dialogs/servin_viewer_dialog.dart';
import 'package:service_manager_front/src/modules/servin/view/servin_type_visuals.dart';

enum _ServinFilter { all, pending, real, demo }

class ServinScreen extends StatelessWidget {
  const ServinScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final servinRepo = context.read<ServinsRepository>();
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => ReadServinCubit(
            servinsRepository: servinRepo,
          )..getAll(),
        ),
        BlocProvider(
          create: (context) => WriteServinCubit(
            servinsRepository: servinRepo,
          ),
        ),
        BlocProvider(
          create: (context) => WriteReceiptCubit(
            receiptsRepository: context.read<ReceiptsRepository>(),
          ),
        ),
      ],
      child: const _RootScaffold(),
    );
  }
}

class _RootScaffold extends StatelessWidget {
  const _RootScaffold();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: AppBar(
          title: const Text('Servins (Establecimientos)'),
          elevation: 0,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Recargar',
              onPressed: () {
                context.read<ReadServinCubit>().getAll();
              },
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            showServinEditorServinDialog(context);
          },
          icon: const Icon(Icons.add),
          label: const Text('Nuevo Servin'),
        ),
        body: const _Body(),
      ),
    );
  }
}

class _Body extends StatefulWidget {
  const _Body();

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  _ServinFilter _currentFilter = _ServinFilter.all;
  Map<String, ServinBillingStatus> _billingStatusMap = {};
  bool _isLoadingBilling = false;
  String? _currentDemoServinId;

  @override
  void initState() {
    super.initState();
    _loadBillingStatus();
    _loadCurrentDemo();
  }

  Future<void> _loadCurrentDemo() async {
    try {
      final servinsRepo = context.read<ServinsRepository>();
      final demo = await servinsRepo.getCurrentDemoServin();
      if (mounted) {
        setState(() {
          _currentDemoServinId = demo?.id;
        });
      }
    } catch (_) {}
  }

  Future<void> _setAsCurrentDemo(ServinInDb servin) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmar Servin Demo'),
        content: Text('¿Deseas establecer a "${servin.name}" como el Servin Demo Actual del sistema?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD97706)),
            child: const Text('Establecer'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    try {
      final servinsRepo = context.read<ServinsRepository>();
      await servinsRepo.setCurrentDemoServin(servin.id);
      if (mounted) {
        setState(() => _currentDemoServinId = servin.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${servin.name} establecido como Demo Actual.'),
            backgroundColor: const Color(0xFFD97706),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al establecer demo: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _loadBillingStatus() async {
    setState(() => _isLoadingBilling = true);
    try {
      final receiptsRepo = context.read<ReceiptsRepository>();
      final list = await receiptsRepo.getBillingStatus();
      if (mounted) {
        setState(() {
          _billingStatusMap = {for (final item in list) item.servinId: item};
          _isLoadingBilling = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingBilling = false);
      }
    }
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      context.read<ReadServinCubit>().getAll(),
      _loadBillingStatus(),
      _loadCurrentDemo(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ReadServinCubit, ReadServinState>(
      builder: (context, state) {
        if (state is ReadServinLoading || state is ReadServinInitial) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state is ReadServinError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 12),
                  Text(
                    'Error: ${state.message}',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _refreshAll,
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          );
        }

        state as ReadServinSuccess;
        final servins = state.items;

        if (servins.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.storefront_outlined,
                  size: 64,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  'No hay Servins registrados aún',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: () => showServinEditorServinDialog(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Crear Primer Servin'),
                ),
              ],
            ),
          );
        }

        // Conteo para las pestañas de filtro
        final totalCount = servins.length;
        final demoCount = servins.where((s) => s.isDemo).length;
        final realCount = servins.where((s) => !s.isDemo).length;
        final pendingCount = servins.where((s) {
          if (s.isDemo) return false;
          final status = _billingStatusMap[s.id];
          return status?.isPendingPayment ?? false;
        }).length;

        // Filtrado de la lista actual
        final filteredServins = servins.where((s) {
          switch (_currentFilter) {
            case _ServinFilter.all:
              return true;
            case _ServinFilter.pending:
              if (s.isDemo) return false;
              final status = _billingStatusMap[s.id];
              return status?.isPendingPayment ?? false;
            case _ServinFilter.real:
              return !s.isDemo;
            case _ServinFilter.demo:
              return s.isDemo;
          }
        }).toList();

        return RefreshIndicator(
          onRefresh: _refreshAll,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                children: [
                  // --- Barra Superior de Filtros Rápidos ---
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _FilterPill(
                            label: 'Todos ($totalCount)',
                            icon: Icons.apps_rounded,
                            isSelected: _currentFilter == _ServinFilter.all,
                            onTap: () => setState(() => _currentFilter = _ServinFilter.all),
                          ),
                          const SizedBox(width: 8),
                          _FilterPill(
                            label: 'Pendientes ($pendingCount)',
                            icon: Icons.pending_actions_rounded,
                            badgeColor: pendingCount > 0 ? Colors.red.shade600 : Colors.grey,
                            isSelected: _currentFilter == _ServinFilter.pending,
                            highlightUrgent: pendingCount > 0,
                            onTap: () => setState(() => _currentFilter = _ServinFilter.pending),
                          ),
                          const SizedBox(width: 8),
                          _FilterPill(
                            label: 'Reales ($realCount)',
                            icon: Icons.verified_user_outlined,
                            isSelected: _currentFilter == _ServinFilter.real,
                            onTap: () => setState(() => _currentFilter = _ServinFilter.real),
                          ),
                          const SizedBox(width: 8),
                          _FilterPill(
                            label: 'Demos ($demoCount)',
                            icon: Icons.science_outlined,
                            badgeColor: Colors.orange.shade800,
                            isSelected: _currentFilter == _ServinFilter.demo,
                            onTap: () => setState(() => _currentFilter = _ServinFilter.demo),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // --- Indicador de carga de cobro en segundo plano ---
                  if (_isLoadingBilling)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.0),
                      child: LinearProgressIndicator(minHeight: 2),
                    ),

                  // --- Lista de Servins ---
                  Expanded(
                    child: filteredServins.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24.0),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _currentFilter == _ServinFilter.pending
                                        ? Icons.check_circle_outline_rounded
                                        : Icons.filter_alt_off_outlined,
                                    size: 56,
                                    color: _currentFilter == _ServinFilter.pending
                                        ? Colors.green.shade400
                                        : Colors.grey.shade400,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    _currentFilter == _ServinFilter.pending
                                        ? '¡Excelente! No hay clientes con cobros pendientes'
                                        : 'No hay Servins para este filtro',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey.shade700,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 10),
                                  TextButton(
                                    onPressed: () => setState(() => _currentFilter = _ServinFilter.all),
                                    child: const Text('Mostrar Todos'),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            itemCount: filteredServins.length,
                            itemBuilder: (context, index) {
                              final servin = filteredServins[index];
                              final isNew = state.newItems.contains(servin);
                              final isUpdated = state.updatedItems.contains(servin);
                              final billing = _billingStatusMap[servin.id];

                              return _ServinCard(
                                servin: servin,
                                isNew: isNew,
                                isUpdated: isUpdated,
                                billingStatus: billing,
                                isCurrentDemo: servin.id == _currentDemoServinId,
                                onPaymentCreated: _loadBillingStatus,
                                onSetAsCurrentDemo: _setAsCurrentDemo,
                                onDemoStatusChanged: _loadCurrentDemo,
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
    this.badgeColor,
    this.highlightUrgent = false,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;
  final Color? badgeColor;
  final bool highlightUrgent;

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color border;
    Color fg;

    if (isSelected) {
      if (highlightUrgent) {
        bg = Colors.red.shade700;
        border = Colors.red.shade800;
        fg = Colors.white;
      } else {
        bg = Theme.of(context).primaryColor;
        border = Theme.of(context).primaryColor;
        fg = Colors.white;
      }
    } else {
      if (highlightUrgent) {
        bg = Colors.red.shade50;
        border = Colors.red.shade200;
        fg = Colors.red.shade800;
      } else {
        bg = Colors.white;
        border = Colors.grey.shade300;
        fg = Colors.grey.shade800;
      }
    }

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected ? Colors.white : (badgeColor ?? fg),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ServinCard extends StatefulWidget {
  const _ServinCard({
    required this.servin,
    this.isNew = false,
    this.isUpdated = false,
    this.billingStatus,
    this.isCurrentDemo = false,
    this.onPaymentCreated,
    this.onSetAsCurrentDemo,
    this.onDemoStatusChanged,
  });

  final ServinInDb servin;
  final bool isNew;
  final bool isUpdated;
  final ServinBillingStatus? billingStatus;
  final bool isCurrentDemo;
  final VoidCallback? onPaymentCreated;
  final ValueChanged<ServinInDb>? onSetAsCurrentDemo;
  final VoidCallback? onDemoStatusChanged;

  @override
  State<_ServinCard> createState() => _ServinCardState();
}

class _ServinCardState extends State<_ServinCard> {
  final GlobalKey _cardBoundaryKey = GlobalKey();
  bool _isSharing = false;

  Future<void> _shareCardAsImage() async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    try {
      await Future.delayed(const Duration(milliseconds: 20));
      final boundary =
          _cardBoundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final pngBytes = byteData.buffer.asUint8List();
      final servin = widget.servin;
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              pngBytes,
              mimeType: 'image/png',
              name: 'servin_${servin.nickname}.png',
            ),
          ],
          text: '${servin.name} (@${servin.nickname})',
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al compartir tarjeta: $e')),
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
    final servin = widget.servin;
    final isNew = widget.isNew;
    final isUpdated = widget.isUpdated;
    final billingStatus = widget.billingStatus;
    final isCurrentDemo = widget.isCurrentDemo;
    final onPaymentCreated = widget.onPaymentCreated;
    final onSetAsCurrentDemo = widget.onSetAsCurrentDemo;
    final onDemoStatusChanged = widget.onDemoStatusChanged;

    Color? cardBorderColor;
    if (isNew) {
      cardBorderColor = Colors.green.shade400;
    } else if (isUpdated) {
      cardBorderColor = Colors.blue.shade400;
    } else if (servin.isDemo && isCurrentDemo) {
      cardBorderColor = const Color(0xFFF59E0B);
    } else if (servin.isDemo) {
      cardBorderColor = Colors.orange.shade200;
    } else if (billingStatus?.isPendingPayment == true) {
      cardBorderColor = Colors.red.shade300;
    }

    final isPending = !servin.isDemo && (billingStatus?.isPendingPayment ?? false);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: RepaintBoundary(
        key: _cardBoundaryKey,
        child: Card(
          elevation: isPending ? 3 : 2,
          margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: cardBorderColor ?? Colors.grey.shade200,
          width: cardBorderColor != null ? 1.5 : 1,
        ),
      ),
      color: Colors.white,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => showServinViewerScreen(
          context,
          servin: servin,
          isCurrentDemo: isCurrentDemo,
          onDemoStatusChanged: onDemoStatusChanged,
          onReceiptCreated: onPaymentCreated,
        ),
        onLongPress: () => showServinEditorServinDialog(context, servin: servin),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- Header: Icono + Nombre + Badges ---
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: servin.type.backgroundColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.storefront_rounded,
                      color: servin.type.color,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                servin.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            if (servin.billingCycle == ServinBillingCycle.annual) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.indigo.shade50,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: Colors.indigo.shade200),
                                ),
                                child: Text(
                                  'ANUAL',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.indigo.shade800,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.blueGrey.shade50,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '@${servin.nickname}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.blueGrey.shade800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                servin.ownerName,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.blueGrey.shade600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),

                  // Badges: DEMO vs Activo/Inactivo
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (servin.isDemo) ...[
                        if (isCurrentDemo) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFFD97706), width: 1.2),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.star_rounded, size: 13, color: Color(0xFFB45309)),
                                SizedBox(width: 3),
                                Text(
                                  'DEMO ACTUAL',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFFB45309),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                        ] else ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.orange.shade300),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.science_outlined, size: 12, color: Colors.orange.shade900),
                                const SizedBox(width: 3),
                                Text(
                                  'DEMO',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.orange.shade900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          InkWell(
                            onTap: () => onSetAsCurrentDemo?.call(servin),
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFBEB),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: const Color(0xFFFDE68A)),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.star_border_rounded, size: 12, color: Color(0xFFB45309)),
                                  SizedBox(width: 2),
                                  Text(
                                    'Fijar Actual',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFB45309),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                        ],
                      ],
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: servin.isActive ? Colors.green.shade50 : Colors.red.shade50,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: servin.isActive ? Colors.green.shade200 : Colors.red.shade200,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.circle,
                              size: 7,
                              color: servin.isActive ? Colors.green : Colors.red,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              servin.isActive ? 'Activo' : 'Inactivo',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: servin.isActive ? Colors.green.shade800 : Colors.red.shade800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // --- Estado de Cobranza (Si es cliente real) ---
              if (!servin.isDemo && servin.isActive) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: isPending ? Colors.red.shade50 : Colors.green.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isPending ? Colors.red.shade200 : Colors.green.shade200,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isPending ? Icons.warning_amber_rounded : Icons.check_circle_rounded,
                        size: 16,
                        color: isPending ? Colors.red.shade700 : Colors.green.shade700,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Builder(
                          builder: (context) {
                            final nextPay = billingStatus?.nextPayment ?? servin.nextPayment;
                            final daysText = nextPay != null ? formatDaysUntilPayment(nextPay) : null;
                            final dateText = nextPay != null
                                ? '${nextPay.day.toString().padLeft(2, '0')}/${nextPay.month.toString().padLeft(2, '0')}/${nextPay.year}'
                                : null;

                            String label;
                            if (isPending) {
                              if (daysText != null && dateText != null) {
                                label = '$daysText · Próx. pago: $dateText';
                              } else {
                                label = billingStatus?.pendingReason ?? 'Pendiente de cobro';
                              }
                            } else {
                              if (daysText != null && dateText != null) {
                                label = '$daysText · Próx. pago: $dateText';
                              } else {
                                label = 'Al día en sus pagos';
                              }
                            }

                            return Text(
                              label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isPending ? Colors.red.shade900 : Colors.green.shade900,
                              ),
                            );
                          },
                        ),
                      ),
                      if (isPending) ...[
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            minimumSize: const Size(0, 0),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            backgroundColor: Colors.red.shade700,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                          ),
                          onPressed: () async {
                            await showReceiptEditorDialog(context, initialServin: servin);
                            onPaymentCreated?.call();
                          },
                          icon: const Icon(Icons.receipt_long_rounded, size: 14),
                          label: const Text('Cobrar', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],

              const Divider(height: 1),
              const SizedBox(height: 10),

              // --- Fila Inferior de Datos: Precio, Día de Cobro, Sistema ---
              Row(
                children: [
                  // Precio Mensual
                  Text(
                    '\$${servin.price}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Colors.blueGrey.shade900,
                    ),
                  ),
                  Text(
                    servin.billingCycle == ServinBillingCycle.annual ? ' /año' : ' /mes',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.blueGrey.shade500,
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Día de Pago
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.teal.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 11,
                          color: Colors.teal.shade700,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          servin.paymentDate != null ? 'Día ${servin.paymentDate}' : 'Día 1',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.teal.shade900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Tipo de Servin
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: servin.type.backgroundColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.circle,
                          size: 6,
                          color: servin.type.color,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          servin.type.name.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: servin.type.darkTextColor,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Spacer(),
                  IconButton(
                    icon: _isSharing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.share_outlined, size: 18),
                    tooltip: 'Compartir tarjeta como imagen',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: _isSharing ? null : _shareCardAsImage,
                  ),
                  const SizedBox(width: 10),
                  IconButton(
                    icon: const Icon(Icons.receipt_outlined, size: 18),
                    tooltip: 'Ver Recibos de este Servin',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ReceiptScreen(initialServinId: servin.id),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: Colors.grey.shade400,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
        ),
      ),
    );
  }
}

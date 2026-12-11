import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:service_manager_front/src/domain/models/servins.dart';
import 'package:service_manager_front/src/domain/models/virtual_catalog_api_keys.dart';
import 'package:service_manager_front/src/domain/repository/repository.dart';
import 'package:service_manager_front/src/modules/virtual_catalog_api_key/cubit/read_virtual_catalog_api_key_cubit.dart';
import 'package:service_manager_front/src/modules/virtual_catalog_api_key/cubit/write_virtual_catalog_api_key_cubit.dart';
import 'package:service_manager_front/src/modules/virtual_catalog_api_key/view/dialogs/create_virtual_catalog_api_key_dialog.dart';
import 'package:service_manager_front/widgets/dialogs/dialog_manager.dart';
import 'package:share_plus/share_plus.dart';

class VirtualCatalogApiKeyScreen extends StatelessWidget {
  const VirtualCatalogApiKeyScreen({super.key, this.initialServin});

  final ServinInDb? initialServin;

  @override
  Widget build(BuildContext context) {
    final repo = context.read<VirtualCatalogApiKeysRepository>();
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => ReadVirtualCatalogApiKeyCubit(
            apiKeysRepository: repo,
            servinIdFilter: initialServin?.id,
          )..getAll(servinId: initialServin?.id),
        ),
        BlocProvider(
          create: (_) => WriteVirtualCatalogApiKeyCubit(
            apiKeysRepository: repo,
          ),
        ),
      ],
      child: _RootScaffold(initialServin: initialServin),
    );
  }
}

class _RootScaffold extends StatefulWidget {
  const _RootScaffold({this.initialServin});

  final ServinInDb? initialServin;

  @override
  State<_RootScaffold> createState() => _RootScaffoldState();
}

class _RootScaffoldState extends State<_RootScaffold> {
  List<ServinInDb> _servins = [];
  String? _selectedServinId;

  @override
  void initState() {
    super.initState();
    _selectedServinId = widget.initialServin?.id;
    if (widget.initialServin == null) {
      _loadServins();
    }
  }

  Future<void> _loadServins() async {
    try {
      final list = await context.read<ServinsRepository>().getAllServins();
      if (!mounted) return;
      setState(() => _servins = list);
    } catch (_) {}
  }

  Future<void> _createKey(BuildContext context) async {
    ServinInDb? preselected = widget.initialServin;
    if (preselected == null && _selectedServinId != null) {
      preselected = _servins.cast<ServinInDb?>().firstWhere(
            (s) => s?.id == _selectedServinId,
            orElse: () => null,
          );
    }

    final created = await showCreateVirtualCatalogApiKeyDialog(
      context,
      initialServin: preselected,
    );
    if (created != null && context.mounted) {
      await Clipboard.setData(ClipboardData(text: created.rawKey));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'API Key "${created.name}" creada y copiada al portapapeles.',
          ),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeServinId = widget.initialServin?.id ?? _selectedServinId;
    return BlocListener<WriteVirtualCatalogApiKeyCubit,
        WriteVirtualCatalogApiKeyState>(
      listener: (context, state) {
        if (state is VirtualCatalogApiKeyRevoked) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('API Key "${state.item.name}" revocada.')),
          );
        } else if (state is VirtualCatalogApiKeyDeleted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('API Key "${state.item.name}" eliminada.')),
          );
        } else if (state is VirtualCatalogApiKeysSynced) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Sincronización completa (${state.items.length} llaves).',
              ),
              backgroundColor: Colors.green,
            ),
          );
        } else if (state is WriteVirtualCatalogApiKeyError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${state.message}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      },
      child: SafeArea(
        child: Scaffold(
          backgroundColor: Colors.grey.shade100,
          appBar: AppBar(
            title: Text(
              widget.initialServin != null
                  ? 'API Keys • ${widget.initialServin!.name}'
                  : 'Virtual Catalog API Keys',
            ),
            elevation: 0,
            actions: [
              if (activeServinId != null)
                IconButton(
                  icon: const Icon(Icons.sync_rounded),
                  tooltip: 'Sincronizar estado con Virtual Catalog',
                  onPressed: () => context
                      .read<WriteVirtualCatalogApiKeyCubit>()
                      .sync(activeServinId),
                ),
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: 'Recargar',
                onPressed: () => context
                    .read<ReadVirtualCatalogApiKeyCubit>()
                    .getAll(servinId: activeServinId),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _createKey(context),
            icon: const Icon(Icons.add),
            label: const Text('Nueva API Key'),
          ),
          body: Column(
            children: [
              if (widget.initialServin == null && _servins.isNotEmpty)
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: DropdownButtonFormField<String?>(
                    initialValue: _selectedServinId,
                    decoration: const InputDecoration(
                      labelText: 'Filtrar por Servin',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Todos los Servins'),
                      ),
                      ..._servins.map(
                        (s) => DropdownMenuItem<String?>(
                          value: s.id,
                          child: Text('${s.name} (${s.nickname})'),
                        ),
                      ),
                    ],
                    onChanged: (val) {
                      setState(() => _selectedServinId = val);
                      context
                          .read<ReadVirtualCatalogApiKeyCubit>()
                          .getAll(servinId: val);
                    },
                  ),
                ),
              const Expanded(child: _Body()),
            ],
          ),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ReadVirtualCatalogApiKeyCubit,
        ReadVirtualCatalogApiKeyState>(
      builder: (context, state) {
        if (state is ReadVirtualCatalogApiKeyLoading ||
            state is ReadVirtualCatalogApiKeyInitial) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state is ReadVirtualCatalogApiKeyError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 12),
                  Text(state.message, textAlign: TextAlign.center),
                ],
              ),
            ),
          );
        }

        if (state is ReadVirtualCatalogApiKeySuccess) {
          if (state.items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.vpn_key_off_outlined,
                        size: 56, color: Colors.grey),
                    SizedBox(height: 12),
                    Text(
                      'No hay API Keys registradas',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Crea una nueva API Key para integraciones como CometaBox.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
            itemCount: state.items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) => _ApiKeyCard(
              apiKey: state.items[index],
            ),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }
}

class _ApiKeyCard extends StatefulWidget {
  const _ApiKeyCard({required this.apiKey});

  final VirtualCatalogApiKeyInDb apiKey;

  @override
  State<_ApiKeyCard> createState() => _ApiKeyCardState();
}

class _ApiKeyCardState extends State<_ApiKeyCard> {
  bool _revealKey = false;

  String _formatEpoch(int ms) {
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    return '${dt.day.toString().padLeft(2, '0')}/'
        '${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  Future<void> _copyKey() async {
    await Clipboard.setData(ClipboardData(text: widget.apiKey.rawKey));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('API Key copiada al portapapeles.')),
    );
  }

  Future<void> _revokeKey() async {
    final confirm = await DialogManager.confirmActionDialog(
      context,
      '¿Revocar la API Key "${widget.apiKey.name}"? Dejará de funcionar inmediatamente en Virtual Catalog.',
    );
    if (confirm == true && mounted) {
      context.read<WriteVirtualCatalogApiKeyCubit>().revoke(widget.apiKey.id);
    }
  }

  Future<void> _deleteKey() async {
    final confirm = await DialogManager.confirmActionDialog(
      context,
      '¿Eliminar la API Key "${widget.apiKey.name}"?',
    );
    if (confirm == true && mounted) {
      context.read<WriteVirtualCatalogApiKeyCubit>().delete(widget.apiKey.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final key = widget.apiKey;
    final statusLabel = key.isRevoked
        ? 'REVOCADA'
        : key.isExpired
            ? 'EXPIRADA'
            : 'ACTIVA';
    final statusColor = key.isRevoked
        ? Colors.orange
        : key.isExpired
            ? Colors.red
            : Colors.green;

    return Card(
      elevation: 1.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        key.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Servin: ${key.servinNickname} • ${key.remoteKeyId}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: statusColor.shade800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SelectableText(
                      _revealKey ? key.rawKey : key.maskedKey,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 13,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      _revealKey
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 18,
                    ),
                    tooltip: _revealKey ? 'Ocultar llave' : 'Mostrar llave',
                    onPressed: () => setState(() => _revealKey = !_revealKey),
                  ),
                  IconButton(
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    tooltip: 'Copiar llave completa',
                    onPressed: _copyKey,
                  ),
                  IconButton(
                    icon: const Icon(Icons.share_outlined, size: 18),
                    tooltip: 'Compartir llave',
                    onPressed: () {
                      SharePlus.instance.share(
                        ShareParams(
                          text:
                              'Virtual Catalog API Key (${key.name})\n'
                              'Servin: ${key.servinNickname}\n'
                              'X-API-KEY: ${key.rawKey}',
                          subject: 'Virtual Catalog API Key - ${key.name}',
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: key.scopes
                  .map(
                    (s) => Chip(
                      label: Text(s, style: const TextStyle(fontSize: 11)),
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Creada: ${_formatEpoch(key.createdAt)}'
                    '${key.expiresAt != null ? ' • Expira: ${_formatEpoch(key.expiresAt!)}' : ''}'
                    '${key.lastUsedAt != null ? ' • Último uso: ${_formatEpoch(key.lastUsedAt!)}' : ''}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ),
                if (!key.isRevoked)
                  TextButton.icon(
                    onPressed: _revokeKey,
                    icon: const Icon(Icons.block, size: 16),
                    label: const Text('Revocar'),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.orange.shade800,
                    ),
                  ),
                TextButton.icon(
                  onPressed: _deleteKey,
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: const Text('Eliminar'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red.shade700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

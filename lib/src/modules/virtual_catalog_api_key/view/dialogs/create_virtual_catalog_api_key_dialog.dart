import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:service_manager_front/src/domain/models/servins.dart';
import 'package:service_manager_front/src/domain/models/virtual_catalog_api_keys.dart';
import 'package:service_manager_front/src/domain/repository/repository.dart';
import 'package:service_manager_front/src/modules/virtual_catalog_api_key/cubit/write_virtual_catalog_api_key_cubit.dart';

Future<VirtualCatalogApiKeyInDb?> showCreateVirtualCatalogApiKeyDialog(
  BuildContext context, {
  ServinInDb? initialServin,
}) {
  final writeCubit = context.read<WriteVirtualCatalogApiKeyCubit>();
  final servinsRepo = context.read<ServinsRepository>();

  return showDialog<VirtualCatalogApiKeyInDb>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => MultiBlocProvider(
      providers: [
        BlocProvider.value(value: writeCubit),
      ],
      child: RepositoryProvider.value(
        value: servinsRepo,
        child: _CreateVirtualCatalogApiKeyDialog(initialServin: initialServin),
      ),
    ),
  );
}

class _CreateVirtualCatalogApiKeyDialog extends StatefulWidget {
  const _CreateVirtualCatalogApiKeyDialog({this.initialServin});

  final ServinInDb? initialServin;

  @override
  State<_CreateVirtualCatalogApiKeyDialog> createState() =>
      _CreateVirtualCatalogApiKeyDialogState();
}

class _CreateVirtualCatalogApiKeyDialogState
    extends State<_CreateVirtualCatalogApiKeyDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  List<ServinInDb> _servins = [];
  bool _loadingServins = false;
  String? _servinsError;
  ServinInDb? _selectedServin;
  final Set<String> _selectedScopes = {
    ...VirtualCatalogScope.cometaBoxPreset,
  };
  DateTime? _expiresAt;

  @override
  void initState() {
    super.initState();
    _selectedServin = widget.initialServin;
    if (_selectedServin == null) {
      _loadServins();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadServins() async {
    setState(() {
      _loadingServins = true;
      _servinsError = null;
    });
    try {
      final items = await context.read<ServinsRepository>().getAllServins();
      if (!mounted) return;
      setState(() {
        _servins = items;
        if (_servins.isNotEmpty) {
          _selectedServin = _servins.first;
        }
        _loadingServins = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _servinsError = e.toString();
        _loadingServins = false;
      });
    }
  }

  Future<void> _pickExpirationDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiresAt ?? now.add(const Duration(days: 365)),
      firstDate: now.add(const Duration(days: 1)),
      lastDate: DateTime(now.year + 10),
    );
    if (picked != null && mounted) {
      setState(() {
        _expiresAt = DateTime(picked.year, picked.month, picked.day, 23, 59, 59);
      });
    }
  }

  void _applyPreset(List<String> preset) {
    setState(() {
      _selectedScopes
        ..clear()
        ..addAll(preset);
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedServin == null) return;
    if (_selectedScopes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecciona al menos un scope para la llave.'),
        ),
      );
      return;
    }

    context.read<WriteVirtualCatalogApiKeyCubit>().create(
          CreateVirtualCatalogApiKey(
            servinId: _selectedServin!.id,
            name: _nameController.text.trim(),
            scopes: _selectedScopes.toList(),
            expiresAt: _expiresAt?.millisecondsSinceEpoch,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<WriteVirtualCatalogApiKeyCubit,
        WriteVirtualCatalogApiKeyState>(
      listener: (context, state) {
        if (state is VirtualCatalogApiKeyCreated) {
          Navigator.of(context).pop(state.item);
        } else if (state is WriteVirtualCatalogApiKeyError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error al crear API Key: ${state.message}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      },
      builder: (context, state) {
        final isSaving = state is WritingVirtualCatalogApiKey;
        return AlertDialog(
          title: const Text('Nueva API Key (Virtual Catalog)'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.initialServin != null)
                      InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Servin',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        child: Text(
                          '${widget.initialServin!.name} (${widget.initialServin!.nickname})',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      )
                    else if (_loadingServins)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: LinearProgressIndicator(),
                      )
                    else if (_servinsError != null)
                      Text(
                        'Error cargando Servins: $_servinsError',
                        style: const TextStyle(color: Colors.red),
                      )
                    else
                      DropdownButtonFormField<ServinInDb>(
                        initialValue: _selectedServin,
                        decoration: const InputDecoration(
                          labelText: 'Servin',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: _servins
                            .map(
                              (s) => DropdownMenuItem(
                                value: s,
                                child: Text('${s.name} (${s.nickname})'),
                              ),
                            )
                            .toList(),
                        onChanged: isSaving
                            ? null
                            : (val) => setState(() => _selectedServin = val),
                        validator: (val) =>
                            val == null ? 'Selecciona un Servin' : null,
                      ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nameController,
                      enabled: !isSaving,
                      decoration: const InputDecoration(
                        labelText: 'Nombre de la integración',
                        hintText: 'Ej. CometaBox, Catálogo Web',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      validator: (val) => (val == null || val.trim().isEmpty)
                          ? 'El nombre es requerido'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Permisos (Scopes)',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ActionChip(
                          label: const Text('Preset CometaBox'),
                          onPressed: isSaving
                              ? null
                              : () => _applyPreset(
                                    VirtualCatalogScope.cometaBoxPreset,
                                  ),
                        ),
                        ActionChip(
                          label: const Text('Catálogo Público'),
                          onPressed: isSaving
                              ? null
                              : () => _applyPreset(
                                    VirtualCatalogScope.publicCatalogPreset,
                                  ),
                        ),
                        ActionChip(
                          label: const Text('Todos'),
                          onPressed: isSaving
                              ? null
                              : () => _applyPreset(
                                    VirtualCatalogScope.all
                                        .map((e) => e.value)
                                        .toList(),
                                  ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...VirtualCatalogScope.all.map(
                      (scope) => CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(scope.label),
                        subtitle: Text(
                          scope.description,
                          style: const TextStyle(fontSize: 12),
                        ),
                        value: _selectedScopes.contains(scope.value),
                        onChanged: isSaving
                            ? null
                            : (checked) {
                                setState(() {
                                  if (checked == true) {
                                    _selectedScopes.add(scope.value);
                                  } else {
                                    _selectedScopes.remove(scope.value);
                                  }
                                });
                              },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: isSaving ? null : _pickExpirationDate,
                            icon: const Icon(Icons.event_outlined, size: 18),
                            label: Text(
                              _expiresAt == null
                                  ? 'Sin expiración (opcional)'
                                  : 'Expira: ${_expiresAt!.day.toString().padLeft(2, '0')}/${_expiresAt!.month.toString().padLeft(2, '0')}/${_expiresAt!.year}',
                            ),
                          ),
                        ),
                        if (_expiresAt != null)
                          IconButton(
                            tooltip: 'Quitar expiración',
                            icon: const Icon(Icons.clear),
                            onPressed: isSaving
                                ? null
                                : () => setState(() => _expiresAt = null),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton.icon(
              onPressed: isSaving ? null : _submit,
              icon: isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.vpn_key_rounded, size: 18),
              label: Text(isSaving ? 'Creando...' : 'Crear API Key'),
            ),
          ],
        );
      },
    );
  }
}

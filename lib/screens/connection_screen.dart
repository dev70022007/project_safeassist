import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../core/theme.dart';
import '../protocol/messages.dart';
import '../state/chair.dart';
import '../state/chair_registry.dart';

/// Connection screen: add chairs by IP/port, connect/disconnect, select active
/// chair, and edit chair position in centimetres (Version 1.1 D2).
class ConnectionScreen extends StatefulWidget {
  const ConnectionScreen({super.key});

  @override
  State<ConnectionScreen> createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends State<ConnectionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _hostController = TextEditingController();
  final _portController = TextEditingController(
    text: AppConstants.defaultChairPort.toString(),
  );
  final _demoIdController = TextEditingController();
  final _demoNameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _hostController.dispose();
    _portController.dispose();
    _demoIdController.dispose();
    _demoNameController.dispose();
    super.dispose();
  }

  void _addChair(ChairRegistry registry) {
    if (!_formKey.currentState!.validate()) return;
    final host = _hostController.text.trim();
    final port =
        int.tryParse(_portController.text.trim()) ?? AppConstants.defaultChairPort;
    final rawName = _nameController.text.trim();
    final name = rawName.isNotEmpty
        ? rawName
        : 'Chair ${registry.chairs.length + 1}';

    final chair = Chair(
      id: '${host}_${port}_${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      host: host,
      port: port,
    );
    registry.addChair(chair);
    _nameController.clear();
    _hostController.clear();
    _portController.text = AppConstants.defaultChairPort.toString();
  }

  Future<void> _editPositionDialog(
    BuildContext context,
    ChairRegistry registry,
    Chair chair,
  ) async {
    final xController = TextEditingController(text: chair.x.toString());
    final yController = TextEditingController(text: chair.y.toString());

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Edit Position: ${chair.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: xController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'X (cm)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: yController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Y (cm)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (saved == true) {
      final x = int.tryParse(xController.text.trim()) ?? chair.x;
      final y = int.tryParse(yController.text.trim()) ?? chair.y;
      registry.updateChairPosition(chair.id, x, y);
    }
    xController.dispose();
    yController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final registry = context.watch<ChairRegistry>();
    final chairs = registry.chairs;
    final activeId = registry.activeChair?.id;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<AppMode>(
          segments: const [
            ButtonSegment<AppMode>(
              value: AppMode.hardware,
              label: Text('Hardware Mode'),
              icon: Icon(Icons.router),
            ),
            ButtonSegment<AppMode>(
              value: AppMode.demo,
              label: Text('Demo Mode'),
              icon: Icon(Icons.science),
            ),
          ],
          selected: {registry.mode},
          onSelectionChanged: (selection) {
            registry.setMode(selection.first);
          },
        ),
        const SizedBox(height: 16),
        if (registry.isDemoMode) ...[
          Card(
            color: const Color(0xFFFFF3E0),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                'DEMO / SIMULATED MODE: Runs simulated wheelchairs internally '
                'with no ESP32 or external server.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.warningColor,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Add Simulated Chair',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _demoIdController,
            decoration: const InputDecoration(
              labelText: 'Chair ID (optional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _demoNameController,
            decoration: const InputDecoration(
              labelText: 'Display Name (optional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {
                registry.addSimulatedChair(
                  id: _demoIdController.text,
                  name: _demoNameController.text,
                );
                _demoIdController.clear();
                _demoNameController.clear();
              },
              icon: const Icon(Icons.add),
              label: const Text('Add Simulated Chair'),
            ),
          ),
        ] else ...[
          Text(
            'Add Chair',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Chair Name (optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _hostController,
                        decoration: const InputDecoration(
                          labelText: 'IP Address / Host',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Enter IP or host';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _portController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Port',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final port = int.tryParse(value?.trim() ?? '');
                          if (port == null || port < 1 || port > 65535) {
                            return 'Invalid port';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _addChair(registry),
                    icon: const Icon(Icons.add),
                    label: const Text('Add Chair'),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),
        Text(
          'Known Chairs',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        if (chairs.isEmpty)
          const Text('No chairs added yet.')
        else
          for (final chair in chairs)
            _ChairListTile(
              chair: chair,
              isActive: chair.id == activeId,
              onSelect: () => registry.selectActiveChair(chair.id),
              onConnectToggle: () {
                if (chair.linkState == LinkState.disconnected) {
                  registry.connectChair(chair.id);
                } else {
                  registry.disconnectChair(chair.id);
                }
              },
              onEditPosition: () =>
                  _editPositionDialog(context, registry, chair),
              onRemove: chair.isSimulated
                  ? () => registry.removeChair(chair.id)
                  : null,
              onTriggerAlert: chair.isSimulated &&
                      chair.linkState == LinkState.connected
                  ? (type) => registry.triggerSimulatedAlert(chair.id, type)
                  : null,
            ),
      ],
    );
  }
}

class _ChairListTile extends StatelessWidget {
  const _ChairListTile({
    required this.chair,
    required this.isActive,
    required this.onSelect,
    required this.onConnectToggle,
    required this.onEditPosition,
    this.onRemove,
    this.onTriggerAlert,
  });

  final Chair chair;
  final bool isActive;
  final VoidCallback onSelect;
  final VoidCallback onConnectToggle;
  final VoidCallback onEditPosition;
  final VoidCallback? onRemove;
  final void Function(AlertType type)? onTriggerAlert;

  @override
  Widget build(BuildContext context) {
    final linkVisual = AppTheme.visualForLinkState(chair.linkState);
    final isDisconnected = chair.linkState == LinkState.disconnected;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${chair.name}${isActive ? ' (Active)' : ''}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Icon(
                  linkVisual.icon,
                  color: linkVisual.foregroundColor,
                  size: 20,
                ),
                const SizedBox(width: 6),
                Text(
                  linkVisual.label,
                  style: TextStyle(
                    color: linkVisual.foregroundColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text('${chair.host}:${chair.port}  •  Pos: (${chair.x}, ${chair.y}) cm'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: onConnectToggle,
                  child: Text(isDisconnected ? 'Connect' : 'Disconnect'),
                ),
                OutlinedButton(
                  onPressed: isActive ? null : onSelect,
                  child: Text(isActive ? 'Active' : 'Set Active'),
                ),
                OutlinedButton.icon(
                  onPressed: onEditPosition,
                  icon: const Icon(Icons.edit_location_alt),
                  label: const Text('Position'),
                ),
                if (onRemove != null)
                  OutlinedButton.icon(
                    onPressed: onRemove,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Remove'),
                  ),
              ],
            ),
            if (onTriggerAlert != null) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: () => onTriggerAlert!(AlertType.movingObj),
                    child: const Text('Sim Alert: Moving Obj'),
                  ),
                  OutlinedButton(
                    onPressed: () => onTriggerAlert!(AlertType.estop),
                    child: const Text('Sim Alert: E-Stop'),
                  ),
                  OutlinedButton(
                    onPressed: () => onTriggerAlert!(AlertType.fault),
                    child: const Text('Sim Alert: Fault'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

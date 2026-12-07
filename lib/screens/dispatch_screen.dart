import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../state/chair_registry.dart';
import '../widgets/marker_grid.dart';

/// Dispatch screen: select a numbered marker (1–9) and dispatch the nearest
/// eligible `IDLE` chair with battery > 20%.
class DispatchScreen extends StatefulWidget {
  const DispatchScreen({super.key});

  @override
  State<DispatchScreen> createState() => _DispatchScreenState();
}

class _DispatchScreenState extends State<DispatchScreen> {
  int? _selectedMarkerId;
  DispatchResult? _lastResult;

  void _onDispatch(ChairRegistry registry) {
    final markerId = _selectedMarkerId;
    if (markerId == null) return;
    final result = registry.dispatchToMarker(markerId);
    setState(() {
      _lastResult = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    final registry = context.watch<ChairRegistry>();
    final arrival = registry.lastArrivalMessage;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Dispatch', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        const Text(
          'Select a destination marker (1–9). The nearest IDLE chair with '
          'battery above 20% will be dispatched.',
        ),
        const SizedBox(height: 16),
        MarkerGrid(
          selectedMarkerId: _selectedMarkerId,
          onSelectMarker: (id) {
            setState(() {
              _selectedMarkerId = id;
            });
          },
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: FilledButton.icon(
            onPressed: _selectedMarkerId != null
                ? () => _onDispatch(registry)
                : null,
            icon: const Icon(Icons.navigation),
            label: Text(
              _selectedMarkerId != null
                  ? 'Dispatch to Marker $_selectedMarkerId'
                  : 'Select a Marker',
            ),
          ),
        ),
        if (_lastResult != null) ...[
          const SizedBox(height: 16),
          Card(
            color: _lastResult!.success
                ? const Color(0xFFE0F2F1)
                : const Color(0xFFFFEBEE),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(
                    _lastResult!.success ? Icons.check_circle : Icons.error,
                    color: _lastResult!.success
                        ? AppTheme.secondaryColor
                        : AppTheme.errorColor,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _lastResult!.message,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: _lastResult!.success
                            ? AppTheme.secondaryColor
                            : AppTheme.errorColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (arrival != null) ...[
          const SizedBox(height: 12),
          Card(
            color: const Color(0xFFE3F2FD),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(Icons.flag, color: AppTheme.primaryColor),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      arrival,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

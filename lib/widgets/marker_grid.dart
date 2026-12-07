import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../core/theme.dart';

/// 3x3 grid of numbered destination markers (1–9) with `(x, y)` cm labels.
class MarkerGrid extends StatelessWidget {
  const MarkerGrid({
    super.key,
    required this.selectedMarkerId,
    required this.onSelectMarker,
  });

  final int? selectedMarkerId;
  final void Function(int markerId) onSelectMarker;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.2,
      ),
      itemCount: AppConstants.defaultMarkerCount,
      itemBuilder: (context, index) {
        final markerId = index + 1;
        final coords = AppConstants.markerCoordinates[markerId]!;
        final isSelected = selectedMarkerId == markerId;

        return Semantics(
          button: true,
          selected: isSelected,
          label: 'Marker $markerId at ${coords.x}, ${coords.y} centimetres',
          child: OutlinedButton(
            onPressed: () => onSelectMarker(markerId),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(
                AppTheme.minTouchTargetSize,
                AppTheme.minTouchTargetSize,
              ),
              backgroundColor: isSelected
                  ? AppTheme.primaryColor
                  : AppTheme.surfaceColor,
              foregroundColor: isSelected
                  ? Colors.white
                  : AppTheme.onSurfaceColor,
              side: BorderSide(
                color: isSelected
                    ? AppTheme.primaryColor
                    : const Color(0xFF4B5563),
                width: isSelected ? 2.5 : 1.5,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'M$markerId',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${coords.x}, ${coords.y}',
                  style: const TextStyle(fontSize: 14),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

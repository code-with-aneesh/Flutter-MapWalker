import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'location_picker_map.dart';

class InputForm extends StatelessWidget {
  final LatLng? selectedLocation;
  final LatLng initialCenter;
  final double distanceKm;
  final double targetCount;
  final bool isLoading;
  final ValueChanged<double> onDistanceChanged;
  final ValueChanged<double> onTargetCountChanged;
  final VoidCallback onGenerate;
  final ValueChanged<LatLng> onLocationTapped;
  final VoidCallback onMyLocation;

  const InputForm({
    super.key,
    required this.selectedLocation,
    required this.initialCenter,
    required this.distanceKm,
    required this.targetCount,
    required this.isLoading,
    required this.onDistanceChanged,
    required this.onTargetCountChanged,
    required this.onGenerate,
    required this.onLocationTapped,
    required this.onMyLocation,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.4),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.pin_drop, size: 20),
              const SizedBox(width: 8),
              const Text("Starting Point", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
              const Spacer(),
              if (selectedLocation == null)
                Text("Tap map to select", style: TextStyle(color: theme.colorScheme.error, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 200,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selectedLocation == null
                    ? theme.colorScheme.error.withOpacity(0.5)
                    : Colors.grey.withOpacity(0.3),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: LocationPickerMap(
              initialCenter: initialCenter,
              selectedLocation: selectedLocation,
              isLoading: isLoading,
              onLocationTapped: onLocationTapped,
              onMyLocation: onMyLocation,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Target Distance", style: TextStyle(fontWeight: FontWeight.w600)),
              Text(
                "${distanceKm.toStringAsFixed(1)} km",
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          Slider(
            value: distanceKm,
            min: 0.5,
            max: 30.0,
            divisions: 59,
            onChanged: onDistanceChanged,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Number of Routes", style: TextStyle(fontWeight: FontWeight.w600)),
              Text(
                "${targetCount.toInt()}",
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          Slider(
            value: targetCount,
            min: 1,
            max: 40,
            divisions: 39,
            onChanged: onTargetCountChanged,
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: FilledButton.icon(
              onPressed: (isLoading || selectedLocation == null) ? null : onGenerate,
              icon: isLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    )
                  : const Icon(Icons.auto_awesome),
              label: Text(
                isLoading ? "Generating..." : "Generate Routes",
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

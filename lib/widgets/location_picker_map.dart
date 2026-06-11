import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class LocationPickerMap extends StatefulWidget {
  final LatLng initialCenter;
  final LatLng? selectedLocation;
  final bool isLoading;
  final ValueChanged<LatLng> onLocationTapped;
  final VoidCallback onMyLocation;

  const LocationPickerMap({
    super.key,
    required this.initialCenter,
    required this.selectedLocation,
    required this.isLoading,
    required this.onLocationTapped,
    required this.onMyLocation,
  });

  @override
  State<LocationPickerMap> createState() => _LocationPickerMapState();
}

class _LocationPickerMapState extends State<LocationPickerMap> {
  late final MapController _mapController;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: widget.initialCenter,
            initialZoom: 13.0,
            minZoom: 3,
            maxZoom: 19,
            interactionOptions: widget.isLoading
                ? const InteractionOptions(flags: InteractiveFlag.none)
                : const InteractionOptions(flags: InteractiveFlag.all),
            onTap: widget.isLoading
                ? null
                : (tapPosition, point) => widget.onLocationTapped(point),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.mapwalker.app',
            ),
            if (widget.selectedLocation != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: widget.selectedLocation!,
                    width: 40,
                    height: 40,
                    child: const Icon(
                      Icons.location_on,
                      color: Colors.red,
                      size: 40,
                    ),
                  ),
                ],
              ),
          ],
        ),
        Positioned(
          right: 8,
          top: 8,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ZoomButton(Icons.add, () {
                _mapController.move(
                  _mapController.camera.center,
                  (_mapController.camera.zoom + 1).clamp(3, 19),
                );
              }),
              const SizedBox(height: 4),
              _ZoomButton(Icons.remove, () {
                _mapController.move(
                  _mapController.camera.center,
                  (_mapController.camera.zoom - 1).clamp(3, 19),
                );
              }),
              const SizedBox(height: 4),
              _ZoomButton(Icons.my_location, widget.onMyLocation),
            ],
          ),
        ),
      ],
    );
  }
}

class _ZoomButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;

  const _ZoomButton(this.icon, this.onPressed);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      elevation: 2,
      shape: const CircleBorder(),
      color: theme.colorScheme.surface,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          child: Icon(icon, size: 22, color: theme.colorScheme.onSurface),
        ),
      ),
    );
  }
}

import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class RouteCard extends StatelessWidget {
  final dynamic route;
  final int index;
  final VoidCallback? onTap;

  const RouteCard({
    super.key,
    required this.route,
    required this.index,
    this.onTap,
  });

  List<LatLng> _getRoutePoints() {
    final segments = route['segments'] as List?;
    if (segments == null) return [];
    final coords = <LatLng>[];
    for (final seg in segments) {
      for (final pt in seg as List) {
        final lat = (pt as List)[0] as num;
        final lon = pt[1] as num;
        final ll = LatLng(lat.toDouble(), lon.toDouble());
        if (coords.isEmpty || coords.last != ll) {
          coords.add(ll);
        }
      }
    }
    return coords;
  }

  @override
  Widget build(BuildContext context) {
    final routePoints = _getRoutePoints();
    final hasPath = routePoints.length > 1;

    LatLngBounds? paddedBounds;
    late final LatLng center;
    if (hasPath) {
      double minLat = routePoints[0].latitude, maxLat = routePoints[0].latitude;
      double minLon = routePoints[0].longitude, maxLon = routePoints[0].longitude;
      for (final p in routePoints) {
        if (p.latitude < minLat) minLat = p.latitude;
        if (p.latitude > maxLat) maxLat = p.latitude;
        if (p.longitude < minLon) minLon = p.longitude;
        if (p.longitude > maxLon) maxLon = p.longitude;
      }
      final latPad = (maxLat - minLat) * 0.15;
      final lonPad = (maxLon - minLon) * 0.15;
      paddedBounds = LatLngBounds(
        LatLng(minLat - latPad, minLon - lonPad),
        LatLng(maxLat + latPad, maxLon + lonPad),
      );
      center = paddedBounds.center;
    } else {
      center = const LatLng(19.1663, 72.8526);
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12.0),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        "${index + 1}",
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Walk Option ${index + 1}",
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.route, size: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
                            const SizedBox(width: 4),
                            Text(
                              "${route['distance_km'].toStringAsFixed(2)} km",
                              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(width: 10),
                            Icon(Icons.schedule, size: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
                            const SizedBox(width: 4),
                            Text(
                              _formatWalkTime(route['distance_km']),
                              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (route['gmaps_url'] != null)
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.secondaryContainer.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.map,
                        color: Theme.of(context).colorScheme.onSecondaryContainer,
                      ),
                    ),
                ],
              ),
              if (hasPath) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final mapWidth = constraints.maxWidth;
                      final mapHeight = constraints.maxHeight;
                      final widgetSize = mapWidth < mapHeight ? mapWidth : mapHeight;
                      final maxSpan = paddedBounds != null
                          ? (paddedBounds.north - paddedBounds.south) > (paddedBounds.east - paddedBounds.west)
                              ? (paddedBounds.north - paddedBounds.south)
                              : (paddedBounds.east - paddedBounds.west)
                          : 0.0;
                      final zoom = maxSpan > 0
                          ? (log(widgetSize * 360.0 / (maxSpan * 256.0)) / log(2))
                          : 13.0;
                      final size = mapWidth < mapHeight ? mapWidth : mapHeight;
                      return SizedBox(
                        height: size,
                        child: FlutterMap(
                          options: MapOptions(
                            initialCenter: center,
                            initialZoom: zoom.clamp(10, 18),
                            interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                          ),
                          children: [
                            TileLayer(
                              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.mapwalker.app',
                            ),
                            PolylineLayer(
                              polylines: [
                                Polyline(
                                  points: routePoints,
                                  color: Theme.of(context).colorScheme.primary,
                                  strokeWidth: 4,
                                ),
                              ],
                            ),
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: routePoints.first,
                                  width: 24,
                                  height: 24,
                                  child: const Icon(Icons.circle, color: Colors.green, size: 16),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildStatChip(
                    context,
                    Icons.layers_outlined,
                    "Overlap: ${route['overlap_pct'].toStringAsFixed(1)}%",
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatWalkTime(dynamic distanceKm) {
    final km = (distanceKm as num).toDouble();
    final totalMinutes = (km / 5.0 * 60).round();
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    if (hours == 0) return "${minutes}m";
    if (minutes == 0) return "${hours}h";
    return "${hours}h ${minutes}m";
  }

  Widget _buildStatChip(BuildContext context, IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

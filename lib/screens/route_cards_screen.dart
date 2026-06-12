import 'dart:math';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class RouteCardsScreen extends StatefulWidget {
  final List<dynamic> routes;
  final VoidCallback onClose;

  const RouteCardsScreen({
    super.key,
    required this.routes,
    required this.onClose,
  });

  @override
  State<RouteCardsScreen> createState() => _RouteCardsScreenState();
}

class _RouteCardsScreenState extends State<RouteCardsScreen> {
  late final PageController _pageController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _openInMaps(dynamic route) {
    final url = route['gmaps_url'] as String?;
    if (url != null) {
      launchUrl(Uri.parse(url));
    }
  }

  List<LatLng> _getRoutePoints(dynamic route) {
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

  String _formatWalkTime(dynamic distanceKm) {
    final km = (distanceKm as num).toDouble();
    final totalMinutes = (km / 5.0 * 60).round();
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    if (hours == 0) return "${minutes}m";
    if (minutes == 0) return "${hours}h";
    return "${hours}h ${minutes}m";
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onVerticalDragEnd: (details) {
        if (details.primaryVelocity! > 200) {
          widget.onClose();
        }
      },
      child: PageView.builder(
        controller: _pageController,
        scrollDirection: Axis.horizontal,
        itemCount: widget.routes.length,
        onPageChanged: (index) => setState(() => _currentIndex = index),
        itemBuilder: (context, index) => _buildRoutePage(index),
      ),
    );
  }

  Widget _buildRoutePage(int index) {
    final route = widget.routes[index];
    final routePoints = _getRoutePoints(route);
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

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Route ${index + 1} of ${widget.routes.length}",
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                Row(
                  children: [
                    Text(
                      "${route['distance_km'].toStringAsFixed(2)} km",
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(width: 10),
                    Icon(Icons.schedule, size: 16, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 4),
                    Text(
                      _formatWalkTime(route['distance_km']),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.layers_outlined, size: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    "Overlap: ${route['overlap_pct'].toStringAsFixed(1)}%",
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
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
                    return FlutterMap(
                      options: MapOptions(
                        initialCenter: center,
                        initialZoom: zoom.clamp(10, 18),
                        interactionOptions:
                            const InteractionOptions(flags: InteractiveFlag.none),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.mapwalker.app',
                        ),
                        if (hasPath)
                          PolylineLayer(
                            polylines: [
                              Polyline(
                                points: routePoints,
                                color: Theme.of(context).colorScheme.primary,
                                strokeWidth: 5,
                              ),
                            ],
                          ),
                        if (hasPath)
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: routePoints.first,
                                width: 30,
                                height: 30,
                                child: const Icon(
                                  Icons.circle,
                                  color: Colors.green,
                                  size: 20,
                                ),
                              ),
                            ],
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: widget.onClose,
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text("Close"),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _openInMaps(route),
                    icon: const Icon(Icons.map_outlined, size: 18),
                    label: const Text("Open in Maps"),
                    style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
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

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import '../widgets/input_form.dart';
import '../widgets/route_card.dart';

class MapWalkerScreen extends StatefulWidget {
  const MapWalkerScreen({super.key});

  @override
  State<MapWalkerScreen> createState() => _MapWalkerScreenState();
}

class _MapWalkerScreenState extends State<MapWalkerScreen> {
  double _distanceKm = 5.0;
  double _targetCount = 10.0;

  LatLng _mapCenter = const LatLng(19.1663, 72.8526);
  LatLng? _selectedLocation;

  bool _isLoading = false;
  String? _errorMessage;
  List<dynamic> _routes = [];
  Map<String, dynamic>? _generationTimings;
  List<dynamic> _warnings = [];

  Future<void> _generateRoutes() async {
    if (_selectedLocation == null) {
      _showSnackBar("Please tap the map to set a starting point.", isError: true);
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _routes = [];
      _warnings = [];
    });

    try {
      final generateData = await ApiService.generateRoutes(
        lat: _selectedLocation!.latitude,
        lon: _selectedLocation!.longitude,
        distanceKm: _distanceKm,
        targetCount: _targetCount.toInt(),
      );

      setState(() {
        _routes = generateData['routes'] ?? [];
        _warnings = generateData['warnings'] ?? [];
        _generationTimings = generateData['timings'];
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
      _showSnackBar(e.toString(), isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _getCurrentLocation() async {
    try {
      bool enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        _showSnackBar("Location services are disabled.", isError: true);
        return;
      }

      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
        if (perm == LocationPermission.denied) {
          _showSnackBar("Location permission denied.", isError: true);
          return;
        }
      }

      if (perm == LocationPermission.deniedForever) {
        _showSnackBar("Location permission permanently denied. Enable it in settings.", isError: true);
        return;
      }

      Position pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final loc = LatLng(pos.latitude, pos.longitude);
      setState(() {
        _selectedLocation = loc;
        _mapCenter = loc;
      });
    } catch (e) {
      _showSnackBar("Failed to get location: $e", isError: true);
    }
  }

  Future<void> _launchUrl(String? urlString) async {
    if (urlString == null) return;
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url)) {
      _showSnackBar('Could not launch Google Maps', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              floating: true,
              centerTitle: true,
              title: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.directions_walk, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 8),
                  const Text('MapWalker', style: TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
              backgroundColor: Theme.of(context).colorScheme.surface,
              surfaceTintColor: Colors.transparent,
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: InputForm(
                  selectedLocation: _selectedLocation,
                  initialCenter: _mapCenter,
                  distanceKm: _distanceKm,
                  targetCount: _targetCount,
                  isLoading: _isLoading,
                  onDistanceChanged: (val) => setState(() => _distanceKm = val),
                  onTargetCountChanged: (val) => setState(() => _targetCount = val),
                  onGenerate: _generateRoutes,
                  onLocationTapped: (point) {
                    if (_isLoading) return;
                    setState(() => _selectedLocation = point);
                  },
                  onMyLocation: _getCurrentLocation,
                ),
              ),
            ),
            if (_isLoading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text("Exploring graph and calculating routes..."),
                    ],
                  ),
                ),
              )
            else if (_errorMessage != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 48, color: Colors.red),
                        const SizedBox(height: 16),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else if (_routes.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.touch_app_outlined, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(
                        "Tap the map above to select a start point,\nthen hit Generate.",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey, fontSize: 16),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Found ${_routes.length} routes",
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (_generationTimings != null)
                            Chip(
                              label: Text("${_generationTimings!['total_s']?.toStringAsFixed(2) ?? '0'}s"),
                              avatar: const Icon(Icons.timer, size: 16),
                              backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                              side: BorderSide.none,
                            ),
                        ],
                      ),
                      if (_warnings.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(top: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: _warnings
                                .map((w) => Text(
                                      "⚠️ $w",
                                      style: TextStyle(
                                        color: Theme.of(context).colorScheme.onErrorContainer,
                                        fontSize: 13,
                                      ),
                                    ))
                                .toList(),
                          ),
                        ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final route = _routes[index];
                      return RouteCard(
                        route: route,
                        index: index,
                        onTap: route['gmaps_url'] != null
                            ? () => _launchUrl(route['gmaps_url'])
                            : null,
                      );
                    },
                    childCount: _routes.length,
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ]
          ],
        ),
      ),
    );
  }
}

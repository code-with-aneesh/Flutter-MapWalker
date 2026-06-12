import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../widgets/input_form.dart';
import 'route_cards_screen.dart';

class MapWalkerScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;

  const MapWalkerScreen({super.key, required this.onToggleTheme});

  @override
  State<MapWalkerScreen> createState() => _MapWalkerScreenState();
}

class _MapWalkerScreenState extends State<MapWalkerScreen> {
  static const String _routesKey = 'last_generated_routes';
  static const String _savedLatKey = 'last_lat';
  static const String _savedLonKey = 'last_lon';

  double _distanceKm = 5.0;
  double _targetCount = 10.0;

  LatLng _mapCenter = const LatLng(19.1663, 72.8526);
  LatLng? _selectedLocation;

  bool _isLoading = false;
  bool _showCardsOverlay = false;
  String? _errorMessage;
  List<dynamic> _routes = [];

  @override
  void initState() {
    super.initState();
    _loadSavedState();
  }

  Future<void> _loadSavedState() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_routesKey);
    final lat = prefs.getDouble(_savedLatKey);
    final lon = prefs.getDouble(_savedLonKey);
    setState(() {
      if (saved != null) _routes = jsonDecode(saved);
      if (lat != null && lon != null) {
        final loc = LatLng(lat, lon);
        _mapCenter = loc;
        _selectedLocation = loc;
      }
    });
  }

  Future<void> _saveLocation(LatLng loc) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_savedLatKey, loc.latitude);
    await prefs.setDouble(_savedLonKey, loc.longitude);
  }

  Future<void> _saveRoutes(List<dynamic> routes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_routesKey, jsonEncode(routes));
  }

  Future<void> _generateRoutes() async {
    if (_selectedLocation == null) {
      _showSnackBar("Please tap the map to set a starting point.", isError: true);
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _routes = [];
    });

    try {
      final generateData = await ApiService.generateRoutes(
        lat: _selectedLocation!.latitude,
        lon: _selectedLocation!.longitude,
        distanceKm: _distanceKm,
        targetCount: _targetCount.toInt(),
      );

      final routes = generateData['routes'] ?? [];

      setState(() {
        _routes = routes;
        _isLoading = false;
      });

      if (routes.isNotEmpty) {
        _saveRoutes(routes);
        _saveLocation(_selectedLocation!);
      }

      if (routes.isNotEmpty) {
        setState(() => _showCardsOverlay = true);
      }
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

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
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
                  actions: [
                    IconButton(
                      icon: Icon(
                        Theme.of(context).brightness == Brightness.dark
                            ? Icons.light_mode
                            : Icons.dark_mode,
                      ),
                      onPressed: widget.onToggleTheme,
                    ),
                  ],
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
                else
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: GestureDetector(
                      onVerticalDragEnd: (details) {
                        if (details.primaryVelocity! < -200 && _routes.isNotEmpty) {
                          setState(() => _showCardsOverlay = true);
                        }
                      },
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _routes.isNotEmpty ? Icons.arrow_upward : Icons.touch_app_outlined,
                              size: 64,
                              color: _routes.isNotEmpty ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _routes.isNotEmpty
                                  ? "Swipe up to browse ${_routes.length} routes"
                                  : "Tap the map above to select a start point,\nthen hit Generate.",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _routes.isNotEmpty ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurfaceVariant,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (_showCardsOverlay)
          PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) setState(() => _showCardsOverlay = false);
            },
            child: Stack(
              children: [
                GestureDetector(
                  onTap: () => setState(() => _showCardsOverlay = false),
                  child: Container(color: Colors.black.withOpacity(0.65)),
                ),
                Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      height: MediaQuery.of(context).size.height * 0.85,
                      width: MediaQuery.of(context).size.width * 0.92,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: RouteCardsScreen(
                        routes: _routes,
                        onClose: () => setState(() => _showCardsOverlay = false),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

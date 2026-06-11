# MapWalker

A Flutter app that generates diverse round-trip walking routes using OpenStreetMap data and a Python/FastAPI backend.

## Features

- Pick a start point on the map or use your current location
- Choose target distance and number of routes
- Generates unique, non-overlapping walking routes via a smart waypoint algorithm
- Each route card shows a mini-map preview with the path overlaid
- Tap a route to open it in Google Maps for navigation

## How it works

The Flutter app calls a FastAPI backend (hosted on Render) that:
1. Fetches the OSM walking graph via `osmnx`
2. Finds waypoints at optimal distances and headings
3. Builds out-and-back routes using NetworkX shortest path with return-path penalization
4. Ensures diversity between routes
5. Returns route geometry and Google Maps deep links

## Tech Stack

**Frontend:** Flutter, flutter_map, latlong2, geolocator, url_launcher

**Backend:** Python, FastAPI, osmnx, NetworkX, SciPy, Shapely, GeoPy

## Project Structure

```
lib/
├── main.dart                      # Entry point
├── screens/
│   └── map_screen.dart            # Main screen with state/logic
├── services/
│   └── api_service.dart           # API client for backend
└── widgets/
    ├── input_form.dart            # Start point picker + sliders
    ├── location_picker_map.dart   # Interactive map widget
    └── route_card.dart            # Route result card with mini-map
```

## Getting Started

```bash
flutter pub get
flutter run
```

## License

MIT

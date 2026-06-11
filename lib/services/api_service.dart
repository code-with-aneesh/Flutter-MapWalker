import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String apiUrl = "https://map-walker-8uce.onrender.com/api";

  static Future<Map<String, dynamic>> generateRoutes({
    required double lat,
    required double lon,
    required double distanceKm,
    required int targetCount,
  }) async {
    final generateRes = await http.post(
      Uri.parse('$apiUrl/routes/generate'),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "lat": lat,
        "lon": lon,
        "distance_km": distanceKm,
        "target_count": targetCount,
        "no_go_areas": [],
        "advanced": {
          "route_budget": 80,
          "min_diff_pct": 45.0,
          "return_penalty": 12.0,
          "overlap_weight": 0.35,
          "base_tolerance_ratio": 0.20,
          "max_self_overlap_pct": 80.0,
          "max_gap_ratio": 0.35,
        },
      }),
    );

    if (generateRes.statusCode != 200) {
      throw Exception("Failed to generate routes: ${generateRes.body}");
    }

    return jsonDecode(generateRes.body) as Map<String, dynamic>;
  }
}

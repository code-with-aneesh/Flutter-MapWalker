import 'package:flutter/material.dart';
import 'screens/map_screen.dart';

void main() {
  runApp(const MapWalkerApp());
}

class MapWalkerApp extends StatelessWidget {
  const MapWalkerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MapWalker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        cardTheme: CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: Colors.grey.withOpacity(0.2), width: 1),
          ),
        ),
      ),
      home: const MapWalkerScreen(),
    );
  }
}

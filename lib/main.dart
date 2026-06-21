import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'route_observer.dart';
import 'screens/splash_screen.dart';
import 'services/parking_background_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://jjgtdimfjjigzrbzwrch.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImpqZ3RkaW1mamppZ3pyYnp3cmNoIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzY1MDcwNTQsImV4cCI6MjA5MjA4MzA1NH0.Kmv2SkQA-d57DGhHlkVO42aKZzzC-afygwdSAhzMv2I',
  );

  // Inisialisasi background service & notification channel
  await ParkingBackgroundService.initialize();

  runApp(const ParkEasyApp());
}

final supabase = Supabase.instance.client;

class ParkEasyApp extends StatelessWidget {
  const ParkEasyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ParkEasy',
      debugShowCheckedModeBanner: false,
      navigatorObservers: [parkEasyRouteObserver],
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF10141A),
        fontFamily: 'Inter',
      ),
      home: const SplashScreen(),
    );
  }
}

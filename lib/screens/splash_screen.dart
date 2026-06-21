import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/supabase_service.dart';
import '../models/registered_vehicle.dart';
import 'home_screen.dart';
import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    // Minimum duration for splash screen to show
    final minSplashDuration = Future.delayed(const Duration(seconds: 2));

    try {
      final session = Supabase.instance.client.auth.currentSession;
      
      if (session == null) {
        await minSplashDuration;
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        );
        return;
      }

      final userId = session.user.id;
      final svc = SupabaseService.instance;

      // Run both data fetching and splash delay concurrently
      final results = await Future.wait([
        svc.fetchUserProfile(userId),
        svc.fetchUserVehicles(userId),
        svc.fetchWalletBalance(userId),
        minSplashDuration, // Ensure it takes at least 2 seconds
      ]);

      if (!mounted) return;

      final profile = results[0] as Map<String, dynamic>;
      final vehicles = results[1] as List<RegisteredVehicle>;
      final balance = results[2] as double;
      final isFrozen = _toBool(profile['is_frozen']);

      if (isFrozen) {
        await SupabaseService.instance.signOut();
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        );
        return;
      }

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => HomeScreen(
            userId: userId,
            userName: (profile['full_name'] as String?)?.isNotEmpty == true
                ? profile['full_name'] as String
                : 'User',
            avatarUrl: profile['avatar_url'] as String?,
            vehicles: vehicles,
            activeVehicleIndex: 0,
            initialBalance: balance,
          ),
        ),
      );
    } catch (_) {
      await Supabase.instance.client.auth.signOut();
      await minSplashDuration; // In case error happened too fast
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  bool _toBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      return normalized == 'true' || normalized == '1' || normalized == 'yes';
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF10141A),
      body: Stack(
        children: [
          Center(
            child: ClipOval(
              child: Image.asset(
                'assets/image/Logo.png',
                width: 140,
                height: 140,
                fit: BoxFit.cover,
              ),
            ),
          ),
          const Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.only(bottom: 50.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'from',
                    style: TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'ParkEasy',
                    style: TextStyle(
                      color: Color(0xFF00D4FF),
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

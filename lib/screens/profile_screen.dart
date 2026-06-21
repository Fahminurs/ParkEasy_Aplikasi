import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/registered_vehicle.dart';
import '../services/supabase_service.dart';
import '../widgets/park_easy_bottom_nav.dart';
import '../widgets/profile_skeleton.dart';
import 'edit_profile_screen.dart';
import 'login_screen.dart';
import 'parking_history_screen.dart';
import 'parking_slots_screen.dart';
import 'vehicles_screen.dart';
import 'change_password_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.userName,
    required this.email,
    required this.phone,
    required this.vehicles,
  });

  final String userName;
  final String email;
  final String phone;

  final List<RegisteredVehicle> vehicles;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const String _defaultAvatarAssetPath =
      'assets/image/Foto Profil/user.png';
  static const String _defaultAvatarNetworkUrl =
      'https://res.cloudinary.com/dn5ct5xcf/image/upload/q_auto/f_auto/v1776532560/user_jhobmb.png';
  late List<RegisteredVehicle> _vehicles;
  String? _avatarUrl;
  late String _userName;
  late String _email;
  late String _phone;
  bool _isLoadingProfile = true;

  @override
  void initState() {
    super.initState();
    _vehicles = List<RegisteredVehicle>.from(widget.vehicles);
    _userName = widget.userName;
    _email = widget.email;
    _phone = widget.phone;

    _loadProfileData();
  }

  @override
  void dispose() {
    super.dispose();
  }

  String _formatPhone(String? countryCode, String? phone) {
    final cc = (countryCode ?? '').trim();
    final pn = (phone ?? '').trim();
    if (cc.isEmpty && pn.isEmpty) return '-';
    if (pn.isEmpty) return cc;
    if (cc.isEmpty) return pn;
    return '$cc $pn';
  }

  Future<void> _loadProfileData() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) {
      if (!mounted) return;
      setState(() => _isLoadingProfile = false);
      return;
    }

    try {
      final profile = await SupabaseService.instance.fetchUserProfile(userId);
      final vehicles = await SupabaseService.instance.fetchUserVehicles(userId);

      final avatarUrl = (profile['avatar_url'] as String?)?.trim();
      final fullName = (profile['full_name'] as String?)?.trim();
      final email = (profile['email'] as String?)?.trim();
      final countryCode = profile['country_code'] as String?;
      final phone = profile['phone'] as String?;

      if (!mounted) return;
      setState(() {
        _avatarUrl = (avatarUrl?.isNotEmpty ?? false) ? avatarUrl : null;
        _userName =
            (fullName?.isNotEmpty ?? false) ? fullName! : widget.userName;
        _email = (email?.isNotEmpty ?? false) ? email! : widget.email;
        _phone = _formatPhone(countryCode, phone);
        _vehicles = vehicles;
        _isLoadingProfile = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingProfile = false);
    }
  }

  Future<void> _handleLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1C2026),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Keluar',
          style: TextStyle(
            color: Color(0xFFDFE2EB),
            fontWeight: FontWeight.w800,
          ),
        ),
        content: const Text(
          'Apakah Anda yakin ingin keluar dari akun?',
          style: TextStyle(color: Color(0xFFBBC9CF)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'Batal',
              style: TextStyle(color: Color(0xFF859398)),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Keluar',
              style: TextStyle(
                color: Color(0xFFFFB4AB),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await SupabaseService.instance.signOut();

    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFF0A0E14);
    const onSurface = Color(0xFFDFE2EB);
    const onSurfaceVariant = Color(0xFFBBC9CF);
    const primaryContainer = Color(0xFF00D4FF);

    return Scaffold(
      backgroundColor: background,
      body: Stack(
        children: [
          SafeArea(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              child: _isLoadingProfile
                  ? ListView(
                      key: const ValueKey('skeleton'),
                      padding: const EdgeInsets.fromLTRB(20, 72, 20, 96),
                      physics: const NeverScrollableScrollPhysics(),
                      children: const [ProfileSkeleton()],
                    )
                  : ListView(
                      key: const ValueKey('content'),
                      padding: const EdgeInsets.fromLTRB(20, 72, 20, 96),
                      physics: const BouncingScrollPhysics(),
                      children: [
                        const SizedBox(height: 16),
                        _buildProfileHero(
                          userName: _userName,
                          email: _email,
                          phone: _phone,
                          avatarUrl: _avatarUrl,
                          primaryContainer: primaryContainer,
                          background: background,
                          onSurface: onSurface,
                          onSurfaceVariant: onSurfaceVariant,
                        ),
                        const SizedBox(height: 32),
                        _buildStatsCard(
                          registeredVehiclesCount: _vehicles.length,
                          isLoading: false,
                        ),
                        const SizedBox(height: 32),
                        _buildMenuList(
                          onEdit: () {
                            Navigator.of(context)
                                .push(
                                  MaterialPageRoute(
                                    builder: (_) => EditProfileScreen(
                                      userName: _userName,
                                      email: _email,
                                      phone: _phone,
                                      avatarUrl: _avatarUrl,
                                    ),
                                  ),
                                )
                                .then((_) {
                                  if (mounted) _loadProfileData();
                                });
                          },
                          onChangePassword: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const ChangePasswordScreen(),
                              ),
                            );
                          },
                          onLogout: () => _handleLogout(context),
                        ),
                      ],
                    ),
            ),
          ),
          _buildTopBar(context: context),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: ParkEasyBottomNav(
              currentIndex: 3,
              onTap: (index) {
                if (index == 0) {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                  return;
                }
                if (index == 1) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ParkingHistoryScreen(),
                    ),
                  );
                  return;
                }
                if (index == 2) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ParkingSlotsScreen(),
                    ),
                  );
                  return;
                }
                if (index == 3) return;
              },
            ),
          ),
        ],
      ),
    );
  }

  // ─── Top Bar ────────────────────────────────────────────────────────────────

  Widget _buildTopBar({required BuildContext context}) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 16, bottom: 16, left: 20, right: 20),
            decoration: BoxDecoration(
              color: const Color(0xFF0A0E14).withValues(alpha: 0.7),
              border: Border(
                bottom: BorderSide(color: Colors.white.withValues(alpha: 0.05), width: 1.0),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SizedBox(width: 48), // Spacer
                const Expanded(
                  child: Center(
                    child: Text(
                      'Profil',
                      style: TextStyle(
                        color: Color(0xFFDFE2EB),
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 48), // Spacer for balance
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── Profile Hero ─────────────────────────────────────────────────────────────

  Widget _buildProfileHero({
    required String userName,
    required String email,
    required String phone,
    required String? avatarUrl,
    required Color primaryContainer,
    required Color background,
    required Color onSurface,
    required Color onSurfaceVariant,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Stack(
          alignment: Alignment.bottomRight,
          children: [
            Container(
              width: 128,
              height: 128,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF00D4FF).withValues(alpha: 0.6),
                    const Color(0xFF8A2BE2).withValues(alpha: 0.6),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color.fromARGB(255, 255, 0, 0).withValues(alpha: 0.2),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Container(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF0A0E14),
                ),
                child: ClipOval(
                  child: _buildAvatarImage(avatarUrl),
                ),
              ),
            ),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color.fromARGB(255, 255, 0, 0),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF0A0E14), width: 4),
              ),
              child: const Icon(
                Icons.verified_rounded,
                color: Color(0xFF0A0E14),
                size: 18,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          userName,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xFFDFE2EB),
            fontSize: 26,
            fontWeight: FontWeight.w900,
            shadows: [
              Shadow(
                color: Color(0xFF00D4FF),
                blurRadius: 10,
              )
            ],
          ),
        ),
        const SizedBox(height: 8),
        Column(
          children: [
            Text(
              email,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: const Color(0xFFDFE2EB).withValues(alpha: 0.7),
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF00D4FF).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: const Color(0xFF00D4FF).withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                phone,
                style: const TextStyle(
                  color: Color(0xFF00D4FF),
                  fontFamily: 'JetBrains Mono',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAvatarImage(String? avatarUrl) {
    final url = avatarUrl?.trim();
    if (url == null || url.isEmpty || url == _defaultAvatarAssetPath || url == _defaultAvatarNetworkUrl) {
      return const Icon(
        Icons.person,
        color: Color(0xFFDFE2EB),
        size: 64,
      );
    }

    if (url.startsWith('http')) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(
          Icons.person,
          color: Color(0xFFDFE2EB),
          size: 64,
        ),
      );
    }

    if (url.startsWith('assets/')) {
      return Image.asset(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(
          Icons.person,
          color: Color(0xFFDFE2EB),
          size: 64,
        ),
      );
    }

    return const Icon(
      Icons.person,
      color: Color(0xFFDFE2EB),
      size: 64,
    );
  }

  // ─── Stats Card ─────────────────────────────────────────────────────────────

  Widget _buildStatsCard({
    required int registeredVehiclesCount,
    required bool isLoading,
  }) {
    return InkWell(
      onTap: () async {
        final updated = await Navigator.of(context)
            .push<List<RegisteredVehicle>>(
              MaterialPageRoute(
                builder: (_) => VehiclesScreen(vehicles: List.of(_vehicles)),
              ),
            );

        if (!mounted) return;
        if (updated == null) return;
        setState(() => _vehicles = updated);
      },
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF161B22).withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF8A2BE2).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF8A2BE2).withValues(alpha: 0.3)),
              ),
              child: const Icon(
                Icons.directions_car_rounded,
                color: Color(0xFFCaaaf9),
                size: 32,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isLoading
                        ? 'Memuat kendaraan...'
                        : '$registeredVehiclesCount Kendaraan',
                    style: TextStyle(
                      color: const Color(0xFFDFE2EB),
                      fontFamily: 'SpaceGrotesk',
                      fontSize: isLoading ? 16 : 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00D4FF).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFF00D4FF).withValues(alpha: 0.3)),
                    ),
                    child: const Text(
                      'TERDAFTAR',
                      style: TextStyle(
                        color: Color(0xFF00D4FF),
                        fontFamily: 'JetBrains Mono',
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: const Color(0xFFDFE2EB).withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Menu List ──────────────────────────────────────────────────────────────

  Widget _buildMenuList({
    required VoidCallback onEdit,
    required VoidCallback onChangePassword,
    required VoidCallback onLogout,
  }) {
    Widget menuButton({
      required IconData icon,
      required String text,
      required Color iconColor,
      required VoidCallback onTap,
      Color? textColor,
    }) {
      return InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    color: textColor ?? const Color(0xFFDFE2EB),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: const Color(0xFFDFE2EB).withValues(alpha: 0.3),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF161B22).withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
          ),
          child: Column(
            children: [
              menuButton(
                icon: Icons.edit_square,
                text: 'Edit Profil',
                iconColor: const Color(0xFF00D4FF),
                onTap: onEdit,
              ),
              Divider(
                color: Colors.white.withValues(alpha: 0.05),
                height: 1,
                indent: 16,
                endIndent: 16,
              ),
              menuButton(
                icon: Icons.lock_reset_rounded,
                text: 'Ubah Password',
                iconColor: const Color(0xFF00D4FF),
                onTap: onChangePassword,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF161B22).withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
          ),
          child: menuButton(
            icon: Icons.logout_rounded,
            text: 'Keluar',
            iconColor: const Color(0xFFFFB4AB),
            textColor: const Color(0xFFFFB4AB),
            onTap: onLogout,
          ),
        ),
      ],
    );
  }
}

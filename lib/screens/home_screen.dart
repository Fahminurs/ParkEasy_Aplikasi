import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/parking_session.dart';
import '../models/registered_vehicle.dart';
import '../route_observer.dart';
import '../services/supabase_service.dart';
import '../services/parking_background_service.dart';
import '../widgets/park_easy_bottom_nav.dart';
import '../widgets/skeleton_box.dart';
import 'parking_session_detail_screen.dart';
import 'change_vehicle_screen.dart';
import 'parking_history_screen.dart';
import 'parking_slots_screen.dart';
import 'profile_screen.dart';
import 'top_up_screen.dart';
import '../widgets/live_duration_text.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.userId,
    required this.userName,
    required this.vehicles,
    this.avatarUrl,
    this.activeVehicleIndex = 0,
    this.initialBalance = 0.0,
  });

  final String userId;
  final String userName;
  final String? avatarUrl;
  final List<RegisteredVehicle> vehicles;
  final int activeVehicleIndex;
  final double initialBalance;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with RouteAware {
  static const _prefKeyActiveVehicleId = 'active_vehicle_id';

  late int _activeVehicleIndex;
  late List<RegisteredVehicle> _vehicles;

  // Data state
  double? _balance;      // null = sedang loading
  ParkingSession? _activeSession;
  String? _avatarUrl;
  bool _isLoadingData = true;
  bool _routeSubscribed = false;
  late String _userName;

  Timer? _liveBillTimer;
  SharedPreferences? _prefs;

  // ─── Realtime channels ───────────────────────────────────────────────
  RealtimeChannel? _walletChannel;
  RealtimeChannel? _sessionChannel;

  @override
  void initState() {
    super.initState();
    _vehicles = List<RegisteredVehicle>.from(widget.vehicles);
    _activeVehicleIndex = widget.activeVehicleIndex;
    _avatarUrl = widget.avatarUrl;
    _userName = widget.userName;
    _balance = null;

    _restoreSavedVehicle();
    _beginHomeSkeleton(refreshBalance: true);
    _setupRealtimeSubscriptions();

    ParkingBackgroundService.requestNotificationPermission();
  }

  Future<void> _restoreSavedVehicle() async {
    _prefs = await SharedPreferences.getInstance();
    final savedId = _prefs!.getString(_prefKeyActiveVehicleId);
    if (savedId == null || _vehicles.isEmpty) return;
    final idx = _vehicles.indexWhere((v) => v.id == savedId);
    if (idx != -1 && idx != _activeVehicleIndex && mounted) {
      setState(() {
        _activeVehicleIndex = idx;
        _invalidateSessionIfVehicleMismatch();
      });
      _refreshActiveSessionOnly();
    }
  }

  void _saveActiveVehicle() {
    if (_vehicles.isEmpty) return;
    _prefs?.setString(
      _prefKeyActiveVehicleId,
      _vehicles[_activeVehicleIndex].id,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeSubscribed) return;
    final route = ModalRoute.of(context);
    if (route is PageRoute) {
      parkEasyRouteObserver.subscribe(this, route);
      _routeSubscribed = true;
    }
  }

  // ─── Realtime Setup ──────────────────────────────────────────────────

  void _setupRealtimeSubscriptions() {
    // Langganan perubahan saldo wallet user ini
    _walletChannel = Supabase.instance.client
        .channel('home:wallet:${widget.userId}')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'wallets',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: widget.userId,
          ),
          callback: (payload) {
            if (!mounted) return;
            final newBalance = double.tryParse(
              payload.newRecord['balance']?.toString() ?? '',
            );
            if (newBalance != null) {
              setState(() => _balance = newBalance);
            }
          },
        )
        .subscribe();

    // Langganan perubahan sesi parkir user ini
    _sessionChannel = Supabase.instance.client
        .channel('home:sessions:${widget.userId}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'parking_sessions',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: widget.userId,
          ),
          callback: (payload) {
            if (!mounted) return;
            // Refresh sesi aktif saat ada perubahan apapun
            _refreshActiveSessionOnly();
          },
        )
        .subscribe();
  }

  /// Skeleton saat pertama buka beranda atau saat kembali dari tab lain (route di-pop).
  void _beginHomeSkeleton({bool refreshBalance = true}) {
    setState(() => _isLoadingData = true);
    if (refreshBalance) {
      _refreshHomeData();
    }
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _isLoadingData = false);
    });
  }

  @override
  void didPopNext() {
    _beginHomeSkeleton(refreshBalance: true);
  }

  Future<void> _refreshHomeData() async {
    final vehicle = _vehicles.isEmpty ? null : _vehicles[_activeVehicleIndex];
    final sessionFuture =
        (vehicle != null && vehicle.id.isNotEmpty)
            ? SupabaseService.instance.fetchActiveSessionForVehicle(
                widget.userId,
                vehicle.id,
              )
            : Future<ParkingSession?>.value(null);

    Future<T?> safe<T>(Future<T> future) async {
      try {
        return await future;
      } catch (_) {
        return null;
      }
    }

    final results = await Future.wait<dynamic>([
      safe(SupabaseService.instance.fetchWalletBalance(widget.userId)),
      safe(sessionFuture),
      safe(SupabaseService.instance.fetchUserProfile(widget.userId)),
      safe(SupabaseService.instance.fetchUserVehicles(widget.userId)),
    ]);
    if (!mounted) return;

    final balance = results[0] as double?;
    final session = results[1] as ParkingSession?;
    final profile = results[2] as Map<String, dynamic>?;
    final fetchedVehicles = results[3] as List<RegisteredVehicle>?;

    setState(() {
      if (balance != null) _balance = balance;
      _activeSession = session;

      if (profile != null) {
        final fullName = (profile['full_name'] as String?)?.trim();
        final avatarUrl = (profile['avatar_url'] as String?)?.trim();
        if (fullName != null && fullName.isNotEmpty) {
          _userName = fullName;
        }
        _avatarUrl = (avatarUrl?.isNotEmpty ?? false) ? avatarUrl : null;
      }

      if (fetchedVehicles != null) {
        _vehicles = fetchedVehicles;
        if (_vehicles.isEmpty) {
          _activeVehicleIndex = 0;
        } else {
          final savedId = _vehicles.length > _activeVehicleIndex
              ? _vehicles[_activeVehicleIndex].id
              : null;
          final storedId = _prefs?.getString(_prefKeyActiveVehicleId) ?? savedId;
          if (storedId != null) {
            final idx = _vehicles.indexWhere((v) => v.id == storedId);
            _activeVehicleIndex = idx != -1 ? idx : 0;
          } else if (_activeVehicleIndex >= _vehicles.length) {
            _activeVehicleIndex = _vehicles.length - 1;
          }
        }
      }
      _invalidateSessionIfVehicleMismatch();
      _updateLiveTimer();
    });
  }

  /// Setelah ganti kendaraan aktif — hanya refresh booking (saldo biasanya sama).
  Future<void> _refreshActiveSessionOnly() async {
    final vehicle = _vehicles.isEmpty ? null : _vehicles[_activeVehicleIndex];
    if (vehicle == null || vehicle.id.isEmpty) {
      if (mounted) setState(() => _activeSession = null);
      return;
    }
    try {
      final b = await SupabaseService.instance.fetchActiveSessionForVehicle(
        widget.userId,
        vehicle.id,
      );
      if (mounted) {
        setState(() => _activeSession = b);
        _updateLiveTimer();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _activeSession = null);
        _updateLiveTimer();
      }
    }
  }

  Future<void> _openProfile() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          userName: _userName,
          email: 'ahmad.satria@digital.com',
          phone: '+62 81234567890',
          vehicles: _vehicles,
        ),
      ),
    );
  }

  /// Booking di state harus selalu untuk kendaraan aktif saat ini.
  void _invalidateSessionIfVehicleMismatch() {
    final v = _vehicles.isEmpty ? null : _vehicles[_activeVehicleIndex];
    if (v == null ||
        v.id.isEmpty ||
        (_activeSession != null && _activeSession!.vehicleId != v.id)) {
      _activeSession = null;
      _updateLiveTimer();
    }
  }

  void _updateLiveTimer() {
    _liveBillTimer?.cancel();

    final session = _activeSession;
    final entryTime = session?.entryTime;
    final isActive =
        session != null && session.isParkedActive && entryTime != null;

    if (isActive) {
      // Mulai notifikasi background
      ParkingBackgroundService.startParkingTimer(
        entryTime: entryTime,
        pricePerHour: session.pricePerHour,
      );
      // Timer per menit untuk rebuild UI
      _liveBillTimer = Timer.periodic(const Duration(minutes: 1), (_) {
        if (mounted) setState(() {});
      });
    } else {
      // Tidak ada sesi aktif → hentikan notifikasi background
      ParkingBackgroundService.stopParkingTimer();
    }
  }

  @override
  void dispose() {
    if (_routeSubscribed) {
      parkEasyRouteObserver.unsubscribe(this);
    }
    _walletChannel?.unsubscribe();
    _sessionChannel?.unsubscribe();
    _liveBillTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeVehicle = _vehicles.isEmpty ? null : _vehicles[_activeVehicleIndex];

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E14),
      body: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(
                top: 72,
                bottom: 96,
                left: 20,
                right: 20,
              ),
              child: _isLoadingData
                  ? const HomeScreenSkeleton()
                  : ListView(
                      physics: const BouncingScrollPhysics(),
                      children: [
                        _buildGreeting(),
                        const SizedBox(height: 32),
                        _buildBalanceCard(),
                        const SizedBox(height: 32),
                        _buildActiveVehicleSection(activeVehicle),
                        const SizedBox(height: 32),
                        _buildLiveBillingCard(),
                      ],
                    ),
            ),
          ),
          _buildTopBar(),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: ParkEasyBottomNav(
              currentIndex: 0,
              onTap: (index) {
                if (index == 0) return;
                if (index == 1) {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ParkingHistoryScreen()),
                  );
                  return;
                }
                if (index == 2) {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ParkingSlotsScreen()),
                  );
                  return;
                }
                if (index == 3) {
                  _openProfile();
                  return;
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  // ─── Top Bar ────────────────────────────────────────────────────────────────

  Widget _buildTopBar() {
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
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Container(
                      height: 40,
                      width: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFF00D4FF).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF00D4FF).withValues(alpha: 0.3)),
                      ),
                      child: const Icon(Icons.grid_view_rounded, color: Color(0xFF00D4FF)),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'ParkEasy',
                      style: TextStyle(
                        color: Color(0xFFDFE2EB),
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ],
                ),
                GestureDetector(
                  onTap: _openProfile,
                  child: _buildAvatarWidget(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarWidget() {
    final url = _avatarUrl;

    if (url == null || url.isEmpty || url == 'assets/image/Foto Profil/user.png' || url == 'https://res.cloudinary.com/dn5ct5xcf/image/upload/q_auto/f_auto/v1776532560/user_jhobmb.png') {
      return const CircleAvatar(
        radius: 20,
        backgroundColor: Color(0xFF31353C),
        child: Icon(Icons.person, color: Color(0xFFDFE2EB), size: 22),
      );
    }

    final isAsset = url.startsWith('assets/');
    final isNetwork = url.startsWith('http://') || url.startsWith('https://');

    if (isNetwork) {
      return CircleAvatar(
        radius: 20,
        backgroundColor: const Color(0xFF31353C),
        child: ClipOval(
          child: Image.network(
            url,
            width: 40,
            height: 40,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const Icon(
              Icons.person,
              color: Color(0xFFDFE2EB),
              size: 22,
            ),
          ),
        ),
      );
    }

    if (isAsset) {
      return CircleAvatar(
        radius: 20,
        backgroundColor: const Color(0xFF31353C),
        backgroundImage: AssetImage(url),
      );
    }

    return const CircleAvatar(
      radius: 20,
      backgroundColor: Color(0xFF31353C),
      child: Icon(Icons.person, color: Color(0xFFDFE2EB), size: 22),
    );
  }

  // ─── Greeting ────────────────────────────────────────────────────────────────

  Widget _buildGreeting() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const SizedBox(height: 10),
            const Text(
              'Halo, ',
              style: TextStyle(
                color: Color(0xFFDFE2EB),
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
            Text(
              _userName,
              style: const TextStyle(
                color: Color(0xFF00D4FF),
                fontSize: 28,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
                shadows: [
                  Shadow(
                    color: Color(0xFF00D4FF),
                    blurRadius: 10,
                  )
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Siap mengamankan tempat Anda hari ini?',
          style: TextStyle(
            color: const Color(0xFFDFE2EB).withValues(alpha: 0.7),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // ─── Balance Card ─────────────────────────────────────────────────────────────

  Widget _buildBalanceCard() {
    final balance = _balance ?? 0.0;
    final balanceText = 'Rp ${_formatRupiah(balance.toInt())}';

    return Container(
      width: double.infinity,
      height: 200,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF00D4FF).withValues(alpha: 0.15),
            const Color(0xFF8A2BE2).withValues(alpha: 0.15),
            const Color(0xFF0A0E14).withValues(alpha: 0.8),
          ],
        ),
        border: Border.all(
          color: const Color(0xFF00D4FF).withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00D4FF).withValues(alpha: 0.1),
            blurRadius: 20,
            spreadRadius: 2,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.account_balance_wallet_rounded,
                    color: const Color(0xFF00D4FF).withValues(alpha: 0.8),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'TOTAL SALDO',
                    style: TextStyle(
                      color: const Color(0xFF00D4FF).withValues(alpha: 0.8),
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      letterSpacing: 2.0,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _balance == null
                  ? _SkeletonBox(width: 160, height: 44, radius: 8)
                  : Text(
                      balanceText,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 38,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                        shadows: [
                          Shadow(
                            color: Colors.black54,
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
              const Spacer(),
              Row(
                children: [
                  SizedBox(
                    width: 160,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const TopUpScreen(),
                          ),
                        );
                        _refreshHomeData();
                      },
                      icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
                      label: const Text(
                        'Isi Saldo',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00D4FF),
                        foregroundColor: const Color(0xFF0A0E14),
                        elevation: 8,
                        shadowColor: const Color(0xFF00D4FF).withValues(alpha: 0.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          Positioned(
            right: -20,
            bottom: -20,
            child: Icon(
              Icons.account_balance_wallet_rounded,
              color: const Color(0xFF8A2BE2).withValues(alpha: 0.1),
              size: 140,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Active Vehicle ───────────────────────────────────────────────────────────

  Widget _buildActiveVehicleSection(RegisteredVehicle? activeVehicle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'KENDARAAN AKTIF',
              style: TextStyle(
                color: const Color(0xFFDFE2EB).withValues(alpha: 0.6),
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.6,
              ),
            ),
            GestureDetector(
              onTap: _vehicles.isEmpty
                  ? null
                  : () async {
                      final result = await Navigator.of(context).push<int?>(
                        MaterialPageRoute(
                          builder: (_) => ChangeVehicleScreen(
                            vehicles: _vehicles,
                            activeVehicleIndex: _activeVehicleIndex,
                          ),
                        ),
                      );
                      if (!mounted) return;
                      if (result != null) {
                        setState(() {
                          _activeVehicleIndex = result;
                          _invalidateSessionIfVehicleMismatch();
                        });
                        _saveActiveVehicle();
                        await _refreshActiveSessionOnly();
                      }
                    },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF00D4FF).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF00D4FF).withValues(alpha: 0.3)),
                ),
                child: Text(
                  'Ganti Kendaraan',
                  style: TextStyle(
                    color: _vehicles.isEmpty
                        ? const Color(0xFFBBC9CF).withValues(alpha: 0.5)
                        : const Color(0xFF00D4FF),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (activeVehicle == null)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF161B22).withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
            ),
            child: const Text(
              'Belum ada kendaraan terdaftar.\nSilakan ke Profil -> Kendaraan untuk menambahkan.',
              style: TextStyle(color: Color(0xFFBBC9CF), height: 1.5),
            ),
          )
        else
          Container(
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
                        activeVehicle.name,
                        style: const TextStyle(
                          color: Color(0xFFDFE2EB),
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDFE2EB),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          activeVehicle.plate,
                          style: const TextStyle(
                            color: Color(0xFF0A0E14),
                            fontFamily: 'JetBrains Mono',
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        activeVehicle.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: const Color(0xFFDFE2EB).withValues(alpha: 0.6),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // ─── Live Billing Card ──────────────────────────────────────────────────────────

  Widget _buildLiveBillingCard() {
    final hasActiveSession =
        _activeSession != null && _activeSession!.isOngoing;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF161B22),
            Color(0xFF0A0E14),
          ],
        ),
        border: Border.all(
          color: hasActiveSession
              ? const Color(0xFF8A2BE2).withValues(alpha: 0.5)
              : const Color(0xFF3C494E).withValues(alpha: 0.3),
          width: hasActiveSession ? 1.5 : 1.0,
        ),
        boxShadow: [
          if (hasActiveSession)
            BoxShadow(
              color: const Color(0xFF8A2BE2).withValues(alpha: 0.25),
              blurRadius: 24,
              spreadRadius: 4,
            ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: !hasActiveSession
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00D4FF).withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.local_parking_rounded,
                    color: Color(0xFF00D4FF),
                    size: 28,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Parkir Langsung Tersedia',
                  style: TextStyle(
                    color: Color(0xFFDFE2EB),
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Cukup masuk ke gerbang parkir menggunakan kendaraan Anda, tagihan berjalan akan muncul di sini secara otomatis.',
                  style: TextStyle(
                    color: const Color(0xFFDFE2EB).withValues(alpha: 0.6),
                    fontSize: 13,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            )
          : Builder(builder: (context) {
              double currentBill = 0.0;
              String durationLabel = 'Menunggu masuk...';
              final entryTime = _activeSession!.entryTime;

              if (entryTime != null) {
                final diff = DateTime.now().difference(entryTime);
                final hours = (diff.inMinutes / 60.0).ceil();
                final actualHours = hours < 1 ? 1 : hours;
                currentBill = actualHours * _activeSession!.pricePerHour;

                final dHours = diff.inHours;
                final dMins = diff.inMinutes % 60;
                durationLabel = '${dHours}j ${dMins}m';
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF8A2BE2).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF8A2BE2).withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          color: Color(0xFFCaaaf9),
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        if (entryTime != null)
                          LiveDurationText(
                            entryTime: entryTime,
                            prefix: 'Parkir Berjalan: ',
                            textStyle: const TextStyle(
                              color: Color(0xFFCaaaf9),
                              fontFamily: 'JetBrains Mono',
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          )
                        else
                          Text(
                            'Parkir Berjalan: $durationLabel',
                            style: const TextStyle(
                              color: Color(0xFFCaaaf9),
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Estimasi Tagihan Saat Ini',
                    style: TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    entryTime == null ? '-' : 'Rp ${_formatRupiah(currentBill.toInt())}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () async {
                        final updated = await Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder: (_) => ParkingSessionDetailScreen(
                              initialSession: _activeSession!,
                            ),
                          ),
                        );
                        if (updated == true) {
                          _beginHomeSkeleton(refreshBalance: true);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF8A2BE2),
                        foregroundColor: Colors.white,
                        elevation: 10,
                        shadowColor: const Color(0xFF8A2BE2).withValues(alpha: 0.4),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      ),
                      child: const Text(
                        'DETAIL & BAYAR',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 1.5),
                      ),
                    ),
                  ),
                ],
              );
            }),
    );
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────────

  String _formatRupiah(int value) {
    final s = value.toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final indexFromEnd = s.length - i;
      b.write(s[i]);
      if (indexFromEnd > 1 && indexFromEnd % 3 == 1) b.write('.');
    }
    return b.toString();
  }
}

// ─── Skeleton Widget ───────────────────────────────────────────────────────────

class _SkeletonBox extends StatefulWidget {
  const _SkeletonBox({
    required this.width,
    required this.height,
    required this.radius,
  });

  final double width;
  final double height;
  final double radius;

  @override
  State<_SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<_SkeletonBox>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Opacity(
        opacity: _anim.value,
        child: Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: const Color(0xFF2A2F3A),
            borderRadius: BorderRadius.circular(widget.radius),
          ),
        ),
      ),
    );
  }
}

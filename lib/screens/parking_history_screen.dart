
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/parking_history_item.dart';
import '../route_observer.dart';
import '../services/supabase_service.dart';
import '../widgets/park_easy_bottom_nav.dart';
import '../widgets/skeleton_box.dart';
import 'parking_slots_screen.dart';
import 'profile_screen.dart';

enum ParkingHistoryStatus { aktif, selesai }

class ParkingHistoryScreen extends StatefulWidget {
  const ParkingHistoryScreen({super.key});

  @override
  State<ParkingHistoryScreen> createState() => _ParkingHistoryScreenState();
}

class _ParkingHistoryScreenState extends State<ParkingHistoryScreen>
    with RouteAware {
  ParkingHistoryStatus _selectedStatus = ParkingHistoryStatus.aktif;
  bool _isLoading = true;
  bool _routeSubscribed = false;
  ParkingHistorySnapshot? _snapshot;
  String? _loadError;

  List<ParkingHistoryListItem> get _filteredList {
    final s = _snapshot;
    if (s == null) return [];
    switch (_selectedStatus) {
      case ParkingHistoryStatus.aktif:
        return s.aktif;
      case ParkingHistoryStatus.selesai:
        return s.selesai;
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) {
      if (mounted) {
        setState(() {
          _loadError = 'Silakan login untuk melihat riwayat.';
          _isLoading = false;
          _snapshot = null;
        });
      }
      return;
    }

    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final snap = await SupabaseService.instance.fetchParkingHistory(uid);
      if (!mounted) return;
      setState(() {
        _snapshot = snap;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadError =
            'Gagal memuat riwayat. Tarik untuk coba lagi atau periksa koneksi.';
        _isLoading = false;
      });
    }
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

  @override
  void dispose() {
    if (_routeSubscribed) {
      parkEasyRouteObserver.unsubscribe(this);
    }
    super.dispose();
  }

  @override
  void didPopNext() {
    _load();
  }

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFF0A0E14);
    const primary = Color(0xFF00D4FF);
    const secondaryPurple = Color(0xFF573a81);
    const onSurface = Color(0xFFDFE2EB);
    const onSurfaceVariant = Color(0xFF94A3B8);

    return Scaffold(
      backgroundColor: background,
      body: Stack(
        children: [
          // Ambient Background Blobs
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.8, -0.8),
                  radius: 1.0,
                  colors: [
                    secondaryPurple.withValues(alpha: 0.15),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.8, 0.5),
                  radius: 1.2,
                  colors: [
                    primary.withValues(alpha: 0.08),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ─── Header ───────────────────────────────────────────────
                  const Text(
                    'Riwayat Parkir',
                    style: TextStyle(
                      color: onSurface,
                      fontSize: 28,
                      fontFamily: 'SpaceGrotesk',
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Lacak semua aktivitas parkir Anda di satu tempat.',
                    style: TextStyle(
                      color: onSurfaceVariant,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ─── Custom Tabs ───────────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF161B22).withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.05),
                      ),
                    ),
                    child: Row(
                      children: [
                        _buildTab(ParkingHistoryStatus.aktif, 'Aktif',
                            Icons.bolt_rounded),
                        _buildTab(ParkingHistoryStatus.selesai, 'Selesai',
                            Icons.check_circle_rounded),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ─── Content / Skeleton ───────────────────────────────────
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      child: _isLoading
                          ? const HistoryScreenSkeleton(
                              key: ValueKey('skeleton'))
                          : _loadError != null && _snapshot == null
                              ? _buildErrorState(
                                  key: const ValueKey('error'),
                                  onSurface: onSurface,
                                  onSurfaceVariant: onSurfaceVariant,
                                  primary: primary,
                                )
                              : _buildHistoryList(
                                  key: const ValueKey('list'),
                                ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ─── Bottom Nav ───────────────────────────────────────────────
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: ParkEasyBottomNav(
              currentIndex: 1,
              onTap: (index) {
                if (index == 1) return;
                if (index == 0) {
                  Navigator.of(context).popUntil((route) => route.isFirst);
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
                if (index == 3) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ProfileScreen(
                        userName: 'Ahmad Satria',
                        email: 'ahmad.satria@digital.com',
                        phone: '+62 81234567890',
                        vehicles: [],
                      ),
                    ),
                  );
                  return;
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Halaman ini masih dalam pengembangan.'),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTab(ParkingHistoryStatus status, String label, IconData icon) {
    final isActive = _selectedStatus == status;
    const activeColor = Color(0xFF00D4FF);
    const inactiveColor = Color(0xFF94A3B8);

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedStatus = status),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isActive
                ? activeColor.withValues(alpha: 0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isActive
                  ? activeColor.withValues(alpha: 0.3)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: isActive ? activeColor : inactiveColor,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: isActive ? activeColor : inactiveColor,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState({
    required Key key,
    required Color onSurface,
    required Color onSurfaceVariant,
    required Color primary,
  }) {
    return Center(
      key: key,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFFF6B6B).withValues(alpha: 0.1),
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                color: Color(0xFFFF6B6B),
                size: 40,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              _loadError ?? '',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: onSurfaceVariant.withValues(alpha: 0.95),
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _load,
              style: ElevatedButton.styleFrom(
                backgroundColor: primary.withValues(alpha: 0.15),
                foregroundColor: primary,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              child: const Text(
                'Coba Lagi',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryList({Key? key}) {
    if (_filteredList.isEmpty) {
      return Center(
        key: key,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF573a81).withValues(alpha: 0.2),
                  ),
                ),
                const Icon(
                  Icons.receipt_long_rounded,
                  size: 48,
                  color: Color(0xFFCaaaf9),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Belum Ada Riwayat',
              style: TextStyle(
                color: Color(0xFFDFE2EB),
                fontSize: 20,
                fontWeight: FontWeight.w800,
                fontFamily: 'SpaceGrotesk',
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Riwayat parkir Anda akan muncul\ndi sini setelah Anda memesan tempat.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF94A3B8),
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      key: key,
      padding: EdgeInsets.zero,
      itemCount: _filteredList.length,
      itemBuilder: (context, index) {
        final item = _filteredList[index];
        return _buildHistoryItem(item, index);
      },
    );
  }

  Widget _buildHistoryItem(ParkingHistoryListItem item, int index) {
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 300 + (index * 50).clamp(0, 400)),
      tween: Tween(begin: 0.0, end: 1.0),
      curve: Curves.easeOutQuart,
      builder: (context, val, child) {
        return Opacity(
          opacity: val,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - val)),
            child: child,
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF161B22).withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.05),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {},
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Icon Badge
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              _statusColorForSession(item.sessionStatus)
                                  .withValues(alpha: 0.2),
                              _statusColorForSession(item.sessionStatus)
                                  .withValues(alpha: 0.05),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _statusColorForSession(item.sessionStatus)
                                .withValues(alpha: 0.3),
                          ),
                        ),
                        child: Icon(
                          _statusIconForSession(item.sessionStatus),
                          color: _statusColorForSession(item.sessionStatus),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      // Details
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.locationName,
                              style: const TextStyle(
                                color: Color(0xFFDFE2EB),
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                fontFamily: 'SpaceGrotesk',
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    item.plateNumber,
                                    style: const TextStyle(
                                      color: Color(0xFFDFE2EB),
                                      fontFamily: 'JetBrains Mono',
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    item.timeLabel,
                                    style: const TextStyle(
                                      color: Color(0xFF94A3B8),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Divider
                  Container(
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.05),
                  ),
                  const SizedBox(height: 12),
                  // Footer Stats
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'TOTAL BIAYA',
                            style: TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.totalPriceFormatted,
                            style: const TextStyle(
                              color: Color(0xFF00D4FF),
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              fontFamily: 'SpaceGrotesk',
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: _statusColorForSession(item.sessionStatus)
                              .withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _statusLabelForSession(item.sessionStatus).toUpperCase(),
                          style: TextStyle(
                            color: _statusColorForSession(item.sessionStatus),
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _statusLabelForSession(String dbStatus) {
    switch (dbStatus) {
      case 'pending':
        return 'Pending';
      case 'aktif':
        return 'Aktif';
      case 'selesai':
        return 'Selesai';
      case 'batal':
        return 'Batal';
      default:
        return dbStatus.isEmpty ? '—' : dbStatus;
    }
  }

  Color _statusColorForSession(String dbStatus) {
    switch (dbStatus) {
      case 'pending':
        return const Color(0xFFFBBF24);
      case 'aktif':
        return const Color(0xFF22C55E);
      case 'selesai':
        return const Color(0xFF00D4FF);
      case 'batal':
        return const Color(0xFFFF6B6B);
      default:
        return const Color(0xFF94A3B8);
    }
  }

  IconData _statusIconForSession(String dbStatus) {
    switch (dbStatus) {
      case 'pending':
        return Icons.hourglass_top_rounded;
      case 'aktif':
        return Icons.bolt_rounded;
      case 'selesai':
        return Icons.check_circle_outline_rounded;
      case 'batal':
        return Icons.cancel_outlined;
      default:
        return Icons.local_parking_rounded;
    }
  }
}

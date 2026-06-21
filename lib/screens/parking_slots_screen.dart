import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../route_observer.dart';
import '../services/supabase_service.dart';
import '../widgets/park_easy_bottom_nav.dart';
import '../widgets/skeleton_box.dart';
import 'parking_history_screen.dart';
import 'profile_screen.dart';

class ParkingSlotsScreen extends StatefulWidget {
  const ParkingSlotsScreen({super.key});

  @override
  State<ParkingSlotsScreen> createState() => _ParkingSlotsScreenState();
}

class _ParkingSlotsScreenState extends State<ParkingSlotsScreen>
    with RouteAware {
  bool _isLoading = true;
  bool _routeSubscribed = false;

  List<Map<String, dynamic>> _zonesData = [];
  RealtimeChannel? _slotsChannel;

  @override
  void initState() {
    super.initState();
    _beginSlotsLoading();
    _setupRealtimeSubscription();
  }

  void _setupRealtimeSubscription() {
    _slotsChannel = Supabase.instance.client
        .channel('public:parking_slots')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'parking_slots',
          callback: (payload) {
            if (mounted) {
              if (payload.eventType == PostgresChangeEvent.update) {
                final newRecord = payload.newRecord;
                final slotCode = newRecord['slot_code']?.toString();
                final statusStr = newRecord['status']?.toString();
                if (slotCode != null && statusStr != null) {
                  _updateSlotStatusLocally(slotCode, statusStr);
                } else {
                  _beginSlotsLoading(showLoading: false);
                }
              } else {
                _beginSlotsLoading(showLoading: false);
              }
            }
          },
        )
        .subscribe();
  }

  void _updateSlotStatusLocally(String slotCode, String statusStr) {
    final s = statusStr?.toLowerCase() ?? '';
    final status = (s == 'ditempati' || s == 'occupied')
        ? SlotStatus.occupied
        : (s == 'perbaikan' || s == 'maintenance')
            ? SlotStatus.maintenance
            : SlotStatus.available; // 'TERSEDIA'
    bool updated = false;

    for (var zone in _zonesData) {
      final slots = zone['slots'] as List<_SlotInfo>;
      for (int i = 0; i < slots.length; i++) {
        if (slots[i].code == slotCode) {
          slots[i] = _SlotInfo(code: slotCode, status: status);
          updated = true;
          break;
        }
      }
      if (updated) break;
    }

    if (updated && mounted) {
      setState(() {});
    }
  }

  Future<void> _beginSlotsLoading({bool showLoading = true}) async {
    if (showLoading) {
      setState(() => _isLoading = true);
    }
    try {
      final zones = await SupabaseService.instance.fetchZonesAndSlots('');

      final List<Map<String, dynamic>> newZonesData = [];

      for (final zone in zones) {
        final zoneName = zone['zone_name']?.toString().toUpperCase() ?? 'ZONA UMUM';
        final slotsList = zone['parking_slots'] as List<dynamic>? ?? [];
        final newSlots = <_SlotInfo>[];

        for (final slotData in slotsList) {
          final sm = slotData as Map<String, dynamic>;
          final statusStr = sm['status']?.toString();
          final s = statusStr?.toLowerCase() ?? '';
          final status = (s == 'ditempati' || s == 'occupied')
              ? SlotStatus.occupied
              : (s == 'perbaikan' || s == 'maintenance')
                  ? SlotStatus.maintenance
                  : SlotStatus.available; // 'TERSEDIA'

          newSlots.add(_SlotInfo(
            code: sm['slot_code']?.toString() ?? '',
            status: status,
          ));
        }
        
        newSlots.sort((a, b) => _compareSlotCodes(a.code, b.code));
        newZonesData.add({
          'zoneName': zoneName,
          'slots': newSlots,
        });
      }
      
      // Sort zones by name
      newZonesData.sort((a, b) => (a['zoneName'] as String).compareTo(b['zoneName'] as String));

      if (mounted) {
        setState(() {
          _zonesData = newZonesData;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  int _compareSlotCodes(String a, String b) {
    final RegExp alpha = RegExp(r'^[a-zA-Z]+');
    final RegExp num = RegExp(r'\d+$');
    
    final matchA = alpha.firstMatch(a);
    final matchB = alpha.firstMatch(b);
    
    final prefixA = matchA?.group(0) ?? a;
    final prefixB = matchB?.group(0) ?? b;
    
    final cmp = prefixA.compareTo(prefixB);
    if (cmp != 0) return cmp;
    
    final numMatchA = num.firstMatch(a);
    final numMatchB = num.firstMatch(b);
    if (numMatchA != null && numMatchB != null) {
      final nA = int.tryParse(numMatchA.group(0)!) ?? 0;
      final nB = int.tryParse(numMatchB.group(0)!) ?? 0;
      return nA.compareTo(nB);
    }
    return a.compareTo(b);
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
    _slotsChannel?.unsubscribe();
    super.dispose();
  }

  @override
  void didPopNext() {
    _beginSlotsLoading();
  }

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFF0A0E14);
    const primary = Color(0xFF00D4FF);
    const secondaryPurple = Color(0xFF573a81);
    const onSurface = Color(0xFFDFE2EB);
    const onSurfaceVariant = Color(0xFF94A3B8);

    // Slot Colors
    const available = Color(0xFF00E676);    // Brighter green
    const occupied = Color(0xFFFF453A);     // iOS red
    const maintenance = Color(0xFFEAB308); // Yellow

    final allSlots = _zonesData.expand((z) => z['slots'] as List<_SlotInfo>).toList();
    final availableCount =
        allSlots.where((e) => e.status == SlotStatus.available).length;
    final occupiedCount =
        allSlots.where((e) => e.status == SlotStatus.occupied).length;
    final maintenanceCount =
        allSlots.where((e) => e.status == SlotStatus.maintenance).length;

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
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                child: _isLoading
                    ? const SlotsScreenSkeleton(key: ValueKey('skeleton'))
                    : _buildContent(
                        key: const ValueKey('content'),
                        primary: primary,
                        onSurface: onSurface,
                        onSurfaceVariant: onSurfaceVariant,
                        available: available,
                        occupied: occupied,
                        maintenance: maintenance,
                        availableCount: availableCount,
                        occupiedCount: occupiedCount,
                        maintenanceCount: maintenanceCount,
                      ),
              ),
            ),
          ),

          // ─── Bottom Nav ─────────────────────────────────────────────
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: ParkEasyBottomNav(
              currentIndex: 2,
              onTap: (index) {
                if (index == 2) return;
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
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent({
    Key? key,
    required Color primary,
    required Color onSurface,
    required Color onSurfaceVariant,
    required Color available,
    required Color occupied,
    required Color maintenance,
    required int availableCount,
    required int occupiedCount,
    required int maintenanceCount,
  }) {
    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Expanded(
            child: Text(
              'Status Slot Parkir',
              style: TextStyle(
                color: onSurface,
                fontSize: 28,
                fontFamily: 'SpaceGrotesk',
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ]),
        const SizedBox(height: 6),
        Text(
          'Pantau ketersediaan slot real-time per zona.',
          style: TextStyle(
            color: onSurfaceVariant,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: _MiniStatCard(
                label: 'Tersedia',
                value: '$availableCount',
                color: available,
                icon: Icons.check_circle_outline_rounded,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MiniStatCard(
                label: 'Ditempati',
                value: '$occupiedCount',
                color: occupied,
                icon: Icons.directions_car_rounded,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MiniStatCard(
                label: 'Perbaikan',
                value: '$maintenanceCount',
                color: maintenance,
                icon: Icons.build_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Expanded(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Peta Parkir',
                      style: TextStyle(
                        color: Color(0xFFDFE2EB),
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'SpaceGrotesk',
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: primary.withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        '$availableCount Kosong',
                        style: TextStyle(
                          color: primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ...List.generate(_zonesData.length, (index) {
                          final zone = _zonesData[index];
                          final zoneName = zone['zoneName'] as String;
                          final slots = zone['slots'] as List<_SlotInfo>;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                zoneName,
                                style: const TextStyle(
                                  color: Color(0xFF94A3B8),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              const SizedBox(height: 10),
                              _SlotRow(
                                slots: slots,
                                availableColor: available,
                                occupiedColor: occupied,
                                maintenanceColor: maintenance,
                              ),
                              const SizedBox(height: 24),
                            ],
                          );
                        }),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(999),
                      border:
                          Border.all(color: Colors.white.withValues(alpha: 0.05)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _LegendDot(color: available),
                        const SizedBox(width: 6),
                        const Text(
                          'Tersedia',
                          style: TextStyle(
                            color: Color(0xFFDFE2EB),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 14),
                        _LegendDot(color: occupied),
                        const SizedBox(width: 6),
                        const Text(
                          'Ditempati',
                          style: TextStyle(
                            color: Color(0xFFDFE2EB),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 14),
                        _LegendDot(color: maintenance),
                        const SizedBox(width: 6),
                        const Text(
                          'Perbaikan',
                          style: TextStyle(
                            color: Color(0xFFDFE2EB),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Supporting widgets ───────────────────────────────────────────────────

class _SlotRow extends StatelessWidget {
  const _SlotRow({
    required this.slots,
    required this.availableColor,
    required this.occupiedColor,
    required this.maintenanceColor,
  });

  final List<_SlotInfo> slots;
  final Color availableColor;
  final Color occupiedColor;
  final Color maintenanceColor;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 16,
      alignment: WrapAlignment.start,
      children: List.generate(slots.length, (index) {
        final slot = slots[index];
        final isAvail = slot.status == SlotStatus.available;
        final isMaintenance = slot.status == SlotStatus.maintenance;
        final color = isAvail
            ? availableColor
            : isMaintenance
                ? maintenanceColor
                : occupiedColor;

        return SizedBox(
          width: 52, // Fixed width for consistent wrapping
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: isAvail ? 0.15 : 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: color.withValues(alpha: isAvail ? 0.6 : 0.3),
                    width: isAvail ? 1.5 : 1,
                  ),
                  boxShadow: isAvail
                      ? [
                          BoxShadow(
                            color: color.withValues(alpha: 0.2),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: isAvail
                    ? null
                    : Center(
                        child: Icon(
                          isMaintenance
                              ? Icons.build_rounded
                              : Icons.directions_car_rounded,
                          color: color.withValues(alpha: 0.8),
                          size: 20,
                        ),
                      ),
              ),
              const SizedBox(height: 6),
              Text(
                slot.code,
                style: const TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 10,
                  fontFamily: 'JetBrains Mono',
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.5),
            blurRadius: 6,
          ),
        ],
      ),
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  const _MiniStatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22).withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: color,
              size: 18,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    color: color,
                    fontSize: 20,
                    fontFamily: 'SpaceGrotesk',
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum SlotStatus { available, occupied, maintenance }

class _SlotInfo {
  const _SlotInfo({
    required this.code,
    required this.status,
  });

  final String code;
  final SlotStatus status;
}

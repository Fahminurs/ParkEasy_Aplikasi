import 'package:flutter/material.dart';

import '../models/parking_location_item.dart';
import '../services/supabase_service.dart';
import '../widgets/skeleton_box.dart';

class ParkingLocationsScreen extends StatefulWidget {
  const ParkingLocationsScreen({
    super.key,
    this.userId,
    required this.vehicleId,
    required this.vehicleName,
    required this.plateNumber,
  });

  /// Jika null, dipakai `auth.currentUser.id`.
  final String? userId;
  final String vehicleId;
  final String vehicleName;
  final String plateNumber;

  @override
  State<ParkingLocationsScreen> createState() => _ParkingLocationsScreenState();
}

class _ParkingLocationsScreenState extends State<ParkingLocationsScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<ParkingLocationItem> _locations = [];
  bool _loading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadLocations();
  }

  Future<void> _loadLocations() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final list = await SupabaseService.instance.fetchParkingLocations();
      if (!mounted) return;
      setState(() {
        _locations = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorMessage = 'Gagal memuat lokasi. Tarik untuk coba lagi.';
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ParkingLocationItem> get _filteredLocations {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return _locations;
    return _locations.where((location) {
      return location.name.toLowerCase().contains(query) ||
          location.address.toLowerCase().contains(query);
    }).toList();
  }

  String _formatRupiah(int amount) {
    final s = amount.toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final indexFromEnd = s.length - i;
      b.write(s[i]);
      if (indexFromEnd > 1 && indexFromEnd % 3 == 1) {
        b.write('.');
      }
    }
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    const backgroundDark = Color(0xFF0B0E14);
    const cardDark = Color(0xFF161B22);
    const primary = Color(0xFF00D4FF);

    return Scaffold(
      backgroundColor: backgroundDark,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(24, 6, 24, 22),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        primary.withValues(alpha: 0.08),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          InkWell(
                            onTap: () => Navigator.of(context).pop(),
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: cardDark,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.08),
                                ),
                              ),
                              child: const Icon(
                                Icons.chevron_left_rounded,
                                color: Color(0xFFCBD5E1),
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (!_loading)
                            IconButton(
                              onPressed: _loadLocations,
                              icon: const Icon(Icons.refresh_rounded),
                              color: primary,
                              tooltip: 'Muat ulang',
                            ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'Mari temukan tempat parkir terbaik untuk kendaraan Anda!',
                        style: TextStyle(
                          color: Color(0xFFF1F5F9),
                          fontSize: 43 / 2,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Pilih lokasi terdekat dengan tujuan Anda.',
                        style: TextStyle(
                          color: const Color(0xFF94A3B8).withValues(alpha: 0.95),
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        style: const TextStyle(
                          color: Color(0xFFF1F5F9),
                          fontSize: 14,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Cari lokasi parkir...',
                          hintStyle: TextStyle(
                            color: const Color(0xFF94A3B8).withValues(alpha: 0.8),
                            fontSize: 14,
                          ),
                          filled: true,
                          fillColor: cardDark,
                          prefixIcon: Padding(
                            padding: const EdgeInsets.only(left: 10, right: 6),
                            child: Icon(
                              Icons.search_rounded,
                              color: const Color(0xFF94A3B8).withValues(alpha: 0.9),
                            ),
                          ),
                          prefixIconConstraints: const BoxConstraints(
                            minWidth: 42,
                            minHeight: 42,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(
                              color: const Color(0xFF1E293B).withValues(alpha: 0.8),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(
                              color: primary,
                              width: 1.8,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    color: primary,
                    onRefresh: _loadLocations,
                    child: _loading
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(24, 2, 24, 36),
                            children: const [
                              _ParkingLocationsSkeletonList(),
                            ],
                          )
                        : _errorMessage != null
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(24, 2, 24, 36),
                                children: [
                                  const SizedBox(height: 48),
                                  Icon(
                                    Icons.cloud_off_rounded,
                                    size: 48,
                                    color: Colors.white.withValues(alpha: 0.25),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    _errorMessage!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Color(0xFF94A3B8),
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              )
                            : ListView(
                                padding: const EdgeInsets.fromLTRB(24, 2, 24, 36),
                                children: [
                                  const Text(
                                    'LOKASI TERPOPULER',
                                    style: TextStyle(
                                      color: Color(0xFF64748B),
                                      fontSize: 22 / 2,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  if (_filteredLocations.isEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 32),
                                      child: Text(
                                        _locations.isEmpty
                                            ? 'Belum ada lokasi aktif.'
                                            : 'Tidak ada lokasi yang cocok dengan pencarian.',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Color(0xFF94A3B8),
                                          fontSize: 14,
                                        ),
                                      ),
                                    )
                                  else
                                    ..._filteredLocations.map((location) {
                                      return Padding(
                                        padding: const EdgeInsets.only(bottom: 12),
                                        child: _LocationCard(
                                          location: location,
                                          priceText:
                                              _formatRupiah(location.pricePerHour),
                                        ),
                                      );
                                    }),
                                ],
                              ),
                  ),
                ),
              ],
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 6,
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    width: 130,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFF334155),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ParkingLocationsSkeletonList extends StatelessWidget {
  const _ParkingLocationsSkeletonList();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SkeletonBox(width: 140, height: 12, borderRadius: 6),
        const SizedBox(height: 16),
        ...List.generate(
          5,
          (_) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF161B22),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFF1E293B).withValues(alpha: 0.75),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        SkeletonBox(width: 180, height: 16, borderRadius: 6),
                        SizedBox(height: 10),
                        SkeletonBox(width: 220, height: 12, borderRadius: 5),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: const [
                      SkeletonBox(width: 72, height: 14, borderRadius: 5),
                      SizedBox(height: 8),
                      SkeletonBox(width: 100, height: 12, borderRadius: 5),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({
    required this.location,
    required this.priceText,
  });

  final ParkingLocationItem location;
  final String priceText;

  @override
  Widget build(BuildContext context) {
    const cardDark = Color(0xFF161B22);
    const primary = Color(0xFF00D4FF);

    return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFF1E293B).withValues(alpha: 0.75),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    location.name,
                    style: const TextStyle(
                      color: Color(0xFFF8FAFC),
                      fontSize: 33 / 2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 14,
                        color: Color(0xFF94A3B8),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          location.address,
                          style: const TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: 'Rp $priceText',
                        style: const TextStyle(
                          color: primary,
                          fontSize: 30 / 2,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const TextSpan(
                        text: ' / jam',
                        style: TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: location.availabilityIndicator,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      location.slotsLabel,
                      style: const TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      );
  }
}

import 'package:flutter/material.dart';

import '../models/registered_vehicle.dart';

/// Pilih kendaraan aktif. Mengembalikan indeks baru, atau `null` jika dibatalkan / tanpa perubahan.
class ChangeVehicleScreen extends StatefulWidget {
  const ChangeVehicleScreen({
    super.key,
    required this.vehicles,
    required this.activeVehicleIndex,
  });

  final List<RegisteredVehicle> vehicles;
  final int activeVehicleIndex;

  @override
  State<ChangeVehicleScreen> createState() => _ChangeVehicleScreenState();
}

class _ChangeVehicleScreenState extends State<ChangeVehicleScreen> {
  static const Color _bg = Color(0xFF10141A);
  static const Color _outline = Color(0xFF3C494E);
  static const Color _primary = Color(0xFF00D4FF);
  static const Color _onPrimary = Color(0xFF003642);
  static const Color _onSurface = Color(0xFFDFE2EB);
  static const Color _onSurfaceVariant = Color(0xFFBBC9CF);

  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    final max = widget.vehicles.isEmpty ? 0 : widget.vehicles.length - 1;
    final clamped = widget.activeVehicleIndex.clamp(0, max);
    _selectedIndex = clamped;
  }

  void _onSelect(int index) {
    if (index < 0 || index >= widget.vehicles.length) return;
    setState(() => _selectedIndex = index);
  }

  void _confirm() {
    if (_selectedIndex == widget.activeVehicleIndex) {
      Navigator.of(context).pop<int?>(null);
      return;
    }
    Navigator.of(context).pop<int?>(_selectedIndex);
  }

  void _cancel() {
    Navigator.of(context).pop<int?>(null);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),
            Expanded(
              child: widget.vehicles.isEmpty
                  ? _buildEmptyState()
                  : ListView(
                      padding: EdgeInsets.fromLTRB(
                        20,
                        8,
                        20,
                        widget.vehicles.isNotEmpty ? 100 : 24,
                      ),
                      children: [
                        _buildHeader(),
                        const SizedBox(height: 4),
                        ...List.generate(widget.vehicles.length, (index) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _VehicleOptionTile(
                              vehicle: widget.vehicles[index],
                              index: index,
                              isAccountActive: index == widget.activeVehicleIndex,
                              isSelected: index == _selectedIndex,
                              onTap: () => _onSelect(index),
                            ),
                          );
                        }),
                        _buildTipCard(),
                      ],
                    ),
            ),
            if (widget.vehicles.isNotEmpty) _buildBottomBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 8, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: _cancel,
            tooltip: 'Kembali',
            icon: const Icon(Icons.arrow_back_rounded, color: _primary),
          ),
          const Expanded(
            child: Text(
              'Pilih Kendaraan',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _onSurface,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.3,
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'GARASI DIGITAL',
          style: TextStyle(
            color: _primary.withValues(alpha: 0.85),
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 2.0,
          ),
        ),
        const SizedBox(height: 8),
        RichText(
          text: const TextSpan(
            style: TextStyle(
              color: _onSurface,
              fontSize: 26,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
            children: [
              TextSpan(text: 'Pilih mobil yang akan '),
              TextSpan(
                text: 'digunakan',
                style: TextStyle(color: _primary),
              ),
              TextSpan(text: ' hari ini.'),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Kendaraan aktif memengaruhi sesi parkir parkir dan tampilan plat di beranda.',
          style: TextStyle(
            color: _onSurfaceVariant.withValues(alpha: 0.95),
            fontSize: 13,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.directions_car_outlined,
              size: 56,
              color: _onSurfaceVariant.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            const Text(
              'Belum ada kendaraan',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _onSurface,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tambah kendaraan lewat menu Profil agar bisa memilih kendaraan aktif.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _onSurfaceVariant.withValues(alpha: 0.9),
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    final changed = _selectedIndex != widget.activeVehicleIndex;
    return Material(
      color: _bg,
      elevation: 12,
      shadowColor: Colors.black54,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _cancel,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _onSurface,
                    side: BorderSide(color: _outline.withValues(alpha: 0.65)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Batal',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: _confirm,
                  style: FilledButton.styleFrom(
                    backgroundColor: changed ? _primary : _outline.withValues(alpha: 0.45),
                    foregroundColor: changed ? _onPrimary : _onSurface.withValues(alpha: 0.7),
                    disabledBackgroundColor: _outline.withValues(alpha: 0.35),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    changed ? 'Gunakan kendaraan ini' : 'Tetap kendaraan ini',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTipCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF573a81).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF573a81).withValues(alpha: 0.28),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.lightbulb_outline_rounded,
            color: _primary.withValues(alpha: 0.9),
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tips',
                  style: TextStyle(
                    color: _primary.withValues(alpha: 0.95),
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Pastikan plat kendaraan aktif sama dengan kendaraan yang diparkir, '
                  'agar sesi parkir dan akses gerbang berjalan lancar.',
                  style: TextStyle(
                    color: _onSurfaceVariant.withValues(alpha: 0.95),
                    fontSize: 12,
                    height: 1.4,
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

class _VehicleOptionTile extends StatelessWidget {
  const _VehicleOptionTile({
    required this.vehicle,
    required this.index,
    required this.isAccountActive,
    required this.isSelected,
    required this.onTap,
  });

  final RegisteredVehicle vehicle;
  final int index;
  final bool isAccountActive;
  final bool isSelected;
  final VoidCallback onTap;

  static const Color _surface = Color(0xFF181C22);
  static const Color _surfaceHigh = Color(0xFF1C2026);
  static const Color _outline = Color(0xFF3C494E);
  static const Color _primary = Color(0xFF00D4FF);
  static const Color _onSurface = Color(0xFFDFE2EB);
  static const Color _onSurfaceVariant = Color(0xFFBBC9CF);

  @override
  Widget build(BuildContext context) {
    final borderColor = isSelected
        ? _primary.withValues(alpha: 0.85)
        : _outline.withValues(alpha: 0.35);
    final fillColor = isSelected ? _surfaceHigh : _surface;

    return Semantics(
      selected: isSelected,
      button: true,
      label: '${vehicle.name}, plat ${vehicle.plate}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: fillColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor, width: isSelected ? 1.5 : 1),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: _primary.withValues(alpha: 0.12),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? _primary.withValues(alpha: 0.12)
                        : const Color(0xFF31353C),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.directions_car_rounded,
                    color: isSelected ? _primary : const Color(0xFFA8E8FF),
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              vehicle.name,
                              style: const TextStyle(
                                color: _onSurface,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (isAccountActive) _buildChip('Aktif', const Color(0xFF22C55E)),
                        ],
                      ),
                      if (vehicle.description.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          vehicle.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _onSurfaceVariant.withValues(alpha: 0.95),
                            fontSize: 12,
                            height: 1.35,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0A0E14),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _outline.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          vehicle.plate,
                          style: const TextStyle(
                            color: _onSurface,
                            fontFamily: 'JetBrains Mono',
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                  color: isSelected ? _primary : _onSurfaceVariant.withValues(alpha: 0.45),
                  size: 24,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

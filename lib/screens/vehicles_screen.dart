import 'package:flutter/material.dart';

import 'add_vehicle_screen.dart';
import 'edit_vehicle_screen.dart';
import '../models/registered_vehicle.dart';
import '../services/supabase_service.dart';

class VehiclesScreen extends StatefulWidget {
  const VehiclesScreen({
    super.key,
    required this.vehicles,
  });

  final List<RegisteredVehicle> vehicles;

  @override
  State<VehiclesScreen> createState() => _VehiclesScreenState();
}

class _VehiclesScreenState extends State<VehiclesScreen> {
  late List<RegisteredVehicle> _vehicles;

  @override
  void initState() {
    super.initState();
    _vehicles = List<RegisteredVehicle>.from(widget.vehicles);
  }

  Future<void> _openAddVehicle() async {
    final vehicle = await Navigator.of(context).push<RegisteredVehicle>(
      MaterialPageRoute(
        builder: (_) => const AddVehicleScreen(),
      ),
    );

    if (!mounted || vehicle == null) return;

    setState(() {
      _vehicles = [..._vehicles, vehicle];
    });
  }

  Future<void> _openEditVehicle({
    required int index,
    required RegisteredVehicle vehicle,
  }) async {
    final result = await Navigator.of(context).push<EditVehicleResult>(
      MaterialPageRoute(
        builder: (_) => EditVehicleScreen(vehicle: vehicle),
      ),
    );

    if (!mounted || result == null) return;

    setState(() {
      final updatedVehicles = List<RegisteredVehicle>.from(_vehicles);
      if (result.deleted) {
        updatedVehicles.removeAt(index);
      } else if (result.vehicle != null) {
        updatedVehicles[index] = result.vehicle!;
      }
      _vehicles = updatedVehicles;
    });
  }

  Future<void> _confirmDeleteVehicle({
    required int index,
    required RegisteredVehicle vehicle,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1C2026),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Hapus Kendaraan',
          style: TextStyle(
            color: Color(0xFFDFE2EB),
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          'Hapus "${vehicle.name}" (${vehicle.plate})?\nTindakan ini tidak dapat dibatalkan.',
          style: const TextStyle(color: Color(0xFFBBC9CF)),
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
              'Hapus',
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

    try {
      await SupabaseService.instance.deleteVehicle(vehicle.id);
      if (!mounted) return;
      setState(() {
        _vehicles = List<RegisteredVehicle>.from(_vehicles)..removeAt(index);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${vehicle.name} dihapus.'),
          backgroundColor: const Color(0xFF262A31),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(SupabaseService.vehicleDeleteErrorMessageForUser(e)),
          backgroundColor: const Color(0xFFB3261E),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFF10141A);
    const onSurface = Color(0xFFDFE2EB);
    const onSurfaceVariant = Color(0xFFBBC9CF);
    const primary = Color(0xFFA8E8FF);
    const primaryContainer = Color(0xFF00D4FF);
    const secondaryContainer = Color(0xFF573A81);
    const surfaceContainerLow = Color(0xFF181C22);
    const surfaceContainerHigh = Color(0xFF262A31);
    const surfaceBright = Color(0xFF353940);
    const outlineVariant = Color(0xFF3C494E);

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
                children: [
                  const SizedBox(height: 54),
                  _buildHeader(onSurface, onSurfaceVariant, primary),
                  const SizedBox(height: 18),
                  _buildVehicleList(
                    vehicles: _vehicles,
                    surfaceContainerLow: surfaceContainerLow,
                    surfaceContainerHigh: surfaceContainerHigh,
                    surfaceBright: surfaceBright,
                    primaryContainer: primaryContainer,
                    secondaryContainer: secondaryContainer,
                    outlineVariant: outlineVariant,
                    onSurface: onSurface,
                    onSurfaceVariant: onSurfaceVariant,
                  ),
                  const SizedBox(height: 72),
                ],
              ),
            ),
            _buildTopBar(context: context, title: 'Kendaraan Saya', onSurface: onSurface),
            _buildFab(
              primaryContainer: primaryContainer,
              background: background,
              onPressed: _openAddVehicle,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar({
    required BuildContext context,
    required String title,
    required Color onSurface,
  }) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              color: onSurface,
              onPressed: () => Navigator.of(context).pop(_vehicles),
            ),
            Expanded(
              child: Center(
                child: Text(
                  title.toUpperCase(),
                  style: TextStyle(
                    color: onSurface,
                    fontFamily: 'SpaceGrotesk',
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 48),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(Color onSurface, Color onSurfaceVariant, Color primary) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'UNIT AKTIF',
          style: TextStyle(
            color: primary,
            fontFamily: 'SpaceGrotesk',
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Armada Anda',
          style: TextStyle(
            color: onSurface,
            fontFamily: 'SpaceGrotesk',
            fontSize: 26,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Kelola kendaraan terdaftar untuk akses parkir otomatis dan navigasi pintar.',
          style: TextStyle(
            color: onSurfaceVariant.withValues(alpha: 0.7),
            fontSize: 13,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildVehicleList({
    required List<RegisteredVehicle> vehicles,
    required Color surfaceContainerLow,
    required Color surfaceContainerHigh,
    required Color surfaceBright,
    required Color primaryContainer,
    required Color secondaryContainer,
    required Color outlineVariant,
    required Color onSurface,
    required Color onSurfaceVariant,
  }) {
    if (vehicles.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: surfaceContainerLow,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: outlineVariant.withValues(alpha: 0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Belum ada kendaraan terdaftar',
              style: TextStyle(
                color: onSurface,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tambahkan kendaraan untuk menikmati akses parkir otomatis yang lebih cepat.',
              style: TextStyle(
                color: onSurfaceVariant,
                fontSize: 13,
              ),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 1,
        mainAxisSpacing: 16,
        childAspectRatio: 1.9,
      ),
      itemCount: vehicles.length,
      itemBuilder: (context, index) {
        final vehicle = vehicles[index];
        return _VehicleCard(
          vehicle: vehicle,
          surfaceContainerLow: surfaceContainerLow,
          surfaceContainerHigh: surfaceContainerHigh,
          surfaceBright: surfaceBright,
          primaryContainer: primaryContainer,
          secondaryContainer: secondaryContainer,
          outlineVariant: outlineVariant,
          onSurface: onSurface,
          onSurfaceVariant: onSurfaceVariant,
          onEdit: () {
            _openEditVehicle(index: index, vehicle: vehicle);
          },
          onDelete: () {
            _confirmDeleteVehicle(index: index, vehicle: vehicle);
          },
        );
      },
    );
  }

  Widget _buildFab({
    required Color primaryContainer,
    required Color background,
    required VoidCallback onPressed,
  }) {
    return Positioned(
      right: 24,
      bottom: 24,
      child: SizedBox(
        width: 56,
        height: 56,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: primaryContainer,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: primaryContainer.withValues(alpha: 0.4),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: onPressed,
              child: const Icon(
                Icons.add_rounded,
                size: 30,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VehicleCard extends StatelessWidget {
  const _VehicleCard({
    required this.vehicle,
    required this.surfaceContainerLow,
    required this.surfaceContainerHigh,
    required this.surfaceBright,
    required this.primaryContainer,
    required this.secondaryContainer,
    required this.outlineVariant,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.onEdit,
    required this.onDelete,
  });

  final RegisteredVehicle vehicle;
  final Color surfaceContainerLow;
  final Color surfaceContainerHigh;
  final Color surfaceBright;
  final Color primaryContainer;
  final Color secondaryContainer;
  final Color outlineVariant;
  final Color onSurface;
  final Color onSurfaceVariant;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {},
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: surfaceContainerLow,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: outlineVariant.withValues(alpha: 0.35)),
        ),
        child: Stack(
          children: [
            Positioned(
              top: 0,
              right: 0,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                    color: const Color(0xFFFFB4AB),
                    style: IconButton.styleFrom(
                      backgroundColor: surfaceContainerHigh,
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_rounded, size: 20),
                    color: onSurfaceVariant,
                    style: IconButton.styleFrom(
                      backgroundColor: surfaceContainerHigh,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  vehicle.name,
                  style: TextStyle(
                    color: onSurface,
                    fontFamily: 'SpaceGrotesk',
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  vehicle.description,
                  style: TextStyle(
                    color: onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
                const Spacer(),
                Container(
                  decoration: BoxDecoration(
                    color: surfaceBright.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: outlineVariant.withValues(alpha: 0.4)),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            vehicle.plate,
                            style: TextStyle(
                              color: onSurface,
                              fontFamily: 'JetBrainsMono',
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}


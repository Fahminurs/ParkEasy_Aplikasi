import 'package:flutter/material.dart';

/// Satu baris `parking_locations` + jumlah slot tersedia (dari relasi zona/slot).
class ParkingLocationItem {
  const ParkingLocationItem({
    required this.locationId,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.pricePerHour,
    required this.totalSlots,
    required this.availableSlots,
    required this.hasSlotBreakdown,
  });

  final String locationId;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final int pricePerHour;
  final int totalSlots;
  final int availableSlots;
  /// False jika relasi zona/slot tidak ikut ter-load (mis. RLS); tampilkan total kapasitas saja.
  final bool hasSlotBreakdown;

  Color get availabilityIndicator {
    if (!hasSlotBreakdown) return const Color(0xFF64748B);
    if (availableSlots <= 0) return const Color(0xFFF97316);
    if (availableSlots <= 5) return const Color(0xFFF97316);
    return const Color(0xFF10B981);
  }

  String get slotsLabel {
    if (hasSlotBreakdown) {
      return '$availableSlots Slot Tersedia';
    }
    if (totalSlots > 0) return 'Kapasitas $totalSlots slot';
    return 'Slot —';
  }
}

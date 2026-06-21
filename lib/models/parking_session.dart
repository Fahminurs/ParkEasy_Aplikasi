class ParkingSession {
  const ParkingSession({
    required this.sessionId,
    required this.userId,
    required this.vehicleId,
    required this.locationId,
    required this.locationName,
    required this.locationAddress,
    required this.vehicleName,
    required this.plateNumber,
    required this.status,
    this.entryTime,
    required this.durationHours,
    required this.totalPrice,
    required this.pricePerHour,
    required this.createdAt,
  });

  final String sessionId;
  final String userId;
  final String vehicleId;
  final String locationId;
  final String locationName;
  final String locationAddress;
  final String vehicleName;
  final String plateNumber;
  final String status;

  /// Diisi saat kendaraan terdeteksi lewat alat.
  final DateTime? entryTime;

  final int durationHours;
  final double totalPrice;
  final double pricePerHour;
  final DateTime createdAt;

  bool get isPending => status == 'pending';

  /// Kendaraan sudah masuk area parkir; durasi parkir dihitung dari [entryTime].
  bool get isParkedActive => status == 'aktif';

  /// Masih punya slot di UI Beranda (belum selesai).
  bool get isOngoing => isPending || isParkedActive;

  bool get isCancelled => status == 'batal';
  bool get isCompleted => status == 'selesai';

  bool get canCancel => isOngoing;
}

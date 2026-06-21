/// Satu baris riwayat parkir untuk layar Riwayat (sudah dipetakan dari `parking_sessions`).
class ParkingHistoryListItem {
  const ParkingHistoryListItem({
    required this.sessionId,
    required this.sessionStatus,
    required this.locationName,
    required this.plateNumber,
    required this.timeLabel,
    required this.totalPriceFormatted,
  });

  final String sessionId;

  /// Nilai mentah `parking_sessions.status` (mis. `pending`, `aktif`, `selesai`).
  final String sessionStatus;

  final String locationName;
  final String plateNumber;

  /// Teks kedua di kartu (mis. waktu masuk / rentang waktu).
  final String timeLabel;

  final String totalPriceFormatted;
}

/// Hasil pengelompokan untuk tiga tab: Aktif, Selesai, Batal.
class ParkingHistorySnapshot {
  const ParkingHistorySnapshot({
    required this.aktif,
    required this.selesai,
  });

  final List<ParkingHistoryListItem> aktif;
  final List<ParkingHistoryListItem> selesai;
}

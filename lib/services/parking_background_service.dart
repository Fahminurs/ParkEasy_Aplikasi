import 'dart:async';
import 'dart:ui';

import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ─── Konstanta ────────────────────────────────────────────────────────────────

const _channelId = 'park_easy_parking';
const _channelName = 'Parkir Aktif';
const _notifId = 888;
const _keyEntryTime = 'parking_entry_time';
const _keyPricePerHour = 'parking_price_per_hour';

// ─── Entry Point Background Isolate ──────────────────────────────────────────

/// Fungsi ini berjalan di isolate terpisah (background).
/// HARUS berupa top-level function dengan @pragma.
@pragma('vm:entry-point')
Future<void> onParkingServiceStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();

  // ── Fungsi helper format rupiah ────────────────────────────────────────────
  String formatRupiah(int value) {
    final s = value.toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final idxFromEnd = s.length - i;
      b.write(s[i]);
      if (idxFromEnd > 1 && idxFromEnd % 3 == 1) b.write('.');
    }
    return b.toString();
  }

  // ── Fungsi update notifikasi ───────────────────────────────────────────────
  Future<void> updateNotification() async {
    await prefs.reload(); // Sinkronisasi data dari main isolate
    final entryTimeStr = prefs.getString(_keyEntryTime);
    if (entryTimeStr == null) {
      service.stopSelf();
      return;
    }

    final entryTime = DateTime.tryParse(entryTimeStr);
    if (entryTime == null) {
      service.stopSelf();
      return;
    }

    final pricePerHour = prefs.getDouble(_keyPricePerHour) ?? 0.0;
    final diff = DateTime.now().difference(entryTime);

    final hours = diff.inHours;
    final mins = diff.inMinutes % 60;
    final totalHoursForBilling = (diff.inMinutes / 60.0).ceil();
    final actualHours = totalHoursForBilling < 1 ? 1 : totalHoursForBilling;
    final bill = (actualHours * pricePerHour).toInt();

    final title = '🅿️ Parkir Aktif — ${hours}j ${mins}m';
    final content = 'Estimasi tagihan: Rp ${formatRupiah(bill)}';

    if (service is AndroidServiceInstance) {
      service.setForegroundNotificationInfo(title: title, content: content);
    }
  }

  // Update langsung saat service baru mulai
  await updateNotification();

  // Update setiap 1 menit
  Timer.periodic(const Duration(minutes: 1), (_) async {
    await updateNotification();
  });

  // Dengarkan perintah dari main isolate
  service.on('refresh').listen((_) async => updateNotification());
  service.on('stop').listen((_) => service.stopSelf());
}

// ─── Public API ───────────────────────────────────────────────────────────────

class ParkingBackgroundService {
  ParkingBackgroundService._();

  /// Inisialisasi notifikasi channel & konfigurasi service.
  /// Panggil sekali di main() sebelum runApp().
  static Future<void> initialize() async {
    // Buat Android notification channel
    final localNotif = FlutterLocalNotificationsPlugin();
    await localNotif
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelId,
            _channelName,
            description: 'Notifikasi durasi dan tagihan sesi parkir aktif',
            importance: Importance.low, // Low = tidak bunyi, tidak vibrate
            enableVibration: false,
            playSound: false,
            showBadge: false,
          ),
        );

    // Konfigurasi background service
    final service = FlutterBackgroundService();
    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onParkingServiceStart,
        autoStart: false,
        isForegroundMode: true,
        notificationChannelId: _channelId,
        initialNotificationTitle: '🅿️ Parkir Aktif',
        initialNotificationContent: 'Menghitung durasi parkir...',
        foregroundServiceNotificationId: _notifId,
      ),
      iosConfiguration: IosConfiguration(autoStart: false),
    );
  }

  /// Minta izin notifikasi (Android 13+).
  static Future<void> requestNotificationPermission() async {
    final localNotif = FlutterLocalNotificationsPlugin();
    await localNotif
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  /// Mulai background service dengan data sesi parkir.
  static Future<void> startParkingTimer({
    required DateTime entryTime,
    required double pricePerHour,
  }) async {
    // Simpan data ke SharedPreferences agar bisa diakses background isolate
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyEntryTime, entryTime.toUtc().toIso8601String());
    await prefs.setDouble(_keyPricePerHour, pricePerHour);

    final service = FlutterBackgroundService();
    final isRunning = await service.isRunning();
    if (isRunning) {
      // Service sudah jalan — minta refresh data saja
      service.invoke('refresh');
    } else {
      await service.startService();
    }
  }

  /// Hentikan background service & hapus notifikasi.
  static Future<void> stopParkingTimer() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyEntryTime);
    await prefs.remove(_keyPricePerHour);

    final service = FlutterBackgroundService();
    if (await service.isRunning()) {
      service.invoke('stop');
    }
  }

  /// Cek apakah service sedang berjalan.
  static Future<bool> isRunning() async {
    return FlutterBackgroundService().isRunning();
  }
}

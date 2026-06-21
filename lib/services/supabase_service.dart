import 'dart:typed_data';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/parking_session.dart';
import '../models/parking_history_item.dart';
import '../models/parking_location_item.dart';
import '../models/registered_vehicle.dart';

enum _HistoryBucket { aktif, selesai }

/// Centralized service for Supabase Auth & data operations.
class SupabaseService {
  SupabaseService._();
  static final instance = SupabaseService._();

  final _client = Supabase.instance.client;
  static const defaultAvatarUrl = 'assets/image/Foto Profil/user.png';

  // ─── Google OAuth Client IDs ────────────────────────────────────────
  static const _webClientId =
      '108228022441-hg574e4tk1d3o8dpk5p0cfua8cnj9sek.apps.googleusercontent.com';

  // ─── Auth ───────────────────────────────────────────────────────────

  /// Email + password sign in.
  Future<AuthResponse> signInWithEmail(String email, String password) {
    return _client.auth.signInWithPassword(email: email, password: password);
  }

  /// Email + password sign up.
  Future<AuthResponse> signUpWithEmail(
    String email,
    String password, {
    Map<String, dynamic>? metadata,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: metadata,
    );
    // Create profile + wallet in app code (no DB trigger needed).
    if (response.user != null) {
      await ensureUserProfile(
        response.user!.id,
        fullName: metadata?['full_name'] as String? ?? '',
        email: email,
        avatarUrl: null,
      );
    }
    return response;
  }

  /// Native Google Sign-In → Supabase session.
  Future<AuthResponse> signInWithGoogle() async {
    final googleSignIn = GoogleSignIn(serverClientId: _webClientId);
    final googleUser = await googleSignIn.signIn();

    if (googleUser == null) {
      throw const AuthException('Google sign-in dibatalkan.');
    }

    final googleAuth = await googleUser.authentication;
    final idToken = googleAuth.idToken;
    final accessToken = googleAuth.accessToken;

    if (idToken == null) {
      throw const AuthException('Tidak dapat memperoleh ID Token dari Google.');
    }

    final response = await _client.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      accessToken: accessToken,
    );

    // Create profile + wallet for new Google users.
    if (response.user != null) {
      await ensureUserProfile(
        response.user!.id,
        fullName: googleUser.displayName ?? '',
        email: googleUser.email,
        avatarUrl: googleUser.photoUrl,
      );
    }
    return response;
  }

  /// Ensures a row exists in `public.users` and `public.wallets`.
  /// Safe to call multiple times (uses upsert / ON CONFLICT).
  Future<void> ensureUserProfile(
    String userId, {
    required String fullName,
    required String email,
    String? avatarUrl,
  }) async {
    final normalizedAvatarUrl = (avatarUrl != null && avatarUrl.trim().isNotEmpty)
        ? avatarUrl.trim()
        : null;

    // Upsert user profile
    await _client.from('users').upsert({
      'user_id': userId,
      'full_name': fullName.isNotEmpty ? fullName : 'User',
      'email': email,
      'avatar_url': normalizedAvatarUrl,
    }, onConflict: 'user_id');

    // Upsert wallet
    await _client.from('wallets').upsert({
      'user_id': userId,
    }, onConflict: 'user_id');
  }

  /// Ensure existing users also have default avatar when missing (Disabled).
  Future<void> ensureDefaultAvatarIfMissing(String userId) async {
    // No longer setting default avatar to let the UI fallback to Icon(Icons.person)
    return;
  }

  bool isCurrentUserGoogleProvider() {
    final user = _client.auth.currentUser;
    if (user == null) return false;

    final provider = user.appMetadata['provider']?.toString().toLowerCase();
    if (provider == 'google') return true;

    final providers = user.appMetadata['providers'];
    if (providers is List) {
      return providers.map((p) => p.toString().toLowerCase()).contains('google');
    }

    return false;
  }

  /// Sign out from both Supabase and Google.
  Future<void> signOut() async {
    await _client.auth.signOut();
    try {
      final googleSignIn = GoogleSignIn(serverClientId: _webClientId);
      await googleSignIn.signOut();
    } catch (_) {
      // Google sign-out may fail if user didn't sign in with Google – ignore.
    }
  }

  // ─── Data ───────────────────────────────────────────────────────────

  /// Fetch the public user profile.
  Future<Map<String, dynamic>> fetchUserProfile(String userId) async {
    final data = await _client
        .from('users')
        .select()
        .eq('user_id', userId)
        .single();
    return data;
  }

  /// Update user profile fields (full_name, phone, country_code, avatar_url).
  Future<void> updateUserProfile(
    String userId, {
    String? fullName,
    String? phone,
    String? countryCode,
    String? avatarUrl,
  }) async {
    final updates = <String, dynamic>{
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (fullName != null) updates['full_name'] = fullName;
    if (phone != null) updates['phone'] = phone;
    if (countryCode != null) updates['country_code'] = countryCode;
    if (avatarUrl != null) updates['avatar_url'] = avatarUrl;

    await _client.from('users').update(updates).eq('user_id', userId);
  }

  /// Simpan perubahan dari layar Edit Profil (nama, telepon, kode negara, foto opsional).
  Future<void> saveUserProfileFromEdit(
    String userId, {
    required String fullName,
    required String phone,
    required String countryCode,
    String? newAvatarUrlIfUploaded,
  }) async {
    final updates = <String, dynamic>{
      'full_name': fullName,
      'phone': phone.trim().isEmpty ? null : phone.trim(),
      'country_code': countryCode,
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (newAvatarUrlIfUploaded != null) {
      updates['avatar_url'] = newAvatarUrlIfUploaded;
    }
    await _client.from('users').update(updates).eq('user_id', userId);
  }

  /// Unggah foto profil ke bucket Storage `avatars` (buat bucket + policy publik baca di Supabase).
  /// Mengembalikan URL publik atau `null` jika gagal.
  Future<String?> uploadProfileAvatarBytes(
    String userId,
    Uint8List bytes, {
    required String extension,
  }) async {
    const bucket = 'avatars';
    var ext = extension.toLowerCase().replaceAll('.', '');
    if (!['jpg', 'jpeg', 'png', 'webp'].contains(ext)) ext = 'jpg';
    final path =
        '$userId/profile_${DateTime.now().millisecondsSinceEpoch}.$ext';
    final contentType = ext == 'png'
        ? 'image/png'
        : ext == 'webp'
            ? 'image/webp'
            : 'image/jpeg';
    try {
      await _client.storage.from(bucket).uploadBinary(
        path,
        bytes,
        fileOptions: FileOptions(
          contentType: contentType,
          upsert: true,
        ),
      );
      return _client.storage.from(bucket).getPublicUrl(path);
    } catch (_) {
      return null;
    }
  }

  /// Fetch all vehicles for a user.
  Future<List<RegisteredVehicle>> fetchUserVehicles(String userId) async {
    final data = await _client
        .from('vehicles')
        .select()
        .eq('user_id', userId)
        .order('created_at');

    return data
        .map<RegisteredVehicle>(
          (v) => RegisteredVehicle(
            id: v['vehicle_id'] as String,
            plate: v['plate_number'] as String,
            name: v['vehicle_name'] as String,
            description: (v['description'] as String?) ?? '',
          ),
        )
        .toList();
  }

  /// Update an existing vehicle by vehicle_id.
  Future<void> updateVehicle(
    String vehicleId, {
    required String plate,
    required String name,
    required String description,
  }) async {
    await _client.from('vehicles').update({
      'plate_number': plate,
      'vehicle_name': name,
      'description': description,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('vehicle_id', vehicleId);
  }

  /// Status Sesi yang boleh dihapus dulu agar FK `Sessions` tidak memblokir
  /// penghapusan kendaraan (DB memakai `ON DELETE RESTRICT` tanpa memandang status).
  static const _vehicleDeleteReleaseSessionStatuses = ['batal', 'selesai'];

  /// Delete a vehicle by vehicle_id.
  ///
  /// Menghapus terlebih dahulu Sesi berstatus [batal] atau [selesai] untuk
  /// kendaraan ini, lalu menghapus baris di `vehicles`.
  Future<void> deleteVehicle(String vehicleId) async {
    await _client
        .from('parking_sessions')
        .delete()
        .eq('vehicle_id', vehicleId)
        .inFilter('status', _vehicleDeleteReleaseSessionStatuses);
    await _client.from('vehicles').delete().eq('vehicle_id', vehicleId);
  }

  /// Pesan untuk SnackBar saat hapus kendaraan gagal (mis. FK `Sessions` → RESTRICT).
  static String vehicleDeleteErrorMessageForUser(Object error) {
    if (error is PostgrestException) {
      final msg = error.message.toLowerCase();
      final code = error.code;
      if (code == '23503' ||
          msg.contains('foreign key') ||
          msg.contains('violates foreign key')) {
        return 'Tidak bisa menghapus kendaraan: masih ada Sesi aktif atau '
            'yang menunggu (pending). Batalkan atau selesaikan dulu, lalu coba lagi.';
      }
      if (code == '42501' || msg.contains('permission denied')) {
        return 'Akses ditolak saat menghapus kendaraan. Coba login ulang.';
      }
      if (error.message.trim().isNotEmpty) return error.message;
    }
    final s = error.toString();
    final clean =
        s.startsWith('Exception: ') ? s.substring('Exception: '.length) : s;
    final t = clean.trim();
    return t.isEmpty ? 'Gagal menghapus kendaraan. Coba lagi.' : t;
  }

  /// Insert a new vehicle and return the created RegisteredVehicle (with id).
  Future<RegisteredVehicle> insertVehicle(
    String userId, {
    required String plate,
    required String name,
    required String description,
  }) async {
    final row = await _client
        .from('vehicles')
        .insert({
          'user_id': userId,
          'plate_number': plate,
          'vehicle_name': name,
          'description': description,
        })
        .select()
        .single();
    return RegisteredVehicle(
      id: row['vehicle_id'] as String,
      plate: row['plate_number'] as String,
      name: row['vehicle_name'] as String,
      description: (row['description'] as String?) ?? '',
    );
  }

  /// Insert multiple vehicles at once.
  Future<void> insertVehicles(
    String userId,
    List<RegisteredVehicle> vehicles,
  ) async {
    if (vehicles.isEmpty) return;
    final rows = vehicles
        .map(
          (v) => {
            'user_id': userId,
            'plate_number': v.plate,
            'vehicle_name': v.name,
            'description': v.description,
          },
        )
        .toList();
    await _client.from('vehicles').insert(rows);
  }

  /// Memeriksa apakah ada plat nomor yang sudah terdaftar di database.
  /// Mengembalikan daftar plat nomor yang sudah ada.
  Future<List<String>> checkExistingPlates(List<String> plates) async {
    if (plates.isEmpty) return [];
    final data = await _client
        .from('vehicles')
        .select('plate_number')
        .inFilter('plate_number', plates);

    return data.map<String>((row) => row['plate_number'] as String).toList();
  }

  /// Lokasi parkir aktif beserta perkiraan slot kosong (status `available`).
  Future<List<ParkingLocationItem>> fetchParkingLocations() async {
    final rows = await _client.from('parking_locations').select('''
          location_id,
          name,
          address,
          latitude,
          longitude,
          price_per_hour,
          total_slots,
          is_active
        ''').eq('is_active', true).order('name');

    final slotsRaw = await _client.from('parking_slots').select('status');
    int availableGlobal = 0;
    for (final s in slotsRaw as List<dynamic>) {
      final st = (s['status']?.toString() ?? '').toLowerCase();
      if (st == 'tersedia' || st == 'available') {
        availableGlobal++;
      }
    }

    final list = rows as List<dynamic>;
    return list.map((raw) {
      final row = Map<String, dynamic>.from(raw as Map);
      
      final totalSlots = (row['total_slots'] as num?)?.toInt() ?? 0;
      final lat = (row['latitude'] as num?)?.toDouble() ?? 0;
      final lng = (row['longitude'] as num?)?.toDouble() ?? 0;
      final price = (row['price_per_hour'] as num?)?.toInt() ?? 0;

      return ParkingLocationItem(
        locationId: row['location_id'].toString(),
        name: row['name'] as String? ?? '',
        address: row['address'] as String? ?? '',
        latitude: lat,
        longitude: lng,
        pricePerHour: price,
        totalSlots: totalSlots,
        availableSlots: availableGlobal,
        hasSlotBreakdown: true,
      );
    }).toList();
  }

  /// Fetch all zones and their respective parking slots for a given location.
  Future<List<Map<String, dynamic>>> fetchZonesAndSlots(String locationId) async {
    final response = await _client
        .from('parking_slots')
        .select('slot_code, status')
        .order('slot_code');
    
    final Map<String, List<Map<String, dynamic>>> grouped = {};
    for (var raw in response as List<dynamic>) {
      final row = Map<String, dynamic>.from(raw as Map);
      final slotCode = row['slot_code']?.toString() ?? '';
      
      String zone = 'ZONA UMUM';
      if (slotCode.isNotEmpty) {
        zone = 'ZONA ${slotCode[0].toUpperCase()}';
      }

      if (!grouped.containsKey(zone)) {
        grouped[zone] = [];
      }
      grouped[zone]!.add({
        'slot_code': slotCode,
        'status': row['status'],
      });
    }

    return grouped.entries.map((e) => {
      'zone_name': e.key,
      'parking_slots': e.value,
    }).toList();
  }

  /// Fetch wallet balance for a user. Creates the wallet if it doesn't exist.
  Future<double> fetchWalletBalance(String userId) async {
    final data = await _client
        .from('wallets')
        .select('balance')
        .eq('user_id', userId)
        .maybeSingle();

    if (data == null) {
      await _client.from('wallets').upsert(
        {'user_id': userId},
        onConflict: 'user_id',
      );
      return 0.0;
    }

    return double.tryParse(data['balance'].toString()) ?? 0.0;
  }

  /// Sesi berjalan untuk **kendaraan** tertentu: `pending` (belum masuk parkir)
  /// atau `aktif` (sudah lewat alat — `entry_time` terisi, durasi parkir dihitung).
  Future<ParkingSession?> fetchActiveSessionForVehicle(
    String userId,
    String vehicleId,
  ) async {
    final data = await _client
        .from('parking_sessions')
        .select('''
          session_id,
          user_id,
          vehicle_id,
          location_id,
          status,
          entry_time,
          duration_hours,
          total_price,
          created_at,
          parking_locations (
            name,
            address,
            price_per_hour
          ),
          vehicles (
            vehicle_name,
            plate_number
          )
        ''')
        .eq('user_id', userId)
        .eq('vehicle_id', vehicleId)
        .inFilter('status', ['pending', 'aktif'])
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();

    if (data == null) return null;
    return _mapParkingSession(Map<String, dynamic>.from(data));
  }

  Future<ParkingSession?> fetchSessionById(String sessionId) async {
    final data = await _client
        .from('parking_sessions')
        .select('''
          session_id,
          user_id,
          vehicle_id,
          location_id,
          status,
          entry_time,
          duration_hours,
          total_price,
          created_at,
          parking_locations (
            name,
            address,
            price_per_hour
          ),
          vehicles (
            vehicle_name,
            plate_number
          )
        ''')
        .eq('session_id', sessionId)
        .maybeSingle();

    if (data == null) return null;
    return _mapParkingSession(Map<String, dynamic>.from(data));
  }

  /// Pesan singkat untuk UI dari error Sesi (PostgREST / Exception).
  static String sessionErrorMessageForUser(Object error) {
    if (error is PostgrestException) {
      return _userMessageForSessionPostgrest(error);
    }
    final s = error.toString();
    final clean =
        s.startsWith('Exception: ') ? s.substring('Exception: '.length) : s;
    return clean.trim().isEmpty ? 'Gagal membuat Session.' : clean;
  }

  static String _userMessageForSessionPostgrest(PostgrestException e) {
    final msg = e.message;
    final lower = msg.toLowerCase();
    // Enum DB belum punya label 'pending' — migrasi enum belum dijalankan di Supabase.
    if (e.code == '22P02' &&
        lower.contains('session_status') &&
        lower.contains('pending')) {
      return 'Status Sesi "pending" belum ada di database. '
          'Di Supabase → SQL Editor jalankan: '
          'ALTER TYPE public.session_status ADD VALUE IF NOT EXISTS \'pending\';';
    }
    final notNullViolation = lower.contains('null value') &&
        lower.contains('not-null constraint');
    if (lower.contains('entry_time') && notNullViolation) {
      return 'Reservasi gagal: kolom entry_time di database masih NOT NULL. '
          'Jalankan migrasi SQL (entry_time boleh NULL untuk status pending) di Supabase '
          'atau hubungi admin.';
    }
    if (lower.contains('slot_id') && notNullViolation) {
      return 'Reservasi gagal: kolom slot_id di database wajib diisi. '
          'Jalankan migrasi SQL (slot_id boleh NULL) di Supabase atau hubungi admin.';
    }
    if (notNullViolation) {
      return 'Reservasi gagal: ada kolom wajib (NOT NULL) yang tidak terisi. '
          'Pastikan migrasi SQL terbaru sudah dijalankan di Supabase (entry_time nullable, '
          'enum pending, slot_id nullable jika ada) atau hubungi admin.';
    }
    if (e.code == '42501' || lower.contains('permission denied')) {
      return 'Akses ditolak saat membuat reservasi. Coba login ulang.';
    }
    if (lower.contains('invalid input syntax for type uuid')) {
      return 'Data lokasi atau kendaraan tidak valid. Muat ulang halaman lalu coba lagi.';
    }
    if (msg.trim().isNotEmpty) return msg;
    return 'Gagal membuat Session.';
  }

  Future<void> finishParking(String sessionId) async {
    final sessionRaw = await _client
        .from('parking_sessions')
        .select('user_id, status, entry_time, parking_locations(price_per_hour)')
        .eq('session_id', sessionId)
        .single();

    final status = sessionRaw['status']?.toString();
    if (status != 'aktif') {
      throw Exception('Parkir tidak sedang aktif.');
    }

    final entryRaw = sessionRaw['entry_time'];
    if (entryRaw == null) {
      throw Exception('Waktu masuk tidak valid.');
    }
    final entryTime = DateTime.tryParse(entryRaw.toString())?.toLocal();
    if (entryTime == null) {
      throw Exception('Gagal membaca waktu masuk.');
    }

    final userId = sessionRaw['user_id'].toString();
    final loc = Map<String, dynamic>.from((sessionRaw['parking_locations'] as Map?) ?? const {});
    final pricePerHour = double.tryParse(loc['price_per_hour'].toString()) ?? 0.0;

    final now = DateTime.now();
    final diff = now.difference(entryTime);
    final hours = (diff.inMinutes / 60.0).ceil();
    final actualHours = hours < 1 ? 1 : hours;
    final totalCost = actualHours * pricePerHour;

    final walletRow = await _client
        .from('wallets')
        .select('wallet_id, balance')
        .eq('user_id', userId)
        .single();
    final balance = double.tryParse(walletRow['balance'].toString()) ?? 0.0;
    final walletId = walletRow['wallet_id'].toString();

    if (balance < totalCost) {
      throw Exception('Saldo tidak cukup. Silakan top up.');
    }

    await _client.from('wallets').update({
      'balance': balance - totalCost,
      'updated_at': now.toIso8601String(),
    }).eq('user_id', userId);

    var needsWalletRollback = true;
    try {
      await _client.from('parking_sessions').update({
        'status': 'selesai',
        'exit_time': now.toUtc().toIso8601String(),
        'duration_hours': actualHours,
        'total_price': totalCost,
        'updated_at': now.toUtc().toIso8601String(),
      }).eq('session_id', sessionId);
      
      await _client.from('transactions').insert({
        'wallet_id': walletId,
        'session_id': sessionId,
        'transaction_type': 'payment',
        'amount': totalCost,
        'status': 'success',
        'description': 'Pembayaran parkir selesai',
      });
      needsWalletRollback = false;
    } catch (e) {
      if (needsWalletRollback) {
        await _client.from('wallets').update({
          'balance': balance,
          'updated_at': now.toIso8601String(),
        }).eq('user_id', userId);
      }
      rethrow;
    }
  }

  ParkingSession _mapParkingSession(Map<String, dynamic> row) {
    final location = Map<String, dynamic>.from(
      (row['parking_locations'] as Map?) ?? const {},
    );
    final vehicle = Map<String, dynamic>.from(
      (row['vehicles'] as Map?) ?? const {},
    );
    return ParkingSession(
      sessionId: row['session_id'].toString(),
      userId: row['user_id'].toString(),
      vehicleId: row['vehicle_id'].toString(),
      locationId: row['location_id'].toString(),
      locationName: location['name'] as String? ?? 'Lokasi Parkir',
      locationAddress: location['address'] as String? ?? '-',
      vehicleName: vehicle['vehicle_name'] as String? ?? 'Kendaraan',
      plateNumber: vehicle['plate_number'] as String? ?? '-',
      status: row['status']?.toString() ?? 'pending',
      entryTime: row['entry_time'] == null
          ? null
          : DateTime.tryParse(row['entry_time'].toString()),
      durationHours: (row['duration_hours'] as num?)?.toInt() ?? 1,
      totalPrice: double.tryParse(row['total_price'].toString()) ?? 0.0,
      pricePerHour: double.tryParse(location['price_per_hour'].toString()) ?? 0.0,
      createdAt: DateTime.tryParse(row['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  // ─── Riwayat parkir ───────────────────────────────────────────────────

  /// Mengambil sesi user lalu mengelompokkan:
  /// - **Aktif**: `status` = `pending` atau `aktif`.
  /// - **Selesai**: `status` = `selesai`.
  Future<ParkingHistorySnapshot> fetchParkingHistory(String userId) async {
    final raw = await _client
        .from('parking_sessions')
        .select('''
          session_id,
          status,
          entry_time,
          exit_time,
          created_at,
          total_price,
          parking_locations ( name, price_per_hour ),
          vehicles ( plate_number )
        ''')
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    final rows = (raw as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    final aktif = <ParkingHistoryListItem>[];
    final selesai = <ParkingHistoryListItem>[];

    for (final row in rows) {
      final st = row['status']?.toString() ?? '';
      if (st == 'pending' || st == 'aktif') {
        aktif.add(_mapParkingHistoryRow(row, _HistoryBucket.aktif));
      } else if (st == 'selesai') {
        selesai.add(_mapParkingHistoryRow(row, _HistoryBucket.selesai));
      }
    }

    return ParkingHistorySnapshot(aktif: aktif, selesai: selesai);
  }

  ParkingHistoryListItem _mapParkingHistoryRow(
    Map<String, dynamic> row,
    _HistoryBucket bucket,
  ) {
    final loc = Map<String, dynamic>.from(
      (row['parking_locations'] as Map?) ?? const {},
    );
    final veh = Map<String, dynamic>.from(
      (row['vehicles'] as Map?) ?? const {},
    );
    final locationName = loc['name'] as String? ?? 'Lokasi parkir';
    final plate = veh['plate_number'] as String? ?? '—';

    final entryRaw = row['entry_time'];
    final entry = entryRaw == null
        ? null
        : DateTime.tryParse(entryRaw.toString())?.toLocal();
    final created = DateTime.tryParse(row['created_at']?.toString() ?? '')
            ?.toLocal() ??
        DateTime.now();

    final price = row['total_price'];
    num priceNum = price is num
        ? price
        : (double.tryParse(price?.toString() ?? '0') ?? 0);

    if (bucket == _HistoryBucket.aktif && entry != null) {
      final pricePerHour =
          (loc['price_per_hour'] as num?)?.toDouble() ?? 0.0;
      final diff = DateTime.now().difference(entry);
      final hours = (diff.inMinutes / 60.0).ceil();
      final actualHours = hours < 1 ? 1 : hours;
      priceNum = actualHours * pricePerHour;
    }

    String timeLabel;
    switch (bucket) {
      case _HistoryBucket.selesai:
        timeLabel = entry != null
            ? _formatIndonesianDateTime(entry)
            : _formatIndonesianDateTime(created);
      case _HistoryBucket.aktif:
        timeLabel = entry != null
            ? _formatIndonesianDateTime(entry)
            : 'Parkir Aktif ${_formatIndonesianDateTime(created)}';
    }

    return ParkingHistoryListItem(
      sessionId: row['session_id'].toString(),
      sessionStatus: row['status']?.toString() ?? '',
      locationName: locationName,
      plateNumber: plate,
      timeLabel: timeLabel,
      totalPriceFormatted: _formatIdr(priceNum),
    );
  }

  static String _formatIdr(num value) {
    final v = value.round().abs();
    final s = v.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return value.isNegative ? '-Rp $buf' : 'Rp $buf';
  }

  static const _monthShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static String _two(int n) => n < 10 ? '0$n' : '$n';

  static String _formatIndonesianDateTime(DateTime dt) {
    final local = dt.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(local.year, local.month, local.day);
    final diffDays = today.difference(d).inDays;
    final hm = '${_two(local.hour)}:${_two(local.minute)}';
    if (diffDays == 0) return 'Hari ini, $hm';
    if (diffDays == 1) return 'Kemarin, $hm';
    return '${local.day} ${_monthShort[local.month - 1]} ${local.year}, $hm';
  }

  // ─── Midtrans ────────────────────────────────────────────────────────

  /// Create Midtrans Snap token for top-up.
  /// Returns { snap_token, snap_url, transaction_id, order_id }
  Future<Map<String, dynamic>> createMidtransToken(int amount) async {
    final response = await _client.functions.invoke(
      'create-midtrans-token',
      body: {'amount': amount},
    );
    if (response.data == null) {
      throw Exception('Gagal membuat token pembayaran Midtrans');
    }
    final data = Map<String, dynamic>.from(response.data as Map);
    if (data.containsKey('error')) {
      throw Exception(data['error']);
    }
    return data;
  }

  /// Confirm top-up after Midtrans WebView callback.
  /// Returns true if payment was successful.
  Future<bool> confirmTopUp({
    required String transactionId,
    required String orderId,
  }) async {
    final response = await _client.functions.invoke(
      'confirm-topup',
      body: {
        'transaction_id': transactionId,
        'order_id': orderId,
      },
    );
    if (response.data == null) return false;
    final data = Map<String, dynamic>.from(response.data as Map);
    return data['success'] == true;
  }
}


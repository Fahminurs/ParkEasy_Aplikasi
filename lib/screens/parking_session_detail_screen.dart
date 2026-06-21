import 'dart:async';

import 'package:flutter/material.dart';

import '../models/parking_session.dart';
import '../services/supabase_service.dart';
import '../widgets/live_duration_text.dart';

class ParkingSessionDetailScreen extends StatefulWidget {
  const ParkingSessionDetailScreen({
    super.key,
    required this.initialSession,
  });

  final ParkingSession initialSession;

  @override
  State<ParkingSessionDetailScreen> createState() => _ParkingSessionDetailScreenState();
}

class _ParkingSessionDetailScreenState extends State<ParkingSessionDetailScreen> {
  late ParkingSession _session;
  bool _isFinishing = false;
  Timer? _parkDurationTicker;

  @override
  void initState() {
    super.initState();
    _session = widget.initialSession;
    _startParkDurationTickerIfNeeded();
  }

  @override
  void dispose() {
    _parkDurationTicker?.cancel();
    super.dispose();
  }

  void _startParkDurationTickerIfNeeded() {
    _parkDurationTicker?.cancel();
    if (_session.isParkedActive && _session.entryTime != null) {
      _parkDurationTicker = Timer.periodic(const Duration(seconds: 30), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  String _formatRupiah(double amount) {
    final value = amount.toInt().toString();
    final b = StringBuffer();
    for (var i = 0; i < value.length; i++) {
      final indexFromEnd = value.length - i;
      b.write(value[i]);
      if (indexFromEnd > 1 && indexFromEnd % 3 == 1) b.write('.');
    }
    return b.toString();
  }

  String _formatDateTime(DateTime value) {
    final d = value.toLocal();
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final yyyy = d.year.toString();
    final hh = d.hour.toString().padLeft(2, '0');
    final min = d.minute.toString().padLeft(2, '0');
    return '$dd/$mm/$yyyy $hh:$min';
  }



  Color _statusColor() {
    switch (_session.status) {
      case 'batal':
        return const Color(0xFFFF6B6B);
      case 'selesai':
        return const Color(0xFF00D4FF);
      case 'pending':
        return const Color(0xFFFFC857);
      case 'aktif':
        return const Color(0xFF22C55E);
      default:
        return const Color(0xFF94A3B8);
    }
  }

  String _statusLabel() {
    switch (_session.status) {
      case 'batal':
        return 'Batal';
      case 'selesai':
        return 'Selesai';
      case 'pending':
        return 'Pending';
      case 'aktif':
        return 'Aktif';
      default:
        return _session.status;
    }
  }

  double _currentLiveBill() {
    if (_session.entryTime == null) return 0.0;
    final diff = DateTime.now().difference(_session.entryTime!);
    final hours = (diff.inMinutes / 60.0).ceil();
    final actualHours = hours < 1 ? 1 : hours;
    return actualHours * _session.pricePerHour;
  }

  Future<void> _finishParking() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF161B22),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Selesaikan Parkir?',
          style: TextStyle(color: Color(0xFFDFE2EB)),
        ),
        content: const Text(
          'Tagihan akan dipotong dari saldo dompet Anda.',
          style: TextStyle(color: Color(0xFF94A3B8), height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal', style: TextStyle(color: Color(0xFF94A3B8))),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF00D4FF),
              foregroundColor: const Color(0xFF0A0E14),
            ),
            child: const Text('Ya, Selesai & Bayar'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _isFinishing = true);
    try {
      await SupabaseService.instance.finishParking(_session.sessionId);
      if (!mounted) return;

      final updated = await SupabaseService.instance.fetchSessionById(_session.sessionId);
      
      setState(() {
        if (updated != null) _session = updated;
        _isFinishing = false;
      });
      _parkDurationTicker?.cancel();
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isFinishing = false);
      final msg = e.toString().contains('Saldo tidak cukup')
          ? 'Saldo tidak cukup. Silakan top up terlebih dahulu.'
          : 'Gagal menyelesaikan parkir. Coba lagi.';
          
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFF10141A);
    const surface = Color(0xFF161B22);
    const primary = Color(0xFF00D4FF);
    const onSurface = Color(0xFFDFE2EB);
    const muted = Color(0xFF94A3B8);

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: primary,
        elevation: 0,
        title: const Text('Detail Transaksi'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Reservasi Parkir',
                        style: TextStyle(
                          color: onSurface,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: _statusColor().withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: _statusColor().withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        _statusLabel(),
                        style: TextStyle(
                          color: _statusColor(),
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _DetailRow(label: 'ID Sesi', value: _session.sessionId),
                _DetailRow(label: 'Lokasi', value: _session.locationName),
                _DetailRow(label: 'Alamat', value: _session.locationAddress),
                _DetailRow(label: 'Kendaraan', value: _session.vehicleName),
                _DetailRow(label: 'Plat Nomor', value: _session.plateNumber),
                _DetailRow(
                  label: 'Waktu Masuk Area Parkir',
                  value: _session.entryTime == null
                      ? 'Belum tercatat — akan diisi otomatis saat kendaraan lewat alat Anda.'
                      : _formatDateTime(_session.entryTime!),
                ),
                if (_session.isParkedActive && _session.entryTime != null)
                  _DetailRow(
                    label: 'Lama Parkir (live)',
                    child: LiveDurationText(
                      entryTime: _session.entryTime!,
                      textStyle: const TextStyle(
                        color: Color(0xFF22C55E),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                        fontFamily: 'JetBrains Mono',
                      ),
                    ),
                  ),
                _DetailRow(
                  label: 'Total Biaya',
                  value: _session.isParkedActive
                      ? 'Rp ${_formatRupiah(_currentLiveBill())} (estimasi)'
                      : 'Rp ${_formatRupiah(_session.totalPrice)}',
                  valueColor: primary,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (_session.isParkedActive)
            SizedBox(
              height: 54,
              child: FilledButton(
                onPressed: _isFinishing ? null : _finishParking,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF8A2BE2),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                child: _isFinishing
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Selesai Parkir & Bayar',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
              ),
            )
          else if (!_session.isCompleted)
            const Text(
              'Hanya bisa selesai saat parkir aktif.',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted),
            ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    this.value,
    this.valueColor = const Color(0xFFDFE2EB),
    this.child,
  });

  final String label;
  final String? value;
  final Color valueColor;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 5),
          child ?? Text(
            value ?? '',
            style: TextStyle(
              color: valueColor,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

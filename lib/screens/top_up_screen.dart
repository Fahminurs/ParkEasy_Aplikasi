import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/supabase_service.dart';
import '../widgets/skeleton_box.dart';
import 'midtrans_webview_screen.dart';

class TopUpScreen extends StatefulWidget {
  const TopUpScreen({super.key});

  @override
  State<TopUpScreen> createState() => _TopUpScreenState();
}

class _TopUpScreenState extends State<TopUpScreen> {
  final _controller = TextEditingController(text: '0');

  int? _selectedPreset;
  bool _isLoading = false;
  bool _isPageLoading = true;

  static const _presets = <int>[
    10000,
    25000,
    50000,
    100000,
    300000,
    500000,
  ];

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1000), () {
      if (mounted) setState(() => _isPageLoading = false);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int get _amount {
    final digits = _controller.text.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits) ?? 0;
  }

  void _setAmount(int value) {
    final formatted = _formatRupiah(value);
    _controller.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  String _formatRupiah(int value) {
    final s = value.toString();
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

  Future<void> _handleTopUp() async {
    if (_amount <= 0 || _isLoading) return;
    setState(() => _isLoading = true);

    try {
      // 1. Buat Midtrans Snap token via Edge Function
      final result = await SupabaseService.instance.createMidtransToken(_amount);

      final snapToken = result['snap_token'] as String;
      final snapUrl = result['snap_url'] as String? ??
          'https://app.sandbox.midtrans.com/snap/v2/vtweb/$snapToken';
      final transactionId = result['transaction_id'] as String;
      final orderId = result['order_id'] as String;

      if (!mounted) return;

      // 2. Buka WebView Midtrans Snap
      final paymentResult = await Navigator.of(context).push<MidtransResult>(
        MaterialPageRoute(
          builder: (_) => MidtransWebViewScreen(snapUrl: snapUrl),
        ),
      );

      if (!mounted) return;

      // 3. Tangani hasil pembayaran
      if (paymentResult == MidtransResult.finish ||
          paymentResult == MidtransResult.cancelled ||
          paymentResult == null) {
        setState(() => _isLoading = true);
        final success = await SupabaseService.instance.confirmTopUp(
          transactionId: transactionId,
          orderId: orderId,
        );
        if (mounted) {
          if (success) {
            _showResultDialog(
              isSuccess: true,
              title: 'Pembayaran Berhasil!',
              message:
                  'Saldo sebesar Rp${_formatRupiah(_amount)} telah ditambahkan ke wallet kamu.',
            );
          } else {
            if (paymentResult == MidtransResult.finish) {
              _showResultDialog(
                isSuccess: false,
                title: 'Pembayaran Diproses',
                message:
                    'Pembayaran sedang diverifikasi. Saldo akan diperbarui otomatis.',
              );
            } else if (paymentResult == MidtransResult.cancelled) {
              _showResultDialog(
                isSuccess: false,
                title: 'Pembayaran Dibatalkan',
                message:
                    'Pembayaran belum terdeteksi berhasil. Jika sudah bayar, tunggu beberapa saat lalu cek saldo kembali.',
              );
            }
            // Jika paymentResult == null dan belum sukses, dianggap batal, tidak perlu dialog.
          }
        }
      } else if (paymentResult == MidtransResult.pending) {
        _showResultDialog(
          isSuccess: false,
          title: 'Pembayaran Pending',
          message: 'Pembayaran belum selesai. Selesaikan dalam waktu yang ditentukan.',
        );
      } else if (paymentResult == MidtransResult.error) {
        _showResultDialog(
          isSuccess: false,
          title: 'Pembayaran Gagal',
          message: 'Terjadi kesalahan. Silakan coba lagi.',
        );
      }
    } catch (e) {
      if (mounted) {
        _showResultDialog(
          isSuccess: false,
          title: 'Terjadi Kesalahan',
          message: e.toString().replaceAll('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showResultDialog({
    required bool isSuccess,
    required String title,
    required String message,
  }) {
    const primary = Color(0xFF00D4FF);
    const cardDark = Color(0xFF161D2F);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: cardDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: isSuccess
                      ? primary.withValues(alpha: 0.15)
                      : Colors.red.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isSuccess
                      ? Icons.check_circle_rounded
                      : Icons.info_rounded,
                  color: isSuccess ? primary : Colors.orangeAccent,
                  size: 40,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.65),
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    if (isSuccess) Navigator.of(context).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isSuccess ? primary : Colors.white10,
                    foregroundColor:
                        isSuccess ? const Color(0xFF0A0F1C) : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    isSuccess ? 'Selesai' : 'Tutup',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFF0A0F1C);
    const cardDark = Color(0xFF161D2F);
    const primary = Color(0xFF00D4FF);

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
              child: Row(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => Navigator.of(context).pop(),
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
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    'Top Up',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(width: 40),
                ],
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                child: _isPageLoading
                    ? const TopUpScreenSkeleton()
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
                        children: [
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: cardDark,
                              borderRadius: BorderRadius.circular(26),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  'Masukkan Nominal Saldo',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.7),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    const Text(
                                      'Rp',
                                      style: TextStyle(
                                        color: primary,
                                        fontSize: 24,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Flexible(
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(maxWidth: 220),
                                        child: TextField(
                                          controller: _controller,
                                          textAlign: TextAlign.center,
                                          keyboardType: TextInputType.number,
                                          inputFormatters: [
                                            FilteringTextInputFormatter.digitsOnly,
                                            _RupiahTextFormatter(onValue: (v) {
                                              final matchIndex = _presets.indexOf(v);
                                              setState(() {
                                                _selectedPreset =
                                                    matchIndex == -1 ? null : matchIndex;
                                              });
                                            }),
                                          ],
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 54,
                                            fontWeight: FontWeight.w900,
                                            height: 1.0,
                                          ),
                                          decoration: const InputDecoration(
                                            border: InputBorder.none,
                                            isDense: true,
                                            contentPadding: EdgeInsets.zero,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  height: 2,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.transparent,
                                        primary.withValues(alpha: 0.75),
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 22),
                                GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    mainAxisSpacing: 12,
                                    crossAxisSpacing: 12,
                                    childAspectRatio: 2.35,
                                  ),
                                  itemCount: _presets.length,
                                  itemBuilder: (context, index) {
                                    final value = _presets[index];
                                    final isActive = _selectedPreset == index;
                                    final borderColor = isActive
                                        ? primary.withValues(alpha: 0.4)
                                        : Colors.white.withValues(alpha: 0.10);
                                    final bgColor = Colors.white.withValues(alpha: 0.04);

                                    return InkWell(
                                      borderRadius: BorderRadius.circular(16),
                                      onTap: () {
                                        setState(() => _selectedPreset = index);
                                        _setAmount(value);
                                      },
                                      child: Container(
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: bgColor,
                                          borderRadius: BorderRadius.circular(16),
                                          border: Border.all(color: borderColor),
                                        ),
                                        child: Text(
                                          'Rp${_formatRupiah(value)}',
                                          style: TextStyle(
                                            color: Colors.white.withValues(alpha: 0.85),
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: primary.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: primary.withValues(alpha: 0.20)),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.info_outline_rounded, color: primary),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Saldo akan bertambah secara otomatis setelah pembayaran berhasil dikonfirmasi.',
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.80),
                                      fontSize: 12,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            if (!_isPageLoading)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
                child: SizedBox(
                  height: 64,
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: (_amount <= 0 || _isLoading) ? null : _handleTopUp,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: const Color(0xFF0A0F1C),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      elevation: 0,
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 26,
                            height: 26,
                            child: CircularProgressIndicator(
                              color: Color(0xFF0A0F1C),
                              strokeWidth: 3,
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Text(
                                'Isi Saldo',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              SizedBox(width: 10),
                              Icon(Icons.account_balance_wallet_rounded),
                            ],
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

class _RupiahTextFormatter extends TextInputFormatter {
  _RupiahTextFormatter({required this.onValue});

  final ValueChanged<int> onValue;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    final value = int.tryParse(digits) ?? 0;
    onValue(value);

    final formatted = _format(digits);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  String _format(String digits) {
    if (digits.isEmpty) return '0';
    final s = digits.replaceFirst(RegExp(r'^0+'), '');
    final str = s.isEmpty ? '0' : s;
    final b = StringBuffer();
    for (var i = 0; i < str.length; i++) {
      final indexFromEnd = str.length - i;
      b.write(str[i]);
      if (indexFromEnd > 1 && indexFromEnd % 3 == 1) {
        b.write('.');
      }
    }
    return b.toString();
  }
}

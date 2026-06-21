import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'login_screen.dart';

/// Flow Reset Password — 3 langkah:
///   Step 0 → Input email  → kirim OTP via resetPasswordForEmail
///   Step 1 → Verifikasi OTP 8 digit (berlaku 2 menit)
///   Step 2 → Buat password baru  → updateUser
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  // ─── Colors ─────────────────────────────────────────────────────────
  static const Color _background = Color(0xFF10141A);
  static const Color _surfaceContainer = Color(0xFF1C2026);
  static const Color _surfaceLowest = Color(0xFF0A0E14);
  static const Color _surfaceHighest = Color(0xFF31353C);
  static const Color _outline = Color(0xFF859398);
  static const Color _outlineVariant = Color(0xFF3C494E);
  static const Color _onSurface = Color(0xFFDFE2EB);
  static const Color _onSurfaceVariant = Color(0xFFBBC9CF);
  static const Color _primary = Color(0xFF00D4FF);
  static const Color _primaryLight = Color(0xFFA8E8FF);
  static const Color _onPrimary = Color(0xFF003642);
  static const Color _errorColor = Color(0xFFFFB4AB);

  // ─── Controllers ────────────────────────────────────────────────────
  final _emailController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // OTP — satu input field, 8 digit
  final _otpController = TextEditingController();
  final _otpFocusNode = FocusNode();

  // ─── State ──────────────────────────────────────────────────────────
  int _step = 0;
  bool _isLoading = false;
  bool _newPasswordVisible = false;
  bool _confirmPasswordVisible = false;

  // OTP countdown — 120 detik
  int _otpRemainingSeconds = 120;
  Timer? _otpTimer;

  @override
  void dispose() {
    _emailController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    _otpController.dispose();
    _otpFocusNode.dispose();
    _otpTimer?.cancel();
    super.dispose();
  }

  // ─── OTP Countdown ──────────────────────────────────────────────────
  void _startOtpCountdown() {
    _otpTimer?.cancel();
    _otpRemainingSeconds = 120;
    _otpTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) { timer.cancel(); return; }
      if (_otpRemainingSeconds <= 0) { timer.cancel(); return; }
      setState(() => _otpRemainingSeconds -= 1);
    });
  }

  String get _otpString => _otpController.text.trim();

  // ─── Step 0 — Kirim OTP ke email ────────────────────────────────────
  Future<void> _sendOtp() async {
    final email = _emailController.text.trim();
    if (!_isValidEmail(email)) {
      _showMessage('Masukkan email yang valid.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(email);
      if (!mounted) return;

      // Bersihkan field OTP sebelum masuk step 1
      _otpController.clear();
      _startOtpCountdown();
      setState(() {
        _step = 1;
        _isLoading = false;
      });
      _showMessage('Kode OTP dikirim ke $email. Berlaku 2 menit.');
    } on AuthException catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showMessage(e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showMessage('Gagal mengirim OTP. Periksa koneksi dan coba lagi.');
      }
    }
  }

  // ─── Kirim ulang OTP ────────────────────────────────────────────────
  Future<void> _resendOtp() async {
    _otpController.clear();
    setState(() => _isLoading = true);

    try {
      await Supabase.instance.client.auth
          .resetPasswordForEmail(_emailController.text.trim());
      if (!mounted) return;
      _startOtpCountdown();
      setState(() => _isLoading = false);
      _showMessage('OTP baru telah dikirim.');
    } on AuthException catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showMessage(e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showMessage('Gagal mengirim ulang OTP. Coba lagi.');
      }
    }
  }

  // ─── Step 1 — Verifikasi OTP ─────────────────────────────────────────
  Future<void> _verifyOtp() async {
    final otp = _otpString;
    if (otp.length != 8 || int.tryParse(otp) == null) {
      _showMessage('Masukkan 8 digit kode OTP.');
      return;
    }
    if (_otpRemainingSeconds <= 0) {
      _showMessage('OTP sudah kadaluarsa. Kirim ulang OTP.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      await Supabase.instance.client.auth.verifyOTP(
        email: _emailController.text.trim(),
        token: otp,
        type: OtpType.recovery,
      );
      if (!mounted) return;
      _otpTimer?.cancel();
      setState(() {
        _step = 2;
        _isLoading = false;
      });
      _showMessage('OTP valid! Buat password baru Anda.');
    } on AuthException catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showMessage(e.message.contains('invalid')
            ? 'Kode OTP salah atau sudah kadaluarsa.'
            : e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showMessage('Verifikasi gagal. Periksa kode OTP Anda.');
      }
    }
  }

  // ─── Step 2 — Update password baru ──────────────────────────────────
  Future<void> _updatePassword() async {
    final password = _newPasswordController.text;
    final confirm = _confirmPasswordController.text;

    if (password.length < 8) {
      _showMessage('Password minimal 8 karakter.');
      return;
    }
    if (password != confirm) {
      _showMessage('Konfirmasi password tidak cocok.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(password: password),
      );
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage('Password berhasil direset!');

      // Kembali ke login
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    } on AuthException catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showMessage(e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showMessage('Gagal menyimpan password. Coba lagi.');
      }
    }
  }

  // ─── Build ──────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildTopBar(),
                  const SizedBox(height: 20),
                  _buildStepper(),
                  const SizedBox(height: 26),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: _surfaceContainer.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                          color: _outlineVariant.withValues(alpha: 0.45)),
                    ),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      child: _buildCurrentStep(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Row(
      children: [
        IconButton(
          onPressed: _isLoading
              ? null
              : () {
                  if (_step == 0) {
                    Navigator.of(context).maybePop();
                    return;
                  }
                  // Dari step 1 back ke step 0 — batalkan timer
                  if (_step == 1) _otpTimer?.cancel();
                  setState(() => _step -= 1);
                },
          icon: const Icon(Icons.arrow_back, color: _primary),
        ),
        const Expanded(
          child: Text(
            'RESET PASSWORD',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _primary,
              letterSpacing: 2.2,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
        ),
        const SizedBox(width: 48),
      ],
    );
  }

  Widget _buildStepper() {
    const stepTitles = ['Input Email', 'Verifikasi OTP', 'Password Baru'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'STEP 0${_step + 1} / 03',
              style: const TextStyle(
                color: _primary,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.8,
              ),
            ),
            Text(
              stepTitles[_step],
              style: const TextStyle(
                color: _onSurfaceVariant,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: List.generate(3, (index) {
            final active = index <= _step;
            return Expanded(
              child: Container(
                margin: EdgeInsets.only(right: index == 2 ? 0 : 8),
                height: 6,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: active ? _primary : _surfaceHighest,
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: _primary.withValues(alpha: 0.75),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ]
                      : [],
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildCurrentStep() {
    switch (_step) {
      case 0:
        return _buildEmailStep();
      case 1:
        return _buildOtpStep();
      default:
        return _buildPasswordStep();
    }
  }

  // ──────────────────────────────────────────────────────────────────────
  // Step 0 — Email
  // ──────────────────────────────────────────────────────────────────────
  Widget _buildEmailStep() {
    return Column(
      key: const ValueKey('email-step'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Masukkan Email Terdaftar',
          style: TextStyle(
              color: _onSurface, fontSize: 26, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        const Text(
          'Kami akan mengirimkan kode OTP 8 digit ke email Anda. Kode berlaku selama 2 menit.',
          style:
              TextStyle(color: _onSurfaceVariant, fontSize: 13, height: 1.4),
        ),
        const SizedBox(height: 22),
        _buildLabel('EMAIL ADDRESS'),
        const SizedBox(height: 8),
        _buildInput(
          controller: _emailController,
          hint: 'nama@email.com',
          keyboardType: TextInputType.emailAddress,
          suffixIcon: Icons.mail_outline_rounded,
        ),
        const SizedBox(height: 22),
        _buildNeonButton(
          text: _isLoading ? 'Mengirim OTP...' : 'Kirim OTP',
          isLoading: _isLoading,
          onPressed: _isLoading ? null : _sendOtp,
        ),
      ],
    );
  }
  Widget _buildOtpStep() {
    final expired = _otpRemainingSeconds <= 0;
    final urgentColor =
        _otpRemainingSeconds <= 20 ? const Color(0xFFFFC857) : _onSurfaceVariant;

    return Column(
      key: const ValueKey('otp-step'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Kode Verifikasi OTP',
          style: TextStyle(
              color: _onSurface, fontSize: 26, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(
            text: 'Masukkan 8 digit kode yang dikirim ke ',
            style: const TextStyle(
                color: _onSurfaceVariant, fontSize: 13, height: 1.4),
            children: [
              TextSpan(
                text: _emailController.text.trim(),
                style: const TextStyle(
                    color: _onSurface, fontWeight: FontWeight.w700),
              ),
              const TextSpan(text: '.'),
            ],
          ),
        ),
        const SizedBox(height: 28),

        // ── Input OTP satu field ──
        _buildInput(
          controller: _otpController,
          focusNode: _otpFocusNode,
          hint: '12345678',
          keyboardType: TextInputType.number,
          suffixIcon: Icons.password_rounded,
          maxLength: 8,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(8),
          ],
          onChanged: (_) => setState(() {}),
        ),

        const SizedBox(height: 18),

        // ── Timer ──
        AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 300),
          style: TextStyle(
            color: expired ? _errorColor : urgentColor,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
          child: Text(
            expired
                ? 'OTP sudah kadaluarsa.'
                : 'Berlaku: ${_otpRemainingSeconds ~/ 60}:${(_otpRemainingSeconds % 60).toString().padLeft(2, '0')}',
            textAlign: TextAlign.center,
          ),
        ),

        const SizedBox(height: 10),

        // ── Kirim Ulang ──
        Align(
          alignment: Alignment.center,
          child: TextButton(
            onPressed: (_otpRemainingSeconds == 0 && !_isLoading)
                ? _resendOtp
                : null,
            child: Text(
              _otpRemainingSeconds == 0
                  ? 'Kirim Ulang OTP'
                  : 'Kirim ulang dalam ${_otpRemainingSeconds}s',
              style: TextStyle(
                color: _otpRemainingSeconds == 0
                    ? _primaryLight
                    : _outline.withValues(alpha: 0.6),
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ),

        const SizedBox(height: 16),

        _buildNeonButton(
          text: _isLoading ? 'Memverifikasi...' : 'Verifikasi OTP',
          isLoading: _isLoading,
          onPressed: _isLoading ? null : _verifyOtp,
        ),
      ],
    );
  }

  // ──────────────────────────────────────────────────────────────────────
  // Step 2 — Password Baru
  // ──────────────────────────────────────────────────────────────────────
  Widget _buildPasswordStep() {
    return Column(
      key: const ValueKey('password-step'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Buat Password Baru',
          style: TextStyle(
              color: _onSurface, fontSize: 26, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        const Text(
          'Gunakan kombinasi huruf besar, kecil, angka, dan simbol agar akun lebih aman.',
          style:
              TextStyle(color: _onSurfaceVariant, fontSize: 13, height: 1.4),
        ),
        const SizedBox(height: 22),

        _buildLabel('PASSWORD BARU'),
        const SizedBox(height: 8),
        _buildInput(
          controller: _newPasswordController,
          hint: '••••••••',
          obscureText: !_newPasswordVisible,
          suffixWidget: IconButton(
            onPressed: () =>
                setState(() => _newPasswordVisible = !_newPasswordVisible),
            icon: Icon(
              _newPasswordVisible
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              color: _outline.withValues(alpha: 0.7),
            ),
          ),
        ),

        const SizedBox(height: 14),
        _buildLabel('KONFIRMASI PASSWORD'),
        const SizedBox(height: 8),
        _buildInput(
          controller: _confirmPasswordController,
          hint: '••••••••',
          obscureText: !_confirmPasswordVisible,
          suffixWidget: IconButton(
            onPressed: () => setState(
                () => _confirmPasswordVisible = !_confirmPasswordVisible),
            icon: Icon(
              _confirmPasswordVisible
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              color: _outline.withValues(alpha: 0.7),
            ),
          ),
        ),

        const SizedBox(height: 10),
        _buildPasswordStrengthIndicator(),

        const SizedBox(height: 24),
        _buildNeonButton(
          text: _isLoading ? 'Menyimpan...' : 'Simpan Password Baru',
          isLoading: _isLoading,
          onPressed: _isLoading ? null : _updatePassword,
        ),
      ],
    );
  }

  Widget _buildPasswordStrengthIndicator() {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _newPasswordController,
      builder: (_, value, __) {
        final score = _passwordScore(value.text);
        if (score == 0) return const SizedBox.shrink();
        final (label, color) = _passwordLabelColor(score);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'KEKUATAN: $label',
              style: TextStyle(
                color: color.withValues(alpha: 0.9),
                fontSize: 10,
                letterSpacing: 1.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: List.generate(4, (i) {
                final active = i < score;
                return Expanded(
                  child: Container(
                    margin: EdgeInsets.only(right: i == 3 ? 0 : 5),
                    height: 4,
                    decoration: BoxDecoration(
                      color: active ? color : _surfaceHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                );
              }),
            ),
          ],
        );
      },
    );
  }

  int _passwordScore(String pw) {
    if (pw.isEmpty) return 0;
    int score = 0;
    if (pw.length >= 8) score++;
    if (RegExp(r'[A-Z]').hasMatch(pw) && RegExp(r'[a-z]').hasMatch(pw)) score++;
    if (RegExp(r'\d').hasMatch(pw)) score++;
    if (RegExp(r'[!@#\$%\^&\*\(\),\.\?":{}|<>_\-\+=/\\\[\]~`]')
        .hasMatch(pw)) score++;
    return score.clamp(1, 4);
  }

  (String, Color) _passwordLabelColor(int score) => switch (score) {
        1 => ('LEMAH', const Color(0xFFFF6B6B)),
        2 => ('CUKUP', const Color(0xFFFFC857)),
        3 => ('BAGUS', _primary),
        _ => ('KUAT', const Color(0xFF32D583)),
      };

  // ─── Shared Widgets ──────────────────────────────────────────────────
  Widget _buildLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        color: _primary.withValues(alpha: 0.9),
        fontSize: 11,
        letterSpacing: 2.1,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _buildInput({
    required TextEditingController controller,
    FocusNode? focusNode,
    required String hint,
    IconData? suffixIcon,
    Widget? suffixWidget,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    int? maxLength,
    List<TextInputFormatter>? inputFormatters,
    ValueChanged<String>? onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _surfaceLowest,
        borderRadius: BorderRadius.circular(14),
        border:
            Border.all(color: _outlineVariant.withValues(alpha: 0.45)),
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: keyboardType,
        obscureText: obscureText,
        maxLength: maxLength,
        inputFormatters: inputFormatters,
        onChanged: onChanged,
        cursorColor: _primary,
        style: const TextStyle(color: _onSurface),
        decoration: InputDecoration(
          counterText: '',
          hintText: hint,
          hintStyle: TextStyle(color: _outline.withValues(alpha: 0.5)),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          suffixIcon: suffixWidget ??
              (suffixIcon != null
                  ? Icon(suffixIcon, color: _outline.withValues(alpha: 0.7))
                  : null),
        ),
      ),
    );
  }

  Widget _buildNeonButton({
    required String text,
    required VoidCallback? onPressed,
    bool isLoading = false,
  }) {
    final enabled = onPressed != null;
    return SizedBox(
      height: 56,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14)),
        ),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: enabled
                ? const LinearGradient(
                    colors: [_primary, _primaryLight],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  )
                : null,
            color: enabled ? null : _surfaceHighest,
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: _primary.withValues(alpha: 0.32),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ]
                : [],
          ),
          child: Center(
            child: isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Color(0xFF003642),
                    ),
                  )
                : Text(
                    text,
                    style: TextStyle(
                      color: enabled ? _onPrimary : _onSurfaceVariant,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  bool _isValidEmail(String email) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email.trim());

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _surfaceContainer,
          duration: const Duration(seconds: 3),
        ),
      );
  }
}

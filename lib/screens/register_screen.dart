import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/registered_vehicle.dart';
import '../services/supabase_service.dart';
import 'home_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    super.key,
    this.initialStep = 0,
    this.isGoogleUser = false,
  });

  final int initialStep;
  final bool isGoogleUser;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const Color _background = Color(0xFF10141A);
  static const Color _surfaceContainer = Color(0xFF1C2026);
  static const Color _surfaceLow = Color(0xFF181C22);
  static const Color _surfaceLowest = Color(0xFF0A0E14);
  static const Color _surfaceHighest = Color(0xFF31353C);
  static const Color _outline = Color(0xFF859398);
  static const Color _outlineVariant = Color(0xFF3C494E);
  static const Color _onSurface = Color(0xFFDFE2EB);
  static const Color _onSurfaceVariant = Color(0xFFBBC9CF);
  static const Color _primary = Color(0xFF00D4FF);
  static const Color _primaryLight = Color(0xFFA8E8FF);
  static const Color _onPrimary = Color(0xFF003642);

  int _currentStep = 0;
  bool _passwordVisible = false;
  bool _isLoading = false;
  bool _isGoogleUser = false;

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _plateController = TextEditingController(
    text: 'B 1234 ABC',
  );
  final TextEditingController _vehicleNameController = TextEditingController();
  final TextEditingController _vehicleDescriptionController =
      TextEditingController();

  final List<RegisteredVehicle> _registeredVehicles = [];
  String _countryCode = '+62';

  @override
  void initState() {
    super.initState();
    _currentStep = widget.initialStep.clamp(0, 2);
    _isGoogleUser = widget.isGoogleUser;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _fullNameController.dispose();
    _phoneController.dispose();
    _plateController.dispose();
    _vehicleNameController.dispose();
    _vehicleDescriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Column(
                      key: ValueKey(_currentStep),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildTopBar(),
                        const SizedBox(height: 18),
                        _buildStepper(),
                        const SizedBox(height: 24),
                        if (_currentStep == 0) _buildStepOne(),
                        if (_currentStep == 1) _buildStepTwo(),
                        if (_currentStep == 2) _buildStepThree(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    final String title = switch (_currentStep) {
      0 => 'PARKEASY',
      1 => 'NAVIGASI NEON',
      _ => 'DAFTAR KENDARAAN',
    };

    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          IconButton(
            onPressed: () {
              if (_currentStep == 0) {
                Navigator.of(context).maybePop();
                return;
              }
              _previousStep();
            },
            icon: const Icon(Icons.arrow_back, color: _primary),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _primary,
                letterSpacing: 2.4,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildStepper() {
    final labels = ['Account Security', 'Informasi Profil', 'Finalizing'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'STEP 0${_currentStep + 1} OF 3',
              style: const TextStyle(
                color: _primary,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.8,
              ),
            ),
            Text(
              labels[_currentStep],
              style: const TextStyle(
                color: _onSurfaceVariant,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        Row(
          children: List.generate(3, (index) {
            final isActive = index <= _currentStep;

            return Expanded(
              child: Container(
                margin: EdgeInsets.only(right: index == 2 ? 0 : 8),
                height: 6,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: isActive ? _primary : _surfaceHighest,
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: _primary.withValues(alpha: 0.8),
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

  Widget _buildStepOne() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Buat Akun',
          style: TextStyle(
            color: _onSurface,
            fontSize: 40,
            fontWeight: FontWeight.w800,
            height: 1.05,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Masukan detail akun Anda untuk memulai perjalanan cerdas navigasi neon.',
          style: TextStyle(
            color: _onSurfaceVariant,
            fontSize: 14,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 24),
        _buildLabel('EMAIL ADDRESS'),
        const SizedBox(height: 8),
        _buildInput(
          controller: _emailController,
          hint: 'name@example.com',
          suffixIcon: Icons.mail_outline_rounded,
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 14),
        _buildLabel('PASSWORD'),
        const SizedBox(height: 8),
        _buildInput(
          controller: _passwordController,
          hint: '••••••••',
          obscureText: !_passwordVisible,
          suffixWidget: IconButton(
            onPressed: () {
              setState(() {
                _passwordVisible = !_passwordVisible;
              });
            },
            icon: Icon(
              _passwordVisible
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              color: _outline.withValues(alpha: 0.65),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildPasswordStrength(),
        const SizedBox(height: 14),
        _buildLabel('CONFIRM PASSWORD'),
        const SizedBox(height: 8),
        _buildInput(
          controller: _confirmPasswordController,
          hint: '••••••••',
          obscureText: true,
          suffixIcon: Icons.lock_outline_rounded,
        ),
        const SizedBox(height: 24),
        _buildNeonButton(text: 'Next', onPressed: _nextStep),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Divider(color: _outlineVariant.withValues(alpha: 0.4)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'OR',
                style: TextStyle(
                  color: _outline.withValues(alpha: 0.72),
                  fontSize: 10,
                  letterSpacing: 2.6,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Expanded(
              child: Divider(color: _outlineVariant.withValues(alpha: 0.4)),
            ),
          ],
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _isLoading ? null : _registerWithGoogle,
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: _outlineVariant.withValues(alpha: 0.6)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
            foregroundColor: _onSurface,
          ),
          icon: Image.asset('assets/image/google.png', width: 18, height: 18),
          label: const Text(
            'Registrasi dengan Google',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 24),
        _buildInfoCard(
          icon: Icons.verified_user_rounded,
          title: 'Data Terenkripsi',
          desc:
              'Detail akun Anda diproses menggunakan protokol keamanan AES-256 tingkat militer.',
        ),
      ],
    );
  }

  Widget _buildStepTwo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: _surfaceLow.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: _outlineVariant.withValues(alpha: 0.45)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Informasi Profil',
                style: TextStyle(
                  color: _onSurface,
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Personalisasikan identitas navigasi canggih Anda.',
                style: TextStyle(color: _onSurfaceVariant, fontSize: 14),
              ),
              const SizedBox(height: 24),
              _buildLabel('NAMA LENGKAP'),
              const SizedBox(height: 8),
              _buildInput(
                controller: _fullNameController,
                hint: 'Masukkan nama lengkap',
              ),
              const SizedBox(height: 14),
              _buildLabel('NOMOR TELEPON'),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: _surfaceLowest,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        dropdownColor: _surfaceContainer,
                        value: _countryCode,
                        style: const TextStyle(color: _onSurface, fontSize: 16),
                        items: const [
                          DropdownMenuItem(value: '+62', child: Text('+62')),
                          DropdownMenuItem(value: '+1', child: Text('+1')),
                          DropdownMenuItem(value: '+44', child: Text('+44')),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() {
                            _countryCode = value;
                          });
                        },
                        iconEnabledColor: _onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildInput(
                      controller: _phoneController,
                      hint: '812 3456 7890',
                      keyboardType: TextInputType.phone,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _buildNeonButton(text: 'Lanjut', onPressed: _nextStep),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: const [
            Expanded(
              child: _HintCard(
                icon: Icons.lock_rounded,
                title: 'Protokol Aman',
                desc:
                    'Data pribadi Anda dienkripsi menggunakan keamanan tingkat militer.',
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: 22),
                child: _HintCard(
                  icon: Icons.verified_user_rounded,
                  title: 'Cek Identitas',
                  desc:
                      'Kami menggunakan verifikasi telepon untuk memastikan keaslian pengguna.',
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStepThree() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Informasi Plat Nomor',
          style: TextStyle(
            color: _onSurface,
            fontSize: 40,
            fontWeight: FontWeight.w800,
            height: 1.06,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Plat ini akan digunakan untuk akses otomatis di gerbang parkir berbasis sensor.',
          style: TextStyle(
            color: _onSurfaceVariant,
            fontSize: 14,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 24),
        _buildPlatePreview(),
        const SizedBox(height: 18),
        _buildLabel('LICENSE PLATE NUMBER'),
        const SizedBox(height: 8),
        _buildInput(
          controller: _plateController,
          hint: 'Contoh: B 1234 ABC',
          suffixIcon: Icons.directions_car_filled_outlined,
          textCapitalization: TextCapitalization.characters,
        ),
        const SizedBox(height: 14),
        _buildLabel('NAMA KENDARAAN'),
        const SizedBox(height: 8),
        _buildInput(
          controller: _vehicleNameController,
          hint: 'Contoh: Mobil Utama',
          suffixIcon: Icons.badge_outlined,
          textCapitalization: TextCapitalization.words,
        ),
        const SizedBox(height: 14),
        _buildLabel('DESKRIPSI KENDARAAN'),
        const SizedBox(height: 8),
        _buildInput(
          controller: _vehicleDescriptionController,
          hint: 'Contoh: Warna hitam, MPV 2024',
        ),
        const SizedBox(height: 14),
        _buildNeonButton(
          text: 'Tambah Kendaraan',
          onPressed: _addPlate,
          uppercase: true,
          icon: Icons.add_circle,
        ),
        const SizedBox(height: 16),
        _buildRegisteredPlatesSection(),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline_rounded, color: _primaryLight, size: 18),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Gunakan spasi untuk memisahkan kode wilayah dan seri.',
                style: TextStyle(color: _onSurfaceVariant, fontSize: 13),
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
        _buildNeonButton(
          text: _isLoading ? 'Memproses...' : 'Finish Registration',
          onPressed: _finishRegistration,
          uppercase: true,
          enabled: _registeredVehicles.isNotEmpty && !_isLoading,
        ),
      ],
    );
  }

  Widget _buildRegisteredPlatesSection() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surfaceContainer.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.inventory_2_outlined,
                color: _primaryLight.withValues(alpha: 0.9),
                size: 18,
              ),
              const SizedBox(width: 8),
              const Text(
                'Kendaraan Terdaftar',
                style: TextStyle(
                  color: _onSurface,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _surfaceHighest.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${_registeredVehicles.length} Tersimpan',
                  style: TextStyle(
                    color: _onSurfaceVariant.withValues(alpha: 0.9),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_registeredVehicles.isEmpty)
            Text(
              'Belum ada kendaraan. Tambahkan plat nomor untuk melanjutkan.',
              style: TextStyle(
                color: _onSurfaceVariant.withValues(alpha: 0.9),
                fontSize: 12,
              ),
            )
          else
            Column(
              children: List.generate(_registeredVehicles.length, (index) {
                final vehicle = _registeredVehicles[index];
                return Container(
                  margin: EdgeInsets.only(
                    bottom: index == _registeredVehicles.length - 1 ? 0 : 10,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: _surfaceLow.withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: _surfaceHighest.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.directions_car_filled_rounded,
                          color: _primaryLight,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              vehicle.plate,
                              style: const TextStyle(
                                color: _onSurface,
                                fontSize: 32,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.8,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              vehicle.name,
                              style: TextStyle(
                                color: _onSurfaceVariant.withValues(
                                  alpha: 0.88,
                                ),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              vehicle.description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _onSurfaceVariant.withValues(
                                  alpha: 0.75,
                                ),
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => _removePlate(index),
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          color: const Color(0xFFE6A8A8).withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
        ],
      ),
    );
  }

  Widget _buildPlatePreview() {
    return Column(
      children: [
        Container(
          width: double.infinity,
          height: 170,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.black.withValues(alpha: 0.35),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            children: [
              Align(
                alignment: Alignment.center,
                child: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _plateController,
                  builder: (context, value, child) {
                    return Text(
                      value.text.isEmpty
                          ? 'B 1234 ABC'
                          : value.text.toUpperCase(),
                      style: const TextStyle(
                        color: Color(0xFF2E3347),
                        fontSize: 48,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 3.8,
                      ),
                    );
                  },
                ),
              ),
              Positioned(
                bottom: 8,
                left: 8,
                child: Row(
                  children: const [
                    ColoredBox(
                      color: Color(0xFFE05252),
                      child: SizedBox(width: 16, height: 10),
                    ),
                    SizedBox(width: 6),
                    Text(
                      'IND',
                      style: TextStyle(
                        color: Color(0xFF4D556A),
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Positioned(
                bottom: 8,
                right: 8,
                child: Text(
                  '08 • 29',
                  style: TextStyle(
                    color: Color(0xFF4D556A),
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'PRATINJAU PLAT DIGITAL',
          style: TextStyle(
            color: _outline.withValues(alpha: 0.72),
            fontSize: 10,
            letterSpacing: 2.4,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordStrength() {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _passwordController,
      builder: (context, value, child) {
        final score = _passwordStrengthScore(value.text);
        final label = _passwordStrengthLabel(score);
        final activeColor = _passwordStrengthColor(score);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'STRENGTH: $label',
              style: TextStyle(
                color: score == 0
                    ? _outline.withValues(alpha: 0.85)
                    : activeColor.withValues(alpha: 0.95),
                fontSize: 10,
                letterSpacing: 1.6,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: List.generate(4, (index) {
                final isActive = index < score;
                return Expanded(
                  child: Container(
                    margin: EdgeInsets.only(right: index == 3 ? 0 : 6),
                    height: 4,
                    decoration: BoxDecoration(
                      color: isActive ? activeColor : _surfaceHighest,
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

  int _passwordStrengthScore(String password) {
    final trimmed = password.trim();
    if (trimmed.isEmpty) return 0;

    var score = 0;
    if (trimmed.length >= 8) score++;
    if (RegExp(r'[A-Z]').hasMatch(trimmed) &&
        RegExp(r'[a-z]').hasMatch(trimmed)) {
      score++;
    }
    if (RegExp(r'\d').hasMatch(trimmed)) score++;
    if (RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=/\\\[\]~`]').hasMatch(trimmed)) {
      score++;
    }
    return score.clamp(1, 4);
  }

  String _passwordStrengthLabel(int score) {
    return switch (score) {
      0 => 'EMPTY',
      1 => 'WEAK',
      2 => 'FAIR',
      3 => 'MEDIUM',
      _ => 'STRONG',
    };
  }

  Color _passwordStrengthColor(int score) {
    return switch (score) {
      1 => const Color(0xFFFF6B6B),
      2 => const Color(0xFFFFC857),
      3 => _primary,
      4 => const Color(0xFF32D583),
      _ => _outline,
    };
  }

  Widget _buildInput({
    required TextEditingController controller,
    required String hint,
    IconData? suffixIcon,
    Widget? suffixWidget,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _surfaceLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _outlineVariant.withValues(alpha: 0.42)),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscureText,
        textCapitalization: textCapitalization,
        style: const TextStyle(color: _onSurface, fontSize: 16),
        cursorColor: _primary,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: _outline.withValues(alpha: 0.45)),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 15,
          ),
          suffixIcon:
              suffixWidget ??
              (suffixIcon != null
                  ? Icon(suffixIcon, color: _outline.withValues(alpha: 0.6))
                  : null),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        color: _primary.withValues(alpha: 0.88),
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 2.2,
      ),
    );
  }

  Widget _buildNeonButton({
    required String text,
    required VoidCallback onPressed,
    bool uppercase = false,
    IconData? icon,
    bool enabled = true,
  }) {
    return SizedBox(
      height: 56,
      child: ElevatedButton(
        onPressed: enabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          padding: EdgeInsets.zero,
          backgroundColor: enabled ? Colors.transparent : _surfaceHighest,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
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
            boxShadow: [
              BoxShadow(
                color: enabled
                    ? _primary.withValues(alpha: 0.3)
                    : Colors.black.withValues(alpha: 0.2),
                blurRadius: 26,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  uppercase ? text.toUpperCase() : text,
                  style: TextStyle(
                    color: enabled ? _onPrimary : _onSurfaceVariant,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  icon ?? Icons.arrow_forward,
                  color: enabled ? _onPrimary : _onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String desc,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surfaceContainer.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _outlineVariant.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _primary.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: _primaryLight),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _onSurface,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  desc,
                  style: TextStyle(
                    color: _onSurfaceVariant.withValues(alpha: 0.9),
                    fontSize: 11,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _nextStep() {
    if (_currentStep >= 2) return;
    setState(() {
      _currentStep += 1;
    });
  }

  void _previousStep() {
    if (_currentStep <= 0) return;
    if (_isGoogleUser && _currentStep == 1) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() {
      _currentStep -= 1;
    });
  }

  // ─── Google Sign-In for Registration ──────────────────────────────
  Future<void> _registerWithGoogle() async {
    setState(() => _isLoading = true);
    try {
      await SupabaseService.instance.signInWithGoogle();
      if (!mounted) return;
      setState(() {
        _isGoogleUser = true;
        _currentStep = 1; // Skip to profile step
      });
    } on AuthException catch (e) {
      _showRegisterSnackBar(e.message);
    } catch (e) {
      _showRegisterSnackBar('Google sign-in gagal. Coba lagi.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ─── Finish Registration ──────────────────────────────────────────
  Future<void> _finishRegistration() async {
    setState(() => _isLoading = true);
    try {
      final svc = SupabaseService.instance;
      final fullName = _fullNameController.text.trim();
      final phone = _phoneController.text.trim();

      // Cek apakah ada plat nomor yang sudah terdaftar sebelum membuat akun
      if (_registeredVehicles.isNotEmpty) {
        final existingPlates = await svc.checkExistingPlates(
          _registeredVehicles.map((v) => v.plate).toList(),
        );
        if (existingPlates.isNotEmpty) {
          final platesStr = existingPlates.join(', ');
          _showRegisterSnackBar(
            'Registrasi gagal: Plat nomor $platesStr sudah terdaftar oleh pengguna lain.',
          );
          setState(() => _isLoading = false);
          return;
        }
      }

      if (!_isGoogleUser) {
        // Sign up with email/password
        final email = _emailController.text.trim();
        final password = _passwordController.text.trim();

        if (email.isEmpty || password.isEmpty) {
          _showRegisterSnackBar('Email dan password tidak boleh kosong.');
          setState(() => _isLoading = false);
          return;
        }

        await svc.signUpWithEmail(
          email,
          password,
          metadata: {
            'full_name': fullName,
            'phone': phone,
            'country_code': _countryCode,
          },
        );
      }

      // At this point the user is authenticated (email or Google).
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) {
        _showRegisterSnackBar('Gagal mendapatkan sesi. Coba lagi.');
        setState(() => _isLoading = false);
        return;
      }

      // Update profile info (for Google users the trigger already created the row)
      await svc.updateUserProfile(
        userId,
        fullName: fullName.isNotEmpty ? fullName : null,
        phone: phone.isNotEmpty ? phone : null,
        countryCode: _countryCode,
      );

      // Insert vehicles
      await svc.insertVehicles(userId, _registeredVehicles);

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => HomeScreen(
            userId: userId,
            userName: fullName.isNotEmpty ? fullName : 'User',
            vehicles: List.unmodifiable(_registeredVehicles),
            activeVehicleIndex: 0,
          ),
        ),
      );
    } on AuthException catch (e) {
      _showRegisterSnackBar(e.message);
    } on PostgrestException catch (e) {
      if (e.code == '23505' && e.message.contains('vehicles_plate_number_key')) {
        _showRegisterSnackBar('Registrasi gagal: Plat nomor sudah terdaftar.');
      } else {
        _showRegisterSnackBar('Terjadi database error: ${e.message}');
      }
    } catch (e) {
      _showRegisterSnackBar('Terjadi kesalahan: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _addPlate() {
    final plate = _normalizePlate(_plateController.text);
    if (plate.isEmpty) {
      _showRegisterSnackBar('Masukkan plat nomor terlebih dahulu.');
      return;
    }

    final name = _vehicleNameController.text.trim();
    if (name.isEmpty) {
      _showRegisterSnackBar('Masukkan nama kendaraan terlebih dahulu.');
      return;
    }

    final description = _vehicleDescriptionController.text.trim();
    if (description.isEmpty) {
      _showRegisterSnackBar('Masukkan deskripsi kendaraan terlebih dahulu.');
      return;
    }

    if (_registeredVehicles.any((v) => v.plate == plate)) {
      _showRegisterSnackBar('Plat nomor sudah terdaftar.');
      return;
    }

    setState(() {
      _registeredVehicles.add(
        RegisteredVehicle(plate: plate, name: name, description: description),
      );
      _plateController.clear();
      _vehicleNameController.clear();
      _vehicleDescriptionController.clear();
    });
    _showRegisterSnackBar('Kendaraan berhasil ditambahkan.');
  }

  void _removePlate(int index) {
    if (index < 0 || index >= _registeredVehicles.length) return;
    final removedVehicle = _registeredVehicles[index];
    setState(() {
      _registeredVehicles.removeAt(index);
    });
    _showRegisterSnackBar('Kendaraan ${removedVehicle.plate} dihapus.');
  }

  String _normalizePlate(String value) {
    final normalized = value.trim().toUpperCase().replaceAll(
      RegExp(r'\s+'),
      ' ',
    );
    return normalized;
  }

  void _showRegisterSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: _surfaceContainer,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }
}

class _HintCard extends StatelessWidget {
  const _HintCard({
    required this.icon,
    required this.title,
    required this.desc,
  });

  final IconData icon;
  final String title;
  final String desc;

  static const Color _surfaceContainer = Color(0xFF1C2026);
  static const Color _outlineVariant = Color(0xFF3C494E);
  static const Color _onSurface = Color(0xFFDFE2EB);
  static const Color _onSurfaceVariant = Color(0xFFBBC9CF);
  static const Color _primaryLight = Color(0xFFA8E8FF);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surfaceContainer.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _outlineVariant.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _primaryLight, size: 20),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              color: _onSurface,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            desc,
            style: TextStyle(
              color: _onSurfaceVariant.withValues(alpha: 0.88),
              fontSize: 11,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

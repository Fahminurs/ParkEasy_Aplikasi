import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/supabase_service.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({
    super.key,
    required this.userName,
    required this.email,
    required this.phone,
    this.avatarUrl,
  });

  final String userName;
  final String email;
  final String phone; // formatted like +62 812-3456-7890

  /// `avatar_url` dari `users` (http/https atau `assets/...`).
  final String? avatarUrl;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  static const _defaultAvatarAssetPath = 'assets/image/Foto Profil/user.png';

  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;

  late final String _countryCode;

  final ImagePicker _imagePicker = ImagePicker();
  XFile? _pickedProfileImage;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.userName);
    _emailController = TextEditingController(text: widget.email);
    _countryCode = _extractCountryCode(widget.phone);
    _phoneController = TextEditingController(text: _stripCountryCode(widget.phone));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  String _extractCountryCode(String phone) {
    final trimmed = phone.trim();
    final match = RegExp(r'^(\+\d{1,3})').firstMatch(trimmed);
    return match?.group(1) ?? '+62';
  }

  String _stripCountryCode(String phone) {
    var trimmed = phone.trim();
    trimmed = trimmed.replaceFirst(RegExp(r'^(\+\d{1,3})\s*'), '');
    return trimmed;
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nama lengkap tidak boleh kosong.'),
          backgroundColor: Color(0xFFB3261E),
        ),
      );
      return;
    }

    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sesi tidak valid. Silakan login ulang.'),
          backgroundColor: Color(0xFFB3261E),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      String? uploadedUrl;
      if (_pickedProfileImage != null) {
        final bytes = await _pickedProfileImage!.readAsBytes();
        final path = _pickedProfileImage!.path;
        final ext = path.contains('.') ? path.split('.').last : 'jpg';
        uploadedUrl = await SupabaseService.instance.uploadProfileAvatarBytes(
          userId,
          bytes,
          extension: ext,
        );
        if (uploadedUrl == null && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Foto tidak dapat diunggah (periksa bucket Storage "avatars" di Supabase). '
                'Perubahan teks tetap disimpan.',
              ),
              backgroundColor: Color(0xFF8B6914),
            ),
          );
        }
      }

      await SupabaseService.instance.saveUserProfileFromEdit(
        userId,
        fullName: name,
        phone: _phoneController.text.trim(),
        countryCode: _countryCode,
        newAvatarUrlIfUploaded: uploadedUrl,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil berhasil diperbarui.'),
          backgroundColor: Color(0xFF262A31),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is PostgrestException
                ? e.message
                : 'Gagal menyimpan profil. Coba lagi.',
          ),
          backgroundColor: const Color(0xFFB3261E),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFF10141A);
    const primaryContainer = Color(0xFF00D4FF);
    const surfaceContainerLowest = Color(0xFF0A0E14);
    const outlineVariant = Color(0xFF3C494E);
    const surfaceContainerLow = Color(0xFF181C22);
    const secondaryContainer = Color(0xFF573a81);

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 72, 20, 110),
              child: ListView(
                children: [
                  const SizedBox(height: 4),
                  _buildAvatarHero(
                    primaryContainer: primaryContainer,
                    surfaceContainerLowest: surfaceContainerLowest,
                    background: background,
                    secondaryPurple: secondaryContainer,
                  ),
                  const SizedBox(height: 24),
                  _buildLabeledField(
                    label: 'NAMA LENGKAP',
                    icon: Icons.person,
                    child: _buildTextField(
                      controller: _nameController,
                      hintText: 'Enter your full name',
                      prefixIcon: Icons.person,
                      prefixColor: const Color(0xFF64748b),
                    ),
                  ),
                  const SizedBox(height: 18),
                  _buildLabeledField(
                    label: 'EMAIL',
                    icon: Icons.mail_outline_rounded,
                    child: _buildTextField(
                      controller: _emailController,
                      hintText: 'email@example.com',
                      readOnly: true,
                      keyboardType: TextInputType.emailAddress,
                      prefixIcon: Icons.mail_outline_rounded,
                      prefixColor: const Color(0xFF64748b),
                      suffixWidget: const Padding(
                        padding: EdgeInsets.only(right: 4),
                        child: Icon(
                          Icons.lock_rounded,
                          color: Color(0xFF6B6B6B),
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  _buildLabeledField(
                    label: 'NOMOR TELEPON',
                    icon: Icons.call_rounded,
                    child: Row(
                      children: [
                        Container(
                          width: 64,
                          height: 56,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: outlineVariant.withValues(alpha: 0.15),
                            ),
                          ),
                          child: Center(
                            child: Text(
                              _countryCode,
                              style: const TextStyle(
                                color: primaryContainer,
                                fontFamily: 'JetBrains Mono',
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildTextField(
                            controller: _phoneController,
                            hintText: 'Phone Number',
                            keyboardType: TextInputType.phone,
                            prefixIcon: Icons.call_rounded,
                            prefixColor: const Color(0xFF64748b),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  Divider(
                    color: Colors.white.withValues(alpha: 0.08),
                    thickness: 1,
                    height: 0,
                  ),
                  const SizedBox(height: 18),
                  _buildPrivacySettingsRow(
                    title: 'Privacy Settings',
                    subtitle: 'Manage your data and visibility',
                    backgroundColor: surfaceContainerLow,
                    iconBackground: secondaryContainer.withValues(alpha: 0.2),
                    iconColor: secondaryContainer,
                  ),
                ],
              ),
            ),

            // Top bar
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                height: 56,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: const BoxDecoration(
                  color: Color(0xFF10141A),
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed:
                          _isSaving ? null : () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back, color: primaryContainer),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          'Edit Profile',
                          style: const TextStyle(
                            color: primaryContainer,
                            fontFamily: 'SpaceGrotesk',
                            fontSize: 20,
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
            ),

            // Bottom action button
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: SizedBox(
                    height: 56,
                    width: double.infinity,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [primaryContainer, Color(0xFF3cd7ff)],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: primaryContainer.withValues(alpha: 0.15),
                            blurRadius: 30,
                          )
                        ],
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: _isSaving ? null : _save,
                        child: Center(
                          child: _isSaving
                              ? const SizedBox(
                                  width: 26,
                                  height: 26,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Color(0xFF001f27),
                                  ),
                                )
                              : const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'Simpan Perubahan',
                                      style: TextStyle(
                                        color: Color(0xFF001f27),
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    SizedBox(width: 10),
                                    Icon(
                                      Icons.check_circle_rounded,
                                      color: Color(0xFF001f27),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatarHero({
    required Color primaryContainer,
    required Color surfaceContainerLowest,
    required Color background,
    required Color secondaryPurple,
  }) {
    return Center(
      child: Stack(
        alignment: Alignment.bottomRight,
        children: [
          Container(
            width: 128,
            height: 128,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [primaryContainer, secondaryPurple],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            padding: const EdgeInsets.all(2),
            child: Container(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF1C2026),
              ),
              child: ClipOval(
                child: _buildAvatarImageContent(),
              ),
            ),
          ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: _isSaving
                  ? null
                  : () => _showProfileImageSourcePicker(context),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: primaryContainer,
                  shape: BoxShape.circle,
                  border: Border.all(color: background, width: 4),
                ),
                child: const Icon(
                  Icons.edit_rounded,
                  color: Color(0xFF003642),
                  size: 22,
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildAvatarImageContent() {
    if (_pickedProfileImage != null) {
      return Image.file(
        File(_pickedProfileImage!.path),
        fit: BoxFit.cover,
        width: 128,
        height: 128,
        errorBuilder: (_, __, ___) => const Icon(
          Icons.person,
          size: 64,
          color: Colors.white70,
        ),
      );
    }
    final u = widget.avatarUrl?.trim();
    if (u == null || u.isEmpty || u == _defaultAvatarAssetPath) {
      return const Icon(
        Icons.person,
        size: 64,
        color: Color(0xFFDFE2EB),
      );
    }
    if (u.startsWith('http')) {
      return Image.network(
        u,
        fit: BoxFit.cover,
        width: 128,
        height: 128,
        errorBuilder: (_, __, ___) => const Icon(
          Icons.person,
          size: 64,
          color: Color(0xFFDFE2EB),
        ),
      );
    }
    if (u.startsWith('assets/')) {
      return Image.asset(
        u,
        fit: BoxFit.cover,
        width: 128,
        height: 128,
        errorBuilder: (_, __, ___) => const Icon(
          Icons.person,
          size: 64,
          color: Color(0xFFDFE2EB),
        ),
      );
    }
    return const Icon(
      Icons.person,
      size: 64,
      color: Color(0xFFDFE2EB),
    );
  }

  Future<void> _showProfileImageSourcePicker(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_rounded),
                title: const Text('Pilih dari Galeri'),
                onTap: () async {
                  Navigator.of(context).pop();
                  await _pickProfileImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera_rounded),
                title: const Text('Ambil dengan Kamera'),
                onTap: () async {
                  Navigator.of(context).pop();
                  await _pickProfileImage(ImageSource.camera);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickProfileImage(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (!mounted) return;
      if (picked == null) return; // user cancelled
      setState(() => _pickedProfileImage = picked);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal mengambil foto. Silakan coba lagi.'),
        ),
      );
    }
  }

  Widget _buildLabeledField({
    required String label,
    required IconData icon,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: const Color(0xFF64748b),
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    bool readOnly = false,
    TextInputType keyboardType = TextInputType.text,
    IconData? prefixIcon,
    Widget? suffixWidget,
    Color? prefixColor,
  }) {
    const onSurface = Color(0xFFDFE2EB);
    const surfaceContainerLowest = Color(0xFF0A0E14);
    const outlineVariant = Color(0xFF3C494E);

    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: outlineVariant.withValues(alpha: 0.18)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          if (prefixIcon != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Icon(
                prefixIcon,
                color: prefixColor ?? const Color(0xFF64748b),
                size: 20,
              ),
            ),
          Expanded(
            child: TextField(
              controller: controller,
              readOnly: readOnly,
              keyboardType: keyboardType,
              style: const TextStyle(color: onSurface, fontSize: 16),
              decoration: InputDecoration(
                isDense: true,
                hintText: hintText,
                hintStyle: TextStyle(
                  color: onSurface.withValues(alpha: 0.35),
                ),
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (suffixWidget != null) suffixWidget,
        ],
      ),
    );
  }

  Widget _buildPrivacySettingsRow({
    required String title,
    required String subtitle,
    required Color backgroundColor,
    required Color iconBackground,
    required Color iconColor,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBackground,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.shield_rounded, color: iconColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Color(0xFFDFE2EB),
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: const Color(0xFFBBC9CF).withValues(alpha: 0.9),
                      fontSize: 12,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}


import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/supabase_service.dart';


class AddVehicleScreen extends StatefulWidget {
  const AddVehicleScreen({super.key});

  @override
  State<AddVehicleScreen> createState() => _AddVehicleScreenState();
}

class _AddVehicleScreenState extends State<AddVehicleScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _plateController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _plateController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sesi tidak valid. Silakan login ulang.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final vehicle = await SupabaseService.instance.insertVehicle(
        userId,
        plate: _normalizedPlate,
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(vehicle);
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().contains('duplicate')
          ? 'Plat nomor sudah terdaftar. Gunakan plat lain.'
          : 'Gagal menyimpan kendaraan. Coba lagi.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: const Color(0xFFB3261E),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String get _normalizedPlate {
    final compact = _plateController.text.trim().toUpperCase().replaceAll(
          RegExp(r'\s+'),
          ' ',
        );
    return compact;
  }

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFF10141A);
    const primaryContainer = Color(0xFF00D4FF);
    const onPrimaryContainer = Color(0xFF00586B);
    const outlineVariant = Color(0xFF3C494E);
    const surfaceContainerLowest = Color(0xFF0A0E14);

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Stack(
          children: [
            Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 140),
                children: [
                  const SizedBox(height: 52),
                  _buildInputSection(
                    label: 'NAMA KENDARAAN',
                    controller: _nameController,
                    hintText: 'Contoh: Tesla Model 3',
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() {}),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Nama kendaraan wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 28),
                  _buildInputSection(
                    label: 'DESKRIPSI KENDARAAN',
                    controller: _descriptionController,
                    hintText: 'Contoh: Electric Performance - Midnight Silver',
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() {}),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Deskripsi kendaraan wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 28),
                  _buildInputSection(
                    label: 'PLAT NOMOR',
                    controller: _plateController,
                    hintText: 'B 123 ABC',
                    textInputAction: TextInputAction.done,
                    textCapitalization: TextCapitalization.characters,
                    keyboardType: TextInputType.text,
                    onChanged: (_) => setState(() {}),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Plat nomor wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 34),
                  Center(
                    child: _PlatePreview(
                      plate: _normalizedPlate.isEmpty ? 'B 1234 ABC' : _platePreview,
                      outlineVariant: outlineVariant,
                    ),
                  ),
                ],
              ),
            ),
            _buildTopBar(
              context: context,
              primaryContainer: primaryContainer,
            ),
            _buildBottomButton(
              primaryContainer: primaryContainer,
              onPrimaryContainer: onPrimaryContainer,
              background: background,
              onPressed: _isLoading ? null : _submit,
              isLoading: _isLoading,
              outlineVariant: outlineVariant,
              surfaceContainerLowest: surfaceContainerLowest,
            ),
          ],
        ),
      ),
    );
  }

  String get _platePreview {
    return _normalizedPlate;
  }

  Widget _buildTopBar({
    required BuildContext context,
    required Color primaryContainer,
  }) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back_rounded),
              color: primaryContainer,
            ),
            Text(
              'Tambah Kendaraan',
              style: TextStyle(
                color: primaryContainer,
                fontFamily: 'SpaceGrotesk',
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputSection({
    required String label,
    required TextEditingController controller,
    required String hintText,
    required FormFieldValidator<String> validator,
    required ValueChanged<String> onChanged,
    TextInputAction? textInputAction,
    TextCapitalization textCapitalization = TextCapitalization.none,
    TextInputType? keyboardType,
  }) {
    const onSurface = Color(0xFFDFE2EB);
    const onSurfaceVariant = Color(0xFFBBC9CF);
    const outlineVariant = Color(0xFF3C494E);
    const surfaceContainerLowest = Color(0xFF0A0E14);
    const primaryContainer = Color(0xFF00D4FF);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: onSurfaceVariant,
            fontFamily: 'SpaceGrotesk',
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: controller,
          validator: validator,
          onChanged: onChanged,
          textInputAction: textInputAction,
          textCapitalization: textCapitalization,
          keyboardType: keyboardType,
          style: const TextStyle(
            color: onSurface,
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: TextStyle(
              color: outlineVariant.withValues(alpha: 0.9),
              fontSize: 15,
            ),
            filled: true,
            fillColor: surfaceContainerLowest,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 18,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: outlineVariant.withValues(alpha: 0.15)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: primaryContainer),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Colors.redAccent),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Colors.redAccent),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomButton({
    required Color primaryContainer,
    required Color onPrimaryContainer,
    required Color background,
    required VoidCallback? onPressed,
    required bool isLoading,
    required Color outlineVariant,
    required Color surfaceContainerLowest,
  }) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              background.withValues(alpha: 0),
              background.withValues(alpha: 0.92),
              background,
            ],
          ),
        ),
        child: SizedBox(
          height: 64,
          child: ElevatedButton(
            onPressed: onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: isLoading
                  ? primaryContainer.withValues(alpha: 0.6)
                  : primaryContainer,
              foregroundColor: onPrimaryContainer,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
                side: BorderSide(color: outlineVariant.withValues(alpha: 0.06)),
              ),
              shadowColor: primaryContainer.withValues(alpha: 0.25),
            ),
            child: isLoading
                ? const SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Color(0xFF003642),
                    ),
                  )
                : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'TAMBAH KENDARAAN',
                  style: TextStyle(
                    fontFamily: 'SpaceGrotesk',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: onPrimaryContainer.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.add_circle_outline_rounded, size: 18),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlatePreview extends StatelessWidget {
  const _PlatePreview({
    required this.plate,
    required this.outlineVariant,
  });

  final String plate;
  final Color outlineVariant;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 320,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black, width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
        ),
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                plate,
                style: const TextStyle(
                  color: Colors.black,
                  fontFamily: 'JetBrainsMono',
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                  letterSpacing: 2.5,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              height: 1,
              color: outlineVariant.withValues(alpha: 0.18),
            ),
            const SizedBox(height: 8),
            Row(
              children: const [
                Text(
                  '05 • 29',
                  style: TextStyle(
                    color: Colors.black45,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Spacer(),
                Text(
                  'INDONESIA',
                  style: TextStyle(
                    color: Colors.black,
                    fontFamily: 'SpaceGrotesk',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2.4,
                  ),
                ),
                Spacer(),
                Text(
                  '05 • 29',
                  style: TextStyle(
                    color: Colors.black45,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

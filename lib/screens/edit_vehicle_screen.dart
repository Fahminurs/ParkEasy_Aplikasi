import 'package:flutter/material.dart';

import '../models/registered_vehicle.dart';
import '../services/supabase_service.dart';


class EditVehicleScreen extends StatefulWidget {
  const EditVehicleScreen({
    super.key,
    required this.vehicle,
  });

  final RegisteredVehicle vehicle;

  @override
  State<EditVehicleScreen> createState() => _EditVehicleScreenState();
}

class _EditVehicleScreenState extends State<EditVehicleScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _plateController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.vehicle.name);
    _descriptionController = TextEditingController(
      text: widget.vehicle.description,
    );
    _plateController = TextEditingController(text: widget.vehicle.plate);
  }

  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _plateController.dispose();
    super.dispose();
  }

  String get _normalizedPlate {
    return _plateController.text.trim().toUpperCase().replaceAll(
          RegExp(r'\s+'),
          ' ',
        );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      await SupabaseService.instance.updateVehicle(
        widget.vehicle.id,
        plate: _normalizedPlate,
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
      );
      if (!mounted) return;
      final updated = RegisteredVehicle(
        id: widget.vehicle.id,
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        plate: _normalizedPlate,
      );
      Navigator.of(context).pop(EditVehicleResult.updated(updated));
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().contains('duplicate')
          ? 'Plat nomor sudah digunakan kendaraan lain.'
          : 'Gagal menyimpan perubahan. Coba lagi.';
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

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1C2026),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Hapus Kendaraan',
          style: TextStyle(
            color: Color(0xFFDFE2EB),
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          'Hapus "${widget.vehicle.name}" (${widget.vehicle.plate})?\nTindakan ini tidak dapat dibatalkan.',
          style: const TextStyle(color: Color(0xFFBBC9CF)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'Batal',
              style: TextStyle(color: Color(0xFF859398)),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Hapus',
              style: TextStyle(
                color: Color(0xFFFFB4AB),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isLoading = true);
    try {
      await SupabaseService.instance.deleteVehicle(widget.vehicle.id);
      if (!mounted) return;
      Navigator.of(context).pop(const EditVehicleResult.deleted());
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(SupabaseService.vehicleDeleteErrorMessageForUser(e)),
          backgroundColor: const Color(0xFFB3261E),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFF10141A);
    const primaryContainer = Color(0xFF00D4FF);
    const outline = Color(0xFF859398);
    const outlineVariant = Color(0xFF3C494E);
    const error = Color(0xFFFFB4AB);
    const surfaceContainerLowest = Color(0xFF0A0E14);

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Stack(
          children: [
            Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
                children: [
                  const SizedBox(height: 52),
                  _VehicleFormField(
                    label: 'NAMA KENDARAAN',
                    controller: _nameController,
                    hintText: 'Masukkan nama kendaraan',
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() {}),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Nama kendaraan wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  _VehicleFormField(
                    label: 'DESKRIPSI KENDARAAN',
                    controller: _descriptionController,
                    hintText: 'Contoh: Electric Performance - Midnight Silver',
                    maxLines: 2,
                    onChanged: (_) => setState(() {}),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Deskripsi kendaraan wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  _VehicleFormField(
                    label: 'PLAT NOMOR',
                    controller: _plateController,
                    hintText: 'Contoh: B 1234 ABC',
                    textInputAction: TextInputAction.done,
                    textCapitalization: TextCapitalization.characters,
                    onChanged: (_) => setState(() {}),
                    fontFamily: 'JetBrainsMono',
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Plat nomor wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 18),
                  _EditPlatePreview(
                    plate: _normalizedPlate.isEmpty ? 'B 1234 TES' : _normalizedPlate,
                    outline: outline,
                    outlineVariant: outlineVariant,
                    primaryContainer: primaryContainer,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Pratinjau visual plat nomor Anda',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: outline,
                      fontSize: 10,
                      fontStyle: FontStyle.italic,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 44),
                  OutlinedButton.icon(
                    onPressed: _isLoading ? null : _delete,
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                    label: const Text('HAPUS KENDARAAN'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: error,
                      minimumSize: const Size.fromHeight(72),
                      side: BorderSide(color: error.withValues(alpha: 0.2)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      textStyle: const TextStyle(
                        fontFamily: 'SpaceGrotesk',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _buildTopBar(
              context: context,
              primaryContainer: primaryContainer,
              surfaceContainerLowest: surfaceContainerLowest,
              onSave: _isLoading ? null : _save,
              isLoading: _isLoading,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar({
    required BuildContext context,
    required Color primaryContainer,
    required Color surfaceContainerLowest,
    required VoidCallback? onSave,
    required bool isLoading,
  }) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: surfaceContainerLowest.withValues(alpha: 0.78),
          border: Border(
            bottom: BorderSide(color: primaryContainer.withValues(alpha: 0.08)),
          ),
        ),
        child: Row(
          children: [
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back_rounded),
              color: Colors.white70,
            ),
            Text(
              'Edit Kendaraan',
              style: TextStyle(
                color: primaryContainer,
                fontFamily: 'SpaceGrotesk',
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: onSave,
              child: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF00D4FF),
                      ),
                    )
                  : Text(
                      'Simpan',
                      style: TextStyle(
                        color: primaryContainer,
                        fontFamily: 'SpaceGrotesk',
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class EditVehicleResult {
  const EditVehicleResult.updated(this.vehicle) : deleted = false;

  const EditVehicleResult.deleted()
      : vehicle = null,
        deleted = true;

  final RegisteredVehicle? vehicle;
  final bool deleted;
}

class _VehicleFormField extends StatelessWidget {
  const _VehicleFormField({
    required this.label,
    required this.controller,
    required this.hintText,
    required this.validator,
    required this.onChanged,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.maxLines = 1,
    this.fontFamily,
    this.fontWeight,
    this.letterSpacing,
  });

  final String label;
  final TextEditingController controller;
  final String hintText;
  final FormFieldValidator<String> validator;
  final ValueChanged<String> onChanged;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final int maxLines;
  final String? fontFamily;
  final FontWeight? fontWeight;
  final double? letterSpacing;

  @override
  Widget build(BuildContext context) {
    const onSurface = Color(0xFFDFE2EB);
    const outline = Color(0xFF859398);
    const outlineVariant = Color(0xFF3C494E);
    const surfaceContainerLowest = Color(0xFF0A0E14);
    const primaryContainer = Color(0xFF00D4FF);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(
            label,
            style: const TextStyle(
              color: outline,
              fontFamily: 'SpaceGrotesk',
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
            ),
          ),
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: controller,
          validator: validator,
          onChanged: onChanged,
          textInputAction: textInputAction,
          textCapitalization: textCapitalization,
          maxLines: maxLines,
          style: TextStyle(
            color: onSurface,
            fontSize: 15,
            fontWeight: fontWeight ?? FontWeight.w500,
            fontFamily: fontFamily,
            letterSpacing: letterSpacing,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: TextStyle(
              color: outline.withValues(alpha: 0.65),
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
              borderSide: const BorderSide(color: primaryContainer, width: 2),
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
}

class _EditPlatePreview extends StatelessWidget {
  const _EditPlatePreview({
    required this.plate,
    required this.outline,
    required this.outlineVariant,
    required this.primaryContainer,
  });

  final String plate;
  final Color outline;
  final Color outlineVariant;
  final Color primaryContainer;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 290),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF181C22), Color(0xFF0A0E14)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: primaryContainer.withValues(alpha: 0.08),
              blurRadius: 20,
            ),
          ],
          border: Border.all(color: outlineVariant.withValues(alpha: 0.18)),
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
          decoration: BoxDecoration(
            color: const Color(0xFF31353C),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: outlineVariant.withValues(alpha: 0.22), width: 2),
          ),
          child: Stack(
            children: [
              Positioned(top: 0, left: 0, child: _bolt(outline)),
              Positioned(top: 0, right: 0, child: _bolt(outline)),
              Positioned(bottom: 0, left: 0, child: _bolt(outline)),
              Positioned(bottom: 0, right: 0, child: _bolt(outline)),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      plate,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFDFE2EB),
                        fontFamily: 'JetBrainsMono',
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.only(top: 6),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: outlineVariant.withValues(alpha: 0.28)),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '08 • 28',
                          style: TextStyle(
                            color: outline,
                            fontFamily: 'JetBrainsMono',
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Positioned(
                right: 8,
                bottom: 2,
                child: Text(
                  'KORLANTAS POLRI',
                  style: TextStyle(
                    color: primaryContainer.withValues(alpha: 0.35),
                    fontSize: 8,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bolt(Color color) {
    return Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }
}

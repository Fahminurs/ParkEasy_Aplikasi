class RegisteredVehicle {
  final String id; // vehicle_id dari Supabase (UUID). Kosong saat belum disimpan ke DB.
  final String plate;
  final String name;
  final String description;

  const RegisteredVehicle({
    this.id = '',
    required this.plate,
    required this.name,
    required this.description,
  });
}


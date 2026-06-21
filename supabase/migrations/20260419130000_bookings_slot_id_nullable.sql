-- Izinkan INSERT booking dari app tanpa slot yang sudah ditetapkan (slot diisi nanti / alat).
-- Abaikan jika kolom `slot_id` tidak ada di proyek Anda.

DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM information_schema.columns
    WHERE table_schema = 'public'
      AND table_name = 'bookings'
      AND column_name = 'slot_id'
  ) THEN
    ALTER TABLE public.bookings
      ALTER COLUMN slot_id DROP NOT NULL;
  END IF;
END
$$;

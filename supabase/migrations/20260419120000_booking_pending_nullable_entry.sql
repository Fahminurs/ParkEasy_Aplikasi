-- Booking: status awal `pending`, `entry_time` diisi saat kendaraan lewat alat Anda (Edge Function / webhook).
-- Jalankan di Supabase SQL Editor (urutan penting).
--
-- Integrasi alat: setelah mendeteksi kendaraan, UPDATE baris booking:
--   SET status = 'aktif', entry_time = now() WHERE booking_id = ... AND status = 'pending';
-- (Pastikan RLS / service role mengizinkan.)
--
-- Jika INSERT dari app gagal karena `slot_id` NOT NULL tanpa nilai, sesuaikan skema, mis.:
--   ALTER TABLE public.bookings ALTER COLUMN slot_id DROP NOT NULL;
-- atau isi `slot_id` dari logika server.

-- 1) Tambah nilai enum `pending` (abaikan error jika sudah pernah ditambahkan)
DO $do$
BEGIN
  ALTER TYPE public.booking_status ADD VALUE 'pending';
EXCEPTION
  WHEN duplicate_object THEN NULL;
END
$do$;

-- 2) entry_time boleh NULL sampai masuk area parkir
ALTER TABLE public.bookings
  ALTER COLUMN entry_time DROP DEFAULT;

ALTER TABLE public.bookings
  ALTER COLUMN entry_time DROP NOT NULL;

-- 3) Default status untuk INSERT tanpa kolom status (opsional)
ALTER TABLE public.bookings
  ALTER COLUMN status SET DEFAULT 'pending'::public.booking_status;

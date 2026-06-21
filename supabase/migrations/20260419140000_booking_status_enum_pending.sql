-- Error app: invalid input value for enum booking_status: "pending"
-- Jalankan sekali di Supabase → SQL Editor (butuh PostgreSQL 15+ untuk IF NOT EXISTS).
-- Jika error "syntax error" pada IF NOT EXISTS, gunakan skrip di bawah komentar.

ALTER TYPE public.booking_status ADD VALUE IF NOT EXISTS 'pending';

-- Fallback PostgreSQL lebih lama (tanpa IF NOT EXISTS):
-- DO $do$
-- BEGIN
--   ALTER TYPE public.booking_status ADD VALUE 'pending';
-- EXCEPTION
--   WHEN duplicate_object THEN NULL;
-- END
-- $do$;

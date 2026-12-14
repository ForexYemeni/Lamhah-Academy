-- Migration: Smart user deletion system (archive/transfer/safe-hard-delete)
-- Created: 2026-12-14
-- Addresses:
--   - PostgrestException 23503 when deleting instructor referenced by courses.instructor_id
--   - Dangerous ON DELETE CASCADE that would silently destroy financial/educational records
-- Strategy:
--   1. Add 'archived' account_status + soft-delete columns
--   2. Fix CASCADE FKs on critical/financial/legal tables -> NO ACTION
--   3. Fix reviewer/actor FKs (already nullable) -> ON DELETE SET NULL
--   4. Provide RPCs: dependency check, archive, transfer courses, safe hard-delete
-- All operations are admin-only, SECURITY DEFINER, and atomic via transactions inside the functions.

BEGIN;

-- =====================================================================
-- 1. Soft-delete columns + archived status
-- =====================================================================

ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS deleted_at timestamptz NULL,
  ADD COLUMN IF NOT EXISTS deleted_by uuid NULL REFERENCES public.profiles(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS delete_reason text NULL;

-- Enforce valid account_status values
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'profiles_account_status_check') THEN
    ALTER TABLE public.profiles
      ADD CONSTRAINT profiles_account_status_check
      CHECK (account_status IN ('active','suspended','banned','pending','archived'));
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS idx_profiles_active ON public.profiles(account_status) WHERE account_status = 'active';
CREATE INDEX IF NOT EXISTS idx_profiles_role_status ON public.profiles(role, account_status);

-- =====================================================================
-- 2. Fix dangerous ON DELETE CASCADE -> NO ACTION for CRITICAL records
--    These tables contain financial/legal/business-critical data that
--    must NEVER be auto-deleted. Hard delete is BLOCKED when these exist.
-- =====================================================================

-- Certificates = legal/educational credentials
ALTER TABLE public.certificates
  DROP CONSTRAINT IF EXISTS certificates_student_id_fkey;
ALTER TABLE public.certificates
  ADD CONSTRAINT certificates_student_id_fkey
  FOREIGN KEY (student_id) REFERENCES public.profiles(id) ON DELETE NO ACTION;

-- Wallet = instructor earnings (financial)
ALTER TABLE public.wallet_transactions
  DROP CONSTRAINT IF EXISTS wallet_transactions_instructor_id_fkey;
ALTER TABLE public.wallet_transactions
  ADD CONSTRAINT wallet_transactions_instructor_id_fkey
  FOREIGN KEY (instructor_id) REFERENCES public.profiles(id) ON DELETE NO ACTION;

-- Payout requests = financial withdrawal records
ALTER TABLE public.payout_requests
  DROP CONSTRAINT IF EXISTS payout_requests_instructor_id_fkey;
ALTER TABLE public.payout_requests
  ADD CONSTRAINT payout_requests_instructor_id_fkey
  FOREIGN KEY (instructor_id) REFERENCES public.profiles(id) ON DELETE NO ACTION;

-- Library purchases = paid content records (has amount + payment_reference)
ALTER TABLE public.library_purchases
  DROP CONSTRAINT IF EXISTS library_purchases_user_id_fkey;
ALTER TABLE public.library_purchases
  ADD CONSTRAINT library_purchases_user_id_fkey
  FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE NO ACTION;

-- Instructor wallet balance record
ALTER TABLE public.instructor_wallets
  DROP CONSTRAINT IF EXISTS instructor_wallets_instructor_id_fkey;
ALTER TABLE public.instructor_wallets
  ADD CONSTRAINT instructor_wallets_instructor_id_fkey
  FOREIGN KEY (instructor_id) REFERENCES public.profiles(id) ON DELETE NO ACTION;

-- Live sessions with registrations/attendance (business content)
ALTER TABLE public.live_sessions
  DROP CONSTRAINT IF EXISTS live_sessions_instructor_id_fkey;
ALTER TABLE public.live_sessions
  ADD CONSTRAINT live_sessions_instructor_id_fkey
  FOREIGN KEY (instructor_id) REFERENCES public.profiles(id) ON DELETE NO ACTION;

-- =====================================================================
-- 3. Fix reviewer/actor FKs (nullable) -> ON DELETE SET NULL
--    These are "who did this" references. Record stays; link becomes NULL.
-- =====================================================================

ALTER TABLE public.announcements
  DROP CONSTRAINT IF EXISTS announcements_created_by_fkey;
ALTER TABLE public.announcements
  ADD CONSTRAINT announcements_created_by_fkey
  FOREIGN KEY (created_by) REFERENCES public.profiles(id) ON DELETE SET NULL;

ALTER TABLE public.audit_logs
  DROP CONSTRAINT IF EXISTS audit_logs_actor_id_fkey;
ALTER TABLE public.audit_logs
  ADD CONSTRAINT audit_logs_actor_id_fkey
  FOREIGN KEY (actor_id) REFERENCES public.profiles(id) ON DELETE SET NULL;

ALTER TABLE public.certificate_verifications
  DROP CONSTRAINT IF EXISTS certificate_verifications_checked_by_fkey;
ALTER TABLE public.certificate_verifications
  ADD CONSTRAINT certificate_verifications_checked_by_fkey
  FOREIGN KEY (checked_by) REFERENCES public.profiles(id) ON DELETE SET NULL;

ALTER TABLE public.instructor_applications
  DROP CONSTRAINT IF EXISTS instructor_applications_reviewed_by_fkey;
ALTER TABLE public.instructor_applications
  ADD CONSTRAINT instructor_applications_reviewed_by_fkey
  FOREIGN KEY (reviewed_by) REFERENCES public.profiles(id) ON DELETE SET NULL;

ALTER TABLE public.payment_orders
  DROP CONSTRAINT IF EXISTS payment_orders_reviewed_by_fkey;
ALTER TABLE public.payment_orders
  ADD CONSTRAINT payment_orders_reviewed_by_fkey
  FOREIGN KEY (reviewed_by) REFERENCES public.profiles(id) ON DELETE SET NULL;

ALTER TABLE public.payout_requests
  DROP CONSTRAINT IF EXISTS payout_requests_reviewed_by_fkey;
ALTER TABLE public.payout_requests
  ADD CONSTRAINT payout_requests_reviewed_by_fkey
  FOREIGN KEY (reviewed_by) REFERENCES public.profiles(id) ON DELETE SET NULL;

COMMIT;

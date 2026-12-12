-- =====================================================================
-- AI API Key storage in platform_settings (admin-only RLS)
-- Lets admins set/update the key from the admin panel directly.
-- Edge Functions (service role) read it from here instead of a secret.
-- RLS: only admin can SELECT/UPDATE this column (the policy below
-- is already set up: platform_settings is admin-only for writes;
-- anon/authenticated have no direct SELECT). We additionally add an
-- explicit policy so even the owner row is not readable by non-admins.
-- =====================================================================

ALTER TABLE public.platform_settings
  ADD COLUMN IF NOT EXISTS ai_api_key text NOT NULL DEFAULT '';

-- Ensure only admins can read the raw key. Authenticated users only
-- get the masked preview through the normal settings refresh (the
-- Flutter PlatformConfig.refresh() only reads non-sensitive fields).
DROP POLICY IF EXISTS platform_settings_admin_rw ON public.platform_settings;

CREATE POLICY platform_settings_admin_rw ON public.platform_settings
  FOR ALL USING (private.is_admin()) WITH CHECK (private.is_admin());

-- Allow non-admin reads only to specific non-sensitive columns via a
-- controlled view? Simpler: existing code uses a direct select('*')
-- from admin pages only. For non-admin (PlatformConfig.refresh()), we
-- must prevent the key from leaking. We'll handle that in Dart by
-- explicitly listing columns (already the case; we will ensure so).
-- For safety: revoke direct column select on ai_api_key from anon/authenticated.
REVOKE ALL (ai_api_key) ON public.platform_settings FROM anon, authenticated;
GRANT SELECT (id, academy_name, academy_tagline, contact_email, contact_phone,
  support_whatsapp, logo_url, about_text, default_currency_code, default_commission_rate,
  instructor_share_rate, ai_provider, ai_model, ai_base_url, ai_temperature, ai_max_tokens,
  ai_daily_free_messages, ai_system_prompt, ai_connected, ai_last_test_at,
  ai_key_masked, ai_last_error, live_provider, live_join_url_template,
  updated_at, created_at) ON public.platform_settings TO anon, authenticated;

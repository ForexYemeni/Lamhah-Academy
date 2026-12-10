-- Fix platform_settings column-level permissions.
-- Problem: The ai_api_key REVOKE migration accidentally removed INSERT/UPDATE
-- on all columns for anon/authenticated, leaving only SELECT. Admin needs
-- INSERT/UPDATE on all columns EXCEPT ai_api_key (which is only writable via
-- service-role inside Edge Functions).

-- 1. Grant table-level SELECT back to anon/authenticated
GRANT SELECT ON platform_settings TO anon, authenticated;

-- 2. Grant UPDATE/INSERT to authenticated on all safe columns (NOT ai_api_key)
GRANT UPDATE (id, academy_name, academy_tagline, contact_email, contact_phone,
  support_whatsapp, logo_url, about_text, default_academy_commission_rate,
  agreement_title, agreement_terms, live_provider, live_join_url_template,
  ai_provider, ai_model, ai_base_url, ai_temperature, ai_max_tokens,
  ai_daily_free_messages, ai_system_prompt, ai_connected, ai_last_test_at,
  ai_key_masked, ai_last_error, ai_subscriptions_enabled, updated_at)
  ON platform_settings TO authenticated;

-- ai_api_key column remains NOT selectable/updatable by anon/authenticated
-- Only service_role (Edge Functions) can read/write it.

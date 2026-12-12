// Lamhah Academy — Edge Function Sources
// ======================================
// These functions are deployed to the Supabase project:
//
//  1. library-access
//     Verifies the caller has entitlement to a library item
//     (free / paid purchase / admin) and returns a signed URL
//     (1 hour TTL) to the private bucket `library-files`.
//     Uses service-role on the server only; Flutter only gets
//     back a short-lived signed URL.
//
//  2. ai-test-connection
//     Admin-only. Sends a minimal "ping" to the configured AI
//     provider using the secret AI_API_KEY (server-side), and
//     flips platform_settings.ai_connected on success. The raw
//     key is never returned to the client.
//
//  3. ai-chat
//     For every authenticated user. Server-side checks:
//       - ai_enabled toggle must be ON
//       - ai_connected must be true
//       - get_ai_entitlement() returns can_send = true (daily cap not hit)
//       - AI_API_KEY secret must exist
//     Then calls the provider with system prompt + last 10 messages
//     (capped), stores user+assistant messages in ai_chat_messages,
//     calls increment_ai_usage() to bump daily + monthly counters
//     and log usage + cost. Returns reply + token count to Flutter.
//
// The full TypeScript source for these three functions is embedded
// in the migration record in Supabase (see Edge Function IDs in the
// session log). To re-deploy: see DEPLOYMENT_GUIDE/DEPLOYMENT.md.

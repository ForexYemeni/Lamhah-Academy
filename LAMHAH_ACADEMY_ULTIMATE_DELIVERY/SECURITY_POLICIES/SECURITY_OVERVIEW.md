# Security Overview — نظرة عامة على الأمان

## RLS (Row Level Security)
All new tables have RLS enabled with precise per-role policies:
- **Community**: users see posts (excluding blocked users); only author edits own posts; reports/moderation require `moderate_community`.
- **Live Sessions**: approved sessions readable; instructor owns own sessions; admin approves/cancels; students register/cancel own registrations.
- **Library**: published items readable; purchases owned by user; signed URL issued only after entitlement check server-side.
- **Medical Cases**: published cases readable; attempts/discussion owned by user; review/publish requires `review_medical_cases`/`publish_medical_cases`.
- **Atlas**: systems/organs/queries readable; organ edit requires `manage_atlas`; attempts owned by user.
- **AI**: plans public readable; usage/subscriptions/chat owned by user; all admin-write policies.
- **Staff**: staff tables readable by owner + admin; salary/payment data restricted to admin + owner via policies.

## Private Storage + Signed URLs
- `library-files` bucket is **private**.
- Flutter never sees the raw path. Access only via `library-access` Edge Function which:
  1. Verifies JWT.
  2. Confirms item is published.
  3. Confirms user is admin, item is free, allowed-role, OR has a `paid` library_purchase record.
  4. Generates a 1-hour signed URL via service role.

## API Key Security (AI)
- `AI_API_KEY` is a **Supabase secret**, never stored in DB or Flutter.
- DB stores only a masked prefix/suffix + `ai_connected` boolean.
- UI masks the key; Edge Functions have access via Deno.env at runtime only.
- No logging of the key (error messages truncate provider responses).

## Permission Checks Server-Side
- `ai-chat` calls `get_ai_entitlement()` (DB function, SECURITY DEFINER) to enforce daily/monthly caps before sending any message.
- `increment_ai_usage()` is SECURITY DEFINER and only increments for the authenticated user.
- Live attendance insertion uses PK on (session_id, student_id) to prevent double-counting.
- Community block enforcement is in RLS (blocked users' posts/comments excluded from SELECT).

## No Service Key in Flutter
The Flutter app only uses the anon key. All privileged operations
(create signed URLs, call AI, update usage counters) are mediated
through Edge Functions or SECURITY DEFINER SQL functions that
enforce access rules.

## Anti-Self-Promotion
- Staff membership/role assignment restricted to admin via RLS.
- No policy allows a non-admin to flip their own role to admin or
  grant themselves higher permissions.

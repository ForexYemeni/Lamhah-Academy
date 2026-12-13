-- Bug fixes and UX improvements for admin/instructor/community access

-- 1. Fix: regular users could not upsert their own community_membership row
-- (only admin had ALL policy). Add self-insert/update for members so they
-- can join the community automatically on first post.
INSERT INTO community_memberships (user_id, can_post, suspended)
SELECT id, true, false FROM profiles
WHERE id NOT IN (SELECT user_id FROM community_memberships WHERE user_id IS NOT NULL)
AND role IN ('student','instructor','admin')
ON CONFLICT (user_id) DO NOTHING;

DROP POLICY IF EXISTS community_memberships_self_upsert ON community_memberships;
CREATE POLICY community_memberships_self_upsert ON community_memberships
  FOR INSERT TO authenticated
  WITH CHECK (user_id = auth.uid());

DROP POLICY IF EXISTS community_memberships_self_update ON community_memberships;
CREATE POLICY community_memberships_self_update ON community_memberships
  FOR UPDATE TO authenticated
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

-- 2. Ensure all existing users have a community membership if community is enabled
--    so the "canPost" check works correctly.

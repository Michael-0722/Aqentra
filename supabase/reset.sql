-- ==============================================================================
-- AQENTRA: Complete 3NF Database Reset & Clean Wipe Script
-- Run this in Supabase SQL Editor to wipe all Aqentra tables, views, and functions.
-- After running this, run schema.sql (and optionally seed.sql) for a clean 3NF setup.
-- ==============================================================================

-- 1. Drop views & tables in reverse dependency order
drop view if exists public.v_tutoring_sessions cascade;

drop table if exists public.wallet_transactions cascade;
drop table if exists public.platform_settings cascade;
drop table if exists public.reports cascade;
drop table if exists public.tutor_application_subjects cascade;
drop table if exists public.tutor_applications cascade;
drop table if exists public.notifications cascade;
drop table if exists public.study_resources cascade;
drop table if exists public.chat_messages cascade;
drop table if exists public.session_reviews cascade;
drop table if exists public.tutoring_sessions cascade;
drop table if exists public.answer_likes cascade;
drop table if exists public.question_likes cascade;
drop table if exists public.answers cascade;
drop table if exists public.question_attachments cascade;
drop table if exists public.questions cascade;
drop table if exists public.tutor_supported_durations cascade;
drop table if exists public.tutor_availability_days cascade;
drop table if exists public.profile_subjects cascade;
drop table if exists public.profiles cascade;
drop table if exists public.subjects cascade;
drop table if exists public.colleges cascade;
drop table if exists public.academic_levels cascade;

-- 2. Drop custom stored procedures & trigger functions
drop function if exists public.ensure_subject(text) cascade;
drop function if exists public.handle_new_user() cascade;
drop function if exists public.maintain_question_answer_count() cascade;
drop function if exists public.award_xp(uuid, integer) cascade;
drop function if exists public.toggle_question_like(uuid, uuid) cascade;
drop function if exists public.toggle_answer_like(uuid, uuid) cascade;
drop function if exists public.is_platform_admin(uuid) cascade;
drop function if exists public.protect_sensitive_profile_fields() cascade;
drop function if exists public.book_tutoring_session(uuid, text, text, timestamptz, integer) cascade;
drop function if exists public.complete_tutoring_session(uuid) cascade;
drop function if exists public.decline_or_cancel_session(uuid, boolean) cascade;
drop function if exists public.topup_wallet(numeric, text) cascade;
drop function if exists public.request_tutor_withdrawal(numeric, text) cascade;
drop function if exists public.approve_withdrawal(uuid) cascade;
drop function if exists public.reject_withdrawal(uuid) cascade;
drop function if exists public.update_platform_fee_percent(numeric) cascade;
drop function if exists public.submit_session_rating(uuid, numeric, text) cascade;
drop function if exists public.increment_resource_downloads(uuid) cascade;

-- 3. Clean up sample seed users from Supabase Auth (if previously inserted)
delete from auth.identities where user_id in (
  '00000000-0000-0000-0000-000000000000',
  '00000000-0000-0000-0000-000000000001',
  '00000000-0000-0000-0000-000000000002',
  '00000000-0000-0000-0000-000000000003',
  '00000000-0000-0000-0000-000000000004'
);

delete from auth.users where id in (
  '00000000-0000-0000-0000-000000000000',
  '00000000-0000-0000-0000-000000000001',
  '00000000-0000-0000-0000-000000000002',
  '00000000-0000-0000-0000-000000000003',
  '00000000-0000-0000-0000-000000000004'
);

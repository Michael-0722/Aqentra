-- ==============================================================================
-- AQENTRA: Strict 3rd Normal Form (3NF) PostgreSQL Schema for Supabase
-- Vibrant Campus Social & Academic Peer Tutoring Platform
-- ==============================================================================

create extension if not exists "uuid-ossp";
create extension if not exists "pgcrypto";

-- ==============================================================================
-- 1. MASTER ACADEMIC LOOKUP TABLES (1NF / 3NF Domain Entities)
-- ==============================================================================
create table if not exists public.colleges (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name text not null unique,
  created_at timestamptz default now()
);

insert into public.colleges (code, name) values
  ('CCE', 'College of Computing Education (CCE)'),
  ('CEE', 'College of Engineering Education (CEE)'),
  ('CAE', 'College of Accounting Education (CAE)'),
  ('CBAE', 'College of Business Administration Education (CBAE)'),
  ('CASE', 'College of Arts and Sciences Education (CASE)'),
  ('CHSE', 'College of Health Sciences Education (CHSE)'),
  ('CAFAE', 'College of Architecture & Fine Arts (CAFAE)'),
  ('CCJE', 'College of Criminal Justice Education (CCJE)'),
  ('CHE', 'College of Hospitality Education (CHE)'),
  ('CTE', 'College of Teacher Education (CTE)'),
  ('CLE', 'College of Legal Education (CLE)')
on conflict (code) do update set name = excluded.name;

create table if not exists public.academic_levels (
  code text primary key,
  sort_order integer not null unique
);

insert into public.academic_levels (code, sort_order) values
  ('1st Year', 1),
  ('2nd Year', 2),
  ('3rd Year', 3),
  ('4th Year', 4),
  ('Graduate / Law', 5)
on conflict (code) do update set sort_order = excluded.sort_order;

-- ==============================================================================
-- 2. PROFILES TABLE (Atomic 1NF/3NF Attributes Only — No Repeating Arrays)
-- Linked directly to Supabase Auth (auth.users)
-- ==============================================================================
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  first_name text not null default '',
  last_name text not null default '',
  display_name text generated always as (
    coalesce(nullif(trim(coalesce(first_name, '') || ' ' || coalesce(last_name, '')), ''), 'Anonymous')
  ) stored,
  email text,
  avatar_url text,
  academic_level text default '1st Year' references public.academic_levels(code),
  college_id uuid references public.colleges(id) on delete set null,
  school_name text,
  bio text,
  is_tutor boolean default false,
  is_verified boolean default false,
  is_admin boolean default false,
  is_moderator boolean default false,
  is_tutor_pending boolean default false,
  is_online boolean default false,
  xp integer default 0 check (xp >= 0),
  streak integer default 0 check (streak >= 0),
  rating numeric(3,2) default 5.0 check (rating >= 0.0 and rating <= 5.0),
  session_count integer default 0 check (session_count >= 0),
  setup_complete boolean default false,
  hourly_rate numeric(10,2) default 0.00 check (hourly_rate >= 0),
  wallet_balance numeric(12,2) default 0.00 check (wallet_balance >= 0),
  withdrawable_balance numeric(12,2) default 0.00 check (withdrawable_balance >= 0),
  pending_escrow numeric(12,2) default 0.00 check (pending_escrow >= 0),
  campus_points integer default 0 check (campus_points >= 0),
  equipped_cosmetic text,
  equipped_badges text[] default '{}',
  inventory text[] default '{}',
  claimed_achievements text[] default '{}',
  available_window text default '2:00 PM - 6:00 PM',
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

alter table public.profiles add column if not exists withdrawable_balance numeric(12,2) default 0.00;
alter table public.profiles add column if not exists equipped_badges text[] default '{}';
alter table public.profiles add column if not exists inventory text[] default '{}';
alter table public.profiles add column if not exists claimed_achievements text[] default '{}';
alter table public.profiles add column if not exists is_moderator boolean default false;

create index if not exists idx_profiles_is_tutor on public.profiles(is_tutor);
create index if not exists idx_profiles_is_verified on public.profiles(is_verified);
create index if not exists idx_profiles_xp on public.profiles(xp desc);
create index if not exists idx_profiles_hourly_rate on public.profiles(hourly_rate);
create index if not exists idx_profiles_college_id on public.profiles(college_id);

-- ==============================================================================
-- 3. SUBJECT CATALOG & PROFILE JUNCTION TABLES (Eliminates Repeating Groups)
-- ==============================================================================
create table if not exists public.subjects (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  college_id uuid references public.colleges(id) on delete set null,
  is_custom boolean not null default false,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz default now()
);

create index if not exists idx_subjects_college_id on public.subjects(college_id);
create unique index if not exists idx_subjects_name_lower on public.subjects(lower(name));

insert into public.subjects (name, college_id, is_custom)
select v.name, c.id, false
from (values
  ('Computer Science', 'CCE'),
  ('Information Technology', 'CCE'),
  ('Entertainment & Multimedia Computing', 'CCE'),
  ('Data Structures & Algorithms', 'CCE'),
  ('Civil Engineering', 'CEE'),
  ('Electrical Engineering', 'CEE'),
  ('Mechanical Engineering', 'CEE'),
  ('Electronics Engineering', 'CEE'),
  ('Computer Engineering', 'CEE'),
  ('Industrial Engineering', 'CEE'),
  ('Engineering', 'CEE'),
  ('Accountancy', 'CAE'),
  ('Accounting Information System', 'CAE'),
  ('Internal Auditing', 'CAE'),
  ('Financial Management', 'CBAE'),
  ('Marketing Management', 'CBAE'),
  ('Human Resource Management', 'CBAE'),
  ('Operations Management', 'CBAE'),
  ('Business Economics', 'CBAE'),
  ('Economics', 'CBAE'),
  ('Mathematics', 'CASE'),
  ('Physics', 'CASE'),
  ('Chemistry', 'CASE'),
  ('Biology', 'CASE'),
  ('Psychology', 'CASE'),
  ('Communication', 'CASE'),
  ('English Language', 'CASE'),
  ('Political Science', 'CASE'),
  ('Literature & Writing', 'CASE'),
  ('History', 'CASE'),
  ('Nursing', 'CHSE'),
  ('Medical Technology', 'CHSE'),
  ('Pharmacy', 'CHSE'),
  ('Midwifery', 'CHSE'),
  ('Architecture', 'CAFAE'),
  ('Fine Arts', 'CAFAE'),
  ('Criminology', 'CCJE'),
  ('Hospitality Management', 'CHE'),
  ('Tourism Management', 'CHE'),
  ('Elementary Education', 'CTE'),
  ('Secondary Education', 'CTE'),
  ('Early Childhood Education', 'CTE'),
  ('Physical Education', 'CTE'),
  ('Juris Doctor / Law', 'CLE')
) as v(name, college_code)
join public.colleges c on c.code = v.college_code
on conflict (name) do update set college_id = excluded.college_id;

create table if not exists public.profile_subjects (
  profile_id uuid not null references public.profiles(id) on delete cascade,
  subject_id uuid not null references public.subjects(id) on delete cascade,
  created_at timestamptz default now(),
  primary key (profile_id, subject_id)
);

create index if not exists idx_profile_subjects_subject_id on public.profile_subjects(subject_id);

create table if not exists public.tutor_availability_days (
  profile_id uuid not null references public.profiles(id) on delete cascade,
  day_of_week text not null check (day_of_week in ('Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun')),
  primary key (profile_id, day_of_week)
);

create table if not exists public.tutor_supported_durations (
  profile_id uuid not null references public.profiles(id) on delete cascade,
  duration_minutes integer not null check (duration_minutes in (15, 30, 45, 60, 90, 120)),
  primary key (profile_id, duration_minutes)
);

-- ==============================================================================
-- 4. QUESTIONS, ATTACHMENTS, ANSWERS & LIKES (3NF — No Array Columns)
-- ==============================================================================
create table if not exists public.questions (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.profiles(id) on delete cascade,
  subject_id uuid not null references public.subjects(id) on delete restrict,
  academic_level text default '1st Year' references public.academic_levels(code),
  title text not null,
  body text not null,
  is_anonymous boolean default false,
  is_flagged boolean default false,
  flag_count integer default 0,
  view_count integer default 0 check (view_count >= 0),
  like_count integer default 0 check (like_count >= 0),
  answer_count integer default 0 check (answer_count >= 0),
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

create index if not exists idx_questions_author_id on public.questions(author_id);
create index if not exists idx_questions_subject_id on public.questions(subject_id);
create index if not exists idx_questions_created_at on public.questions(created_at desc);

create table if not exists public.question_attachments (
  id uuid primary key default gen_random_uuid(),
  question_id uuid not null references public.questions(id) on delete cascade,
  file_url text not null,
  sort_order integer not null default 0 check (sort_order >= 0),
  created_at timestamptz default now()
);

create index if not exists idx_question_attachments_q_id on public.question_attachments(question_id, sort_order);

create table if not exists public.answers (
  id uuid primary key default gen_random_uuid(),
  question_id uuid not null references public.questions(id) on delete cascade,
  author_id uuid not null references public.profiles(id) on delete cascade,
  body text not null,
  is_best boolean default false,
  like_count integer default 0 check (like_count >= 0),
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

create index if not exists idx_answers_question_id on public.answers(question_id);
create index if not exists idx_answers_author_id on public.answers(author_id);

create table if not exists public.question_likes (
  question_id uuid not null references public.questions(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz default now(),
  primary key (question_id, user_id)
);

create table if not exists public.answer_likes (
  answer_id uuid not null references public.answers(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz default now(),
  primary key (answer_id, user_id)
);

-- ==============================================================================
-- 5. TUTORING SESSIONS, SESSION REVIEWS & 1-ON-1 CHAT (Strict 3NF)
-- Note: Derived amounts (total_amount, platform_fee, tutor_payout) are NOT
-- stored redundantly; they are computed from (hourly_rate, duration_minutes, fee_percent)
-- in the SQL view v_tutoring_sessions and escrow RPCs.
-- Reviews are normalized into session_reviews so unrated sessions hold zero NULLs.
-- ==============================================================================
create table if not exists public.tutoring_sessions (
  id uuid primary key default gen_random_uuid(),
  tutor_id uuid not null references public.profiles(id) on delete cascade,
  student_id uuid not null references public.profiles(id) on delete cascade,
  subject_id uuid not null references public.subjects(id) on delete restrict,
  description text default '',
  scheduled_at timestamptz not null,
  duration_minutes integer not null default 60 check (duration_minutes > 0),
  status text not null default 'pending' check (status in ('pending', 'accepted', 'declined', 'completed', 'cancelled')),
  hourly_rate numeric(10,2) not null default 0.00 check (hourly_rate >= 0),
  fee_percent numeric(5,2) not null default 15.00 check (fee_percent >= 0 and fee_percent <= 50),
  payment_status text not null default 'free' check (payment_status in ('free', 'held_in_escrow', 'released', 'refunded')),
  meet_link text,
  created_at timestamptz default now()
);

create index if not exists idx_sessions_tutor_id on public.tutoring_sessions(tutor_id);
create index if not exists idx_sessions_student_id on public.tutoring_sessions(student_id);
create index if not exists idx_sessions_subject_id on public.tutoring_sessions(subject_id);
create index if not exists idx_sessions_payment_status on public.tutoring_sessions(payment_status);

create table if not exists public.session_reviews (
  session_id uuid primary key references public.tutoring_sessions(id) on delete cascade,
  reviewer_id uuid not null references public.profiles(id) on delete cascade,
  rating numeric(2,1) not null check (rating >= 1.0 and rating <= 5.0 and (rating * 2) = floor(rating * 2)),
  comment text,
  created_at timestamptz default now()
);

create or replace view public.v_tutoring_sessions as
select
  s.id,
  s.tutor_id,
  s.student_id,
  s.subject_id,
  subj.name as subject_name,
  s.description,
  s.scheduled_at,
  s.duration_minutes,
  s.status,
  s.hourly_rate,
  s.fee_percent,
  round((s.hourly_rate * (s.duration_minutes::numeric / 60.0))::numeric, 2) as total_amount,
  round((round((s.hourly_rate * (s.duration_minutes::numeric / 60.0))::numeric, 2) * (s.fee_percent / 100.0))::numeric, 2) as platform_fee,
  round((
    round((s.hourly_rate * (s.duration_minutes::numeric / 60.0))::numeric, 2)
    - round((round((s.hourly_rate * (s.duration_minutes::numeric / 60.0))::numeric, 2) * (s.fee_percent / 100.0))::numeric, 2)
  )::numeric, 2) as tutor_payout,
  s.payment_status,
  s.meet_link,
  r.rating as student_rating,
  r.comment as review_comment,
  r.created_at as rated_at,
  s.created_at
from public.tutoring_sessions s
join public.subjects subj on subj.id = s.subject_id
left join public.session_reviews r on r.session_id = s.id;

create table if not exists public.chat_messages (
  id uuid primary key default gen_random_uuid(),
  session_id uuid not null references public.tutoring_sessions(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  text text not null,
  is_code_snippet boolean default false,
  code_snippet text,
  language text default 'dart',
  status text not null default 'delivered' check (status in ('sent', 'delivered', 'seen')),
  seen_at timestamptz,
  message_type text not null default 'text',
  attachment_title text,
  attachment_type text,
  attachment_url text,
  reply_to_message_id uuid,
  reply_to_sender_name text,
  reply_to_body text,
  is_edited boolean not null default false,
  edited_at timestamptz,
  is_helpful boolean not null default false,
  created_at timestamptz default now()
);

alter table public.chat_messages add column if not exists status text not null default 'delivered';
alter table public.chat_messages add column if not exists seen_at timestamptz;
alter table public.chat_messages add column if not exists message_type text not null default 'text';
alter table public.chat_messages add column if not exists attachment_title text;
alter table public.chat_messages add column if not exists attachment_type text;
alter table public.chat_messages add column if not exists attachment_url text;
alter table public.chat_messages add column if not exists reply_to_message_id uuid;
alter table public.chat_messages add column if not exists reply_to_sender_name text;
alter table public.chat_messages add column if not exists reply_to_body text;
alter table public.chat_messages add column if not exists is_edited boolean not null default false;
alter table public.chat_messages add column if not exists edited_at timestamptz;
alter table public.chat_messages add column if not exists is_helpful boolean not null default false;

create index if not exists idx_chat_messages_session_id on public.chat_messages(session_id, created_at asc);

-- ==============================================================================
-- 6. STUDY RESOURCES (Normalized to subject_id FK)
-- ==============================================================================
create table if not exists public.study_resources (
  id uuid primary key default gen_random_uuid(),
  uploader_id uuid not null references public.profiles(id) on delete cascade,
  subject_id uuid not null references public.subjects(id) on delete restrict,
  title text not null,
  resource_type text not null check (resource_type in ('Notes', 'PDFs', 'Slides', 'Practice')),
  file_url text not null,
  download_count integer default 0 check (download_count >= 0),
  rating numeric(3,2) default 5.0 check (rating >= 0.0 and rating <= 5.0),
  created_at timestamptz default now()
);

create index if not exists idx_resources_subject_id on public.study_resources(subject_id);
create index if not exists idx_resources_type on public.study_resources(resource_type);

-- ==============================================================================
-- 7. NOTIFICATIONS & ALERTS
-- ==============================================================================
create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references public.profiles(id) on delete cascade,
  actor_id uuid references public.profiles(id) on delete set null,
  type text not null,
  title text not null,
  body text not null,
  route text,
  is_read boolean default false,
  created_at timestamptz default now()
);

create index if not exists idx_notifications_recipient on public.notifications(recipient_id, is_read);

-- ==============================================================================
-- 8. TUTOR APPLICATIONS (Normalized Subjects Junction) & REPORTS
-- ==============================================================================
create table if not exists public.tutor_applications (
  id uuid primary key default gen_random_uuid(),
  applicant_id uuid not null references public.profiles(id) on delete cascade,
  transcript_url text not null,
  id_card_url text not null,
  status text default 'pending' check (status in ('pending', 'approved', 'rejected')),
  reviewer_notes text,
  submitted_at timestamptz default now(),
  reviewed_at timestamptz
);

create table if not exists public.tutor_application_subjects (
  application_id uuid not null references public.tutor_applications(id) on delete cascade,
  subject_id uuid not null references public.subjects(id) on delete cascade,
  primary key (application_id, subject_id)
);

create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.profiles(id) on delete cascade,
  target_type text not null check (target_type in ('question', 'answer', 'user', 'message')),
  target_id text not null,
  reason text not null,
  status text default 'pending' check (status in ('pending', 'reviewed', 'resolved', 'dismissed')),
  created_at timestamptz default now()
);

-- ==============================================================================
-- 8B. PLATFORM SETTINGS & ESCROW WALLET LEDGER
-- ==============================================================================
create table if not exists public.platform_settings (
  id text primary key default 'default',
  platform_fee_percent numeric(5,2) not null default 15.00 check (platform_fee_percent >= 0.00 and platform_fee_percent <= 50.00),
  updated_by uuid references public.profiles(id) on delete set null,
  updated_at timestamptz default now()
);

insert into public.platform_settings (id, platform_fee_percent)
values ('default', 15.00)
on conflict (id) do nothing;

create table if not exists public.wallet_transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references public.profiles(id) on delete set null,
  session_id uuid references public.tutoring_sessions(id) on delete set null,
  type text not null check (type in ('topup', 'escrow_hold', 'tutor_payout', 'platform_fee', 'refund', 'withdrawal', 'shop_purchase')),
  amount numeric(12,2) not null check (amount >= 0),
  description text not null default '',
  payout_qr_url text,
  status text not null default 'completed' check (status in ('completed', 'pending', 'rejected')),
  created_at timestamptz default now()
);

alter table public.questions add column if not exists is_flagged boolean default false;
alter table public.questions add column if not exists flag_count integer default 0;
alter table public.wallet_transactions add column if not exists payout_qr_url text;

create index if not exists idx_wallet_transactions_user_id on public.wallet_transactions(user_id, created_at desc);
create index if not exists idx_wallet_transactions_session_id on public.wallet_transactions(session_id);
create index if not exists idx_wallet_transactions_status on public.wallet_transactions(status);

-- ==============================================================================
-- 9. STORED PROCEDURES & DATABASE TRIGGERS
-- ==============================================================================

-- 9.0 Ensure Subject Exists (Supports both UM Presets & User Custom Subjects in 3NF)
create or replace function public.ensure_subject(p_name text)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_clean text := trim(coalesce(p_name, ''));
  v_subject_id uuid;
begin
  if length(v_clean) < 1 then
    raise exception 'Subject name cannot be empty';
  end if;

  select id into v_subject_id
  from public.subjects
  where lower(name) = lower(v_clean)
  limit 1;

  if v_subject_id is not null then
    return v_subject_id;
  end if;

  insert into public.subjects (name, college_id, is_custom, created_by)
  values (v_clean, null, true, auth.uid())
  on conflict (name) do nothing;

  select id into v_subject_id
  from public.subjects
  where lower(name) = lower(v_clean)
  limit 1;

  return v_subject_id;
end;
$$;

-- 9.1 Auto-create public.profile when a new user signs up via Supabase Auth
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_level text := coalesce(new.raw_user_meta_data->>'academic_level', '1st Year');
  v_full text := trim(coalesce(new.raw_user_meta_data->>'display_name', new.raw_user_meta_data->>'name', split_part(new.email, '@', 1)));
  v_first text := trim(coalesce(new.raw_user_meta_data->>'first_name', ''));
  v_last text := trim(coalesce(new.raw_user_meta_data->>'last_name', ''));
begin
  if new.email is not null and lower(new.email) not like '%@umindanao.edu.ph' then
    raise exception 'Only @umindanao.edu.ph emails are permitted on Aqentra.';
  end if;

  if v_first = '' and v_last = '' and v_full <> '' then
    if position(' ' in v_full) > 0 then
      v_first := trim(substring(v_full from 1 for position(' ' in v_full) - 1));
      v_last := trim(substring(v_full from position(' ' in v_full) + 1));
    else
      v_first := v_full;
      v_last := '';
    end if;
  end if;

  if not exists (select 1 from public.academic_levels where code = v_level) then
    v_level := '1st Year';
  end if;

  insert into public.profiles (
    id,
    first_name,
    last_name,
    email,
    avatar_url,
    academic_level,
    school_name,
    xp,
    streak,
    created_at
  ) values (
    new.id,
    v_first,
    v_last,
    new.email,
    new.raw_user_meta_data->>'avatar_url',
    v_level,
    coalesce(new.raw_user_meta_data->>'school_name', 'UM • Campus'),
    50,
    1,
    now()
  );

  insert into public.tutor_availability_days (profile_id, day_of_week)
  values (new.id, 'Mon'), (new.id, 'Wed'), (new.id, 'Fri')
  on conflict do nothing;

  insert into public.tutor_supported_durations (profile_id, duration_minutes)
  values (new.id, 30), (new.id, 45), (new.id, 60)
  on conflict do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- 9.2 Maintain question answer_count counter
create or replace function public.maintain_question_answer_count()
returns trigger
language plpgsql
as $$
begin
  if tg_op = 'INSERT' then
    update public.questions set answer_count = answer_count + 1 where id = new.question_id;
  elsif tg_op = 'DELETE' then
    update public.questions set answer_count = greatest(0, answer_count - 1) where id = old.question_id;
  end if;
  return null;
end;
$$;

drop trigger if exists on_answer_counter_change on public.answers;
create trigger on_answer_counter_change
  after insert or delete on public.answers
  for each row execute function public.maintain_question_answer_count();

-- 9.3 Atomically award user XP
create or replace function public.award_xp(user_id uuid, xp_delta integer)
returns integer
language plpgsql
security definer
as $$
declare
  new_xp integer;
begin
  update public.profiles
  set xp = xp + xp_delta, updated_at = now()
  where id = user_id
  returning xp into new_xp;
  return new_xp;
end;
$$;

-- 9.4 Atomically toggle Question Like
create or replace function public.increment_question_view(q_id uuid)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  next_views integer;
begin
  update public.questions
  set view_count = view_count + 1
  where id = q_id
  returning view_count into next_views;
  return coalesce(next_views, 0);
end;
$$;

create or replace function public.toggle_question_like(q_id uuid, u_id uuid)
returns boolean
language plpgsql
security definer
as $$
declare
  liked boolean;
begin
  if exists (select 1 from public.question_likes where question_id = q_id and user_id = u_id) then
    delete from public.question_likes where question_id = q_id and user_id = u_id;
    update public.questions set like_count = greatest(0, like_count - 1) where id = q_id;
    liked := false;
  else
    insert into public.question_likes (question_id, user_id) values (q_id, u_id);
    update public.questions set like_count = like_count + 1 where id = q_id;
    liked := true;
  end if;
  return liked;
end;
$$;

-- 9.5 Atomically toggle Answer Like
create or replace function public.toggle_answer_like(a_id uuid, u_id uuid)
returns boolean
language plpgsql
security definer
as $$
declare
  liked boolean;
begin
  if exists (select 1 from public.answer_likes where answer_id = a_id and user_id = u_id) then
    delete from public.answer_likes where answer_id = a_id and user_id = u_id;
    update public.answers set like_count = greatest(0, like_count - 1) where id = a_id;
    liked := false;
  else
    insert into public.answer_likes (answer_id, user_id) values (a_id, u_id);
    update public.answers set like_count = like_count + 1 where id = a_id;
    liked := true;
  end if;
  return liked;
end;
$$;

-- 9.5B Increment study resource download count
create or replace function public.increment_resource_downloads(res_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.study_resources
  set download_count = download_count + 1
  where id = res_id;
end;
$$;

-- 9.6 Platform Admin Helper & Sensitive Profile Guard
create or replace function public.is_platform_admin(check_user_id uuid default auth.uid())
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = check_user_id and is_admin = true
  );
$$;

create or replace function public.is_moderator_or_admin(check_user_id uuid default auth.uid())
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = check_user_id and (is_admin = true or is_moderator = true)
  );
$$;

create or replace function public.protect_sensitive_profile_fields()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null
     or current_setting('aqentra.trusted_rpc', true) = 'true'
     or public.is_platform_admin(auth.uid()) then
    return new;
  end if;

  if new.wallet_balance is distinct from old.wallet_balance
     or new.withdrawable_balance is distinct from old.withdrawable_balance
     or new.pending_escrow is distinct from old.pending_escrow
     or new.campus_points is distinct from old.campus_points
     or new.is_admin is distinct from old.is_admin
     or new.is_moderator is distinct from old.is_moderator
     or new.is_verified is distinct from old.is_verified
     or new.is_tutor is distinct from old.is_tutor then
    raise exception 'Direct modification of privileged or wallet fields is forbidden.';
  end if;

  return new;
end;
$$;

drop trigger if exists trg_protect_sensitive_profile_fields on public.profiles;
create trigger trg_protect_sensitive_profile_fields
  before update on public.profiles
  for each row execute function public.protect_sensitive_profile_fields();

-- 9.7 ACID Escrow Booking, Completion, Refund & Wallet RPCs (3NF Compatible)
create or replace function public.book_tutoring_session(
  p_tutor_id uuid,
  p_subject text,
  p_description text default '',
  p_scheduled_at timestamptz default now(),
  p_duration_minutes integer default 60,
  p_payment_method text default 'Wallet'
)
returns public.tutoring_sessions
language plpgsql
security definer
set search_path = public
as $$
declare
  v_student_id uuid := auth.uid();
  v_tutor public.profiles;
  v_student public.profiles;
  v_subject_id uuid;
  v_fee_percent numeric(5,2);
  v_total numeric(12,2);
  v_payment_status text;
  v_session public.tutoring_sessions;
  v_duration integer := greatest(1, coalesce(p_duration_minutes, 60));
begin
  if v_student_id is null then
    raise exception 'Authentication required';
  end if;
  if v_student_id = p_tutor_id then
    raise exception 'Cannot book a tutoring session with yourself';
  end if;

  perform set_config('aqentra.trusted_rpc', 'true', true);

  v_subject_id := public.ensure_subject(p_subject);

  if v_student_id < p_tutor_id then
    select * into v_student from public.profiles where id = v_student_id for update;
    select * into v_tutor from public.profiles where id = p_tutor_id for update;
  else
    select * into v_tutor from public.profiles where id = p_tutor_id for update;
    select * into v_student from public.profiles where id = v_student_id for update;
  end if;

  if v_student.id is null or v_tutor.id is null then
    raise exception 'Student or tutor profile not found';
  end if;

  if exists (
    select 1
    from public.tutoring_sessions s
    where s.tutor_id = p_tutor_id
      and s.status = 'accepted'
      and p_scheduled_at < (s.scheduled_at + make_interval(mins => s.duration_minutes))
      and (p_scheduled_at + make_interval(mins => v_duration)) > s.scheduled_at
  ) then
    raise exception 'That time overlaps an already accepted session';
  end if;

  select coalesce(platform_fee_percent, 15.00)
    into v_fee_percent
    from public.platform_settings
    where id = 'default';
  v_fee_percent := coalesce(v_fee_percent, 15.00);

  v_total := round((coalesce(v_tutor.hourly_rate, 0.00) * (v_duration::numeric / 60.0))::numeric, 2);

  if v_total > 0 then
    v_payment_status := 'held_in_escrow';
    if coalesce(p_payment_method, 'Wallet') = 'Wallet' then
      if coalesce(v_student.wallet_balance, 0.00) < v_total then
        raise exception 'Insufficient wallet balance';
      end if;
      update public.profiles
        set wallet_balance = round((wallet_balance - v_total)::numeric, 2),
            pending_escrow = round((pending_escrow + v_total)::numeric, 2),
            updated_at = now()
        where id = v_student_id;
    else
      update public.profiles
        set pending_escrow = round((pending_escrow + v_total)::numeric, 2),
            updated_at = now()
        where id = v_student_id;
    end if;
  else
    v_payment_status := 'free';
  end if;

  insert into public.tutoring_sessions (
    tutor_id, student_id, subject_id, description, scheduled_at, duration_minutes,
    status, hourly_rate, fee_percent, payment_status
  ) values (
    p_tutor_id, v_student_id, v_subject_id, coalesce(p_description, ''), p_scheduled_at, v_duration,
    'pending', coalesce(v_tutor.hourly_rate, 0.00), v_fee_percent, v_payment_status
  ) returning * into v_session;

  if v_total > 0 then
    insert into public.wallet_transactions (
      user_id, session_id, type, amount, description, status
    ) values (
      v_student_id,
      v_session.id,
      'escrow_hold',
      v_total,
      format('Escrow hold for %s session with %s', trim(p_subject), v_tutor.display_name),
      'completed'
    );
  end if;

  return v_session;
end;
$$;

create or replace function public.purchase_shop_item(
  p_user_id uuid,
  p_item_id text,
  p_cost integer,
  p_use_coins boolean default false,
  p_is_cosmetic boolean default false,
  p_item_name text default null
)
returns public.profiles
language plpgsql
security definer
set search_path = public
as $$
declare
  v_profile public.profiles;
  v_cost integer := greatest(coalesce(p_cost, 0), 0);
begin
  if auth.uid() is null or auth.uid() <> p_user_id then
    raise exception 'Unauthorized shop purchase.';
  end if;

  select * into v_profile from public.profiles where id = p_user_id for update;
  if not found then
    raise exception 'Profile not found.';
  end if;

  perform set_config('aqentra.trusted_rpc', 'true', true);

  if coalesce(p_use_coins, false) then
    if coalesce(v_profile.wallet_balance, 0) < v_cost then
      raise exception 'Insufficient Study Coins.';
    end if;

    update public.profiles
      set wallet_balance = round((coalesce(wallet_balance, 0) - v_cost)::numeric, 2),
          inventory = array_append(coalesce(inventory, '{}'), p_item_id),
          equipped_cosmetic = case when coalesce(p_is_cosmetic, false) then p_item_id else equipped_cosmetic end,
          updated_at = now()
      where id = p_user_id
      returning * into v_profile;

    insert into public.wallet_transactions (user_id, type, amount, description, status)
    values (
      p_user_id,
      'shop_purchase',
      v_cost,
      format('Purchased %s in Campus Shop', coalesce(p_item_name, p_item_id)),
      'completed'
    );
  else
    if coalesce(v_profile.campus_points, 0) < v_cost then
      raise exception 'Insufficient Campus Points.';
    end if;

    update public.profiles
      set campus_points = coalesce(campus_points, 0) - v_cost,
          inventory = array_append(coalesce(inventory, '{}'), p_item_id),
          equipped_cosmetic = case when coalesce(p_is_cosmetic, false) then p_item_id else equipped_cosmetic end,
          updated_at = now()
      where id = p_user_id
      returning * into v_profile;
  end if;

  return v_profile;
end;
$$;

create or replace function public.mark_attachment_helpful(
  p_message_id uuid
)
returns public.chat_messages
language plpgsql
security definer
set search_path = public
as $$
declare
  v_msg public.chat_messages;
  v_caller uuid := auth.uid();
begin
  if v_caller is null then
    raise exception 'Authentication required.';
  end if;

  select * into v_msg from public.chat_messages where id = p_message_id for update;
  if not found then
    raise exception 'Message not found.';
  end if;

  if v_msg.sender_id = v_caller then
    raise exception 'You cannot mark your own attachment as helpful.';
  end if;

  if not exists (
    select 1 from public.tutoring_sessions s
    where s.id = v_msg.session_id
      and (s.tutor_id = v_caller or s.student_id = v_caller)
  ) then
    raise exception 'Only session participants can reward attachments.';
  end if;

  if coalesce(v_msg.is_helpful, false) then
    return v_msg;
  end if;

  perform set_config('aqentra.trusted_rpc', 'true', true);

  update public.chat_messages
    set is_helpful = true
    where id = p_message_id
    returning * into v_msg;

  update public.profiles
    set xp = coalesce(xp, 0) + 20,
        campus_points = coalesce(campus_points, 0) + 5,
        updated_at = now()
    where id = v_msg.sender_id;

  return v_msg;
end;
$$;

create or replace function public.complete_tutoring_session(p_session_id uuid)
returns public.tutoring_sessions
language plpgsql
security definer
set search_path = public
as $$
declare
  v_caller uuid := auth.uid();
  v_session public.tutoring_sessions;
  v_subject_name text;
  v_total numeric(12,2);
  v_fee numeric(12,2);
  v_payout numeric(12,2);
begin
  if v_caller is null then
    raise exception 'Authentication required';
  end if;

  select * into v_session from public.tutoring_sessions where id = p_session_id for update;
  if v_session.id is null then
    raise exception 'Session not found';
  end if;
  if v_caller <> v_session.student_id and not public.is_platform_admin(v_caller) then
    raise exception 'Only the student or platform admin can complete the session';
  end if;
  if v_session.status not in ('pending', 'accepted') then
    raise exception 'Session cannot be completed from status %', v_session.status;
  end if;

  select name into v_subject_name from public.subjects where id = v_session.subject_id;
  v_total := round((v_session.hourly_rate * (v_session.duration_minutes::numeric / 60.0))::numeric, 2);
  v_fee := round((v_total * (v_session.fee_percent / 100.0))::numeric, 2);
  v_payout := round((v_total - v_fee)::numeric, 2);

  perform set_config('aqentra.trusted_rpc', 'true', true);

  if v_session.payment_status = 'held_in_escrow' and v_total > 0 then
    update public.profiles
      set pending_escrow = greatest(0.00, round((pending_escrow - v_total)::numeric, 2)),
          updated_at = now()
      where id = v_session.student_id;

    update public.profiles
      set withdrawable_balance = round((coalesce(withdrawable_balance, 0.00) + v_payout)::numeric, 2),
          updated_at = now()
      where id = v_session.tutor_id;

    insert into public.wallet_transactions (user_id, session_id, type, amount, description, status)
    values (
      v_session.tutor_id,
      v_session.id,
      'tutor_payout',
      v_payout,
      format('Session payout for %s', coalesce(v_subject_name, 'Tutoring')),
      'completed'
    );

    if v_fee > 0 then
      insert into public.wallet_transactions (user_id, session_id, type, amount, description, status)
      values (
        null,
        v_session.id,
        'platform_fee',
        v_fee,
        format('Platform commission (%s%%) for %s', v_session.fee_percent, coalesce(v_subject_name, 'Tutoring')),
        'completed'
      );
    end if;

    update public.tutoring_sessions
      set status = 'completed',
          payment_status = 'released'
      where id = p_session_id
      returning * into v_session;
  else
    update public.tutoring_sessions
      set status = 'completed',
          payment_status = 'free'
      where id = p_session_id
      returning * into v_session;
  end if;

  return v_session;
end;
$$;

create or replace function public.purchase_shop_item(
  p_user_id uuid,
  p_item_id text,
  p_cost integer,
  p_use_coins boolean default false,
  p_is_cosmetic boolean default false,
  p_item_name text default null
)
returns public.profiles
language plpgsql
security definer
set search_path = public
as $$
declare
  v_profile public.profiles;
  v_cost integer := greatest(coalesce(p_cost, 0), 0);
begin
  if auth.uid() is null or auth.uid() <> p_user_id then
    raise exception 'Unauthorized shop purchase.';
  end if;

  select * into v_profile from public.profiles where id = p_user_id for update;
  if not found then
    raise exception 'Profile not found.';
  end if;

  perform set_config('aqentra.trusted_rpc', 'true', true);

  if coalesce(p_use_coins, false) then
    if coalesce(v_profile.wallet_balance, 0) < v_cost then
      raise exception 'Insufficient Study Coins.';
    end if;

    update public.profiles
      set wallet_balance = round((coalesce(wallet_balance, 0) - v_cost)::numeric, 2),
          inventory = array_append(coalesce(inventory, '{}'), p_item_id),
          equipped_cosmetic = case when coalesce(p_is_cosmetic, false) then p_item_id else equipped_cosmetic end,
          updated_at = now()
      where id = p_user_id
      returning * into v_profile;

    insert into public.wallet_transactions (user_id, type, amount, description, status)
    values (
      p_user_id,
      'shop_purchase',
      v_cost,
      format('Purchased %s in Campus Shop', coalesce(p_item_name, p_item_id)),
      'completed'
    );
  else
    if coalesce(v_profile.campus_points, 0) < v_cost then
      raise exception 'Insufficient Campus Points.';
    end if;

    update public.profiles
      set campus_points = coalesce(campus_points, 0) - v_cost,
          inventory = array_append(coalesce(inventory, '{}'), p_item_id),
          equipped_cosmetic = case when coalesce(p_is_cosmetic, false) then p_item_id else equipped_cosmetic end,
          updated_at = now()
      where id = p_user_id
      returning * into v_profile;
  end if;

  return v_profile;
end;
$$;

create or replace function public.mark_attachment_helpful(
  p_message_id uuid
)
returns public.chat_messages
language plpgsql
security definer
set search_path = public
as $$
declare
  v_msg public.chat_messages;
  v_caller uuid := auth.uid();
begin
  if v_caller is null then
    raise exception 'Authentication required.';
  end if;

  select * into v_msg from public.chat_messages where id = p_message_id for update;
  if not found then
    raise exception 'Message not found.';
  end if;

  if v_msg.sender_id = v_caller then
    raise exception 'You cannot mark your own attachment as helpful.';
  end if;

  if not exists (
    select 1 from public.tutoring_sessions s
    where s.id = v_msg.session_id
      and (s.tutor_id = v_caller or s.student_id = v_caller)
  ) then
    raise exception 'Only session participants can reward attachments.';
  end if;

  if coalesce(v_msg.is_helpful, false) then
    return v_msg;
  end if;

  perform set_config('aqentra.trusted_rpc', 'true', true);

  update public.chat_messages
    set is_helpful = true
    where id = p_message_id
    returning * into v_msg;

  update public.profiles
    set xp = coalesce(xp, 0) + 20,
        campus_points = coalesce(campus_points, 0) + 5,
        updated_at = now()
    where id = v_msg.sender_id;

  return v_msg;
end;
$$;

create or replace function public.decline_or_cancel_session(
  p_session_id uuid,
  p_declined boolean default false
)
returns public.tutoring_sessions
language plpgsql
security definer
set search_path = public
as $$
declare
  v_caller uuid := auth.uid();
  v_session public.tutoring_sessions;
  v_subject_name text;
  v_total numeric(12,2);
  v_next_status text := case when p_declined then 'declined' else 'cancelled' end;
begin
  if v_caller is null then
    raise exception 'Authentication required';
  end if;

  select * into v_session from public.tutoring_sessions where id = p_session_id for update;
  if v_session.id is null then
    raise exception 'Session not found';
  end if;
  if v_caller <> v_session.tutor_id and v_caller <> v_session.student_id and not public.is_platform_admin(v_caller) then
    raise exception 'Unauthorized';
  end if;
  if v_session.status not in ('pending', 'accepted') then
    raise exception 'Session cannot be cancelled from status %', v_session.status;
  end if;

  select name into v_subject_name from public.subjects where id = v_session.subject_id;
  v_total := round((v_session.hourly_rate * (v_session.duration_minutes::numeric / 60.0))::numeric, 2);

  perform set_config('aqentra.trusted_rpc', 'true', true);

  if v_session.payment_status = 'held_in_escrow' and v_total > 0 then
    update public.profiles
      set wallet_balance = round((wallet_balance + v_total)::numeric, 2),
          pending_escrow = greatest(0.00, round((pending_escrow - v_total)::numeric, 2)),
          updated_at = now()
      where id = v_session.student_id;

    insert into public.wallet_transactions (user_id, session_id, type, amount, description, status)
    values (
      v_session.student_id,
      v_session.id,
      'refund',
      v_total,
      format('Escrow refund for %s %s session', v_next_status, coalesce(v_subject_name, 'Tutoring')),
      'completed'
    );

    update public.tutoring_sessions
      set status = v_next_status,
          payment_status = 'refunded'
      where id = p_session_id
      returning * into v_session;
  else
    update public.tutoring_sessions
      set status = v_next_status,
          payment_status = 'free'
      where id = p_session_id
      returning * into v_session;
  end if;

  return v_session;
end;
$$;

create or replace function public.purchase_shop_item(
  p_user_id uuid,
  p_item_id text,
  p_cost integer,
  p_use_coins boolean default false,
  p_is_cosmetic boolean default false,
  p_item_name text default null
)
returns public.profiles
language plpgsql
security definer
set search_path = public
as $$
declare
  v_profile public.profiles;
  v_cost integer := greatest(coalesce(p_cost, 0), 0);
begin
  if auth.uid() is null or auth.uid() <> p_user_id then
    raise exception 'Unauthorized shop purchase.';
  end if;

  select * into v_profile from public.profiles where id = p_user_id for update;
  if not found then
    raise exception 'Profile not found.';
  end if;

  perform set_config('aqentra.trusted_rpc', 'true', true);

  if coalesce(p_use_coins, false) then
    if coalesce(v_profile.wallet_balance, 0) < v_cost then
      raise exception 'Insufficient Study Coins.';
    end if;

    update public.profiles
      set wallet_balance = round((coalesce(wallet_balance, 0) - v_cost)::numeric, 2),
          inventory = array_append(coalesce(inventory, '{}'), p_item_id),
          equipped_cosmetic = case when coalesce(p_is_cosmetic, false) then p_item_id else equipped_cosmetic end,
          updated_at = now()
      where id = p_user_id
      returning * into v_profile;

    insert into public.wallet_transactions (user_id, type, amount, description, status)
    values (
      p_user_id,
      'shop_purchase',
      v_cost,
      format('Purchased %s in Campus Shop', coalesce(p_item_name, p_item_id)),
      'completed'
    );
  else
    if coalesce(v_profile.campus_points, 0) < v_cost then
      raise exception 'Insufficient Campus Points.';
    end if;

    update public.profiles
      set campus_points = coalesce(campus_points, 0) - v_cost,
          inventory = array_append(coalesce(inventory, '{}'), p_item_id),
          equipped_cosmetic = case when coalesce(p_is_cosmetic, false) then p_item_id else equipped_cosmetic end,
          updated_at = now()
      where id = p_user_id
      returning * into v_profile;
  end if;

  return v_profile;
end;
$$;

create or replace function public.mark_attachment_helpful(
  p_message_id uuid
)
returns public.chat_messages
language plpgsql
security definer
set search_path = public
as $$
declare
  v_msg public.chat_messages;
  v_caller uuid := auth.uid();
begin
  if v_caller is null then
    raise exception 'Authentication required.';
  end if;

  select * into v_msg from public.chat_messages where id = p_message_id for update;
  if not found then
    raise exception 'Message not found.';
  end if;

  if v_msg.sender_id = v_caller then
    raise exception 'You cannot mark your own attachment as helpful.';
  end if;

  if not exists (
    select 1 from public.tutoring_sessions s
    where s.id = v_msg.session_id
      and (s.tutor_id = v_caller or s.student_id = v_caller)
  ) then
    raise exception 'Only session participants can reward attachments.';
  end if;

  if coalesce(v_msg.is_helpful, false) then
    return v_msg;
  end if;

  perform set_config('aqentra.trusted_rpc', 'true', true);

  update public.chat_messages
    set is_helpful = true
    where id = p_message_id
    returning * into v_msg;

  update public.profiles
    set xp = coalesce(xp, 0) + 20,
        campus_points = coalesce(campus_points, 0) + 5,
        updated_at = now()
    where id = v_msg.sender_id;

  return v_msg;
end;
$$;

create or replace function public.get_tutor_busy_slots(
  p_tutor_id uuid,
  p_from timestamptz default now(),
  p_to timestamptz default (now() + interval '30 days')
)
returns table (
  scheduled_at timestamptz,
  duration_minutes integer
)
language sql
security definer
set search_path = public
as $$
  select s.scheduled_at, s.duration_minutes
  from public.tutoring_sessions s
  where s.tutor_id = p_tutor_id
    and s.status = 'accepted'
    and s.scheduled_at >= coalesce(p_from, now() - interval '1 day')
    and s.scheduled_at <= coalesce(p_to, now() + interval '30 days')
  order by s.scheduled_at asc;
$$;

create or replace function public.accept_tutoring_session(p_session_id uuid)
returns public.tutoring_sessions
language plpgsql
security definer
set search_path = public
as $$
declare
  v_caller uuid := auth.uid();
  v_session public.tutoring_sessions;
  v_dur integer;
begin
  if v_caller is null then
    raise exception 'Authentication required';
  end if;

  select * into v_session from public.tutoring_sessions where id = p_session_id for update;
  if v_session.id is null then
    raise exception 'Session not found';
  end if;
  if v_caller <> v_session.tutor_id and not public.is_platform_admin(v_caller) then
    raise exception 'Only the assigned tutor can accept this request';
  end if;
  if v_session.status <> 'pending' then
    raise exception 'Session is no longer pending';
  end if;

  v_dur := greatest(1, coalesce(v_session.duration_minutes, 60));
  if (v_session.scheduled_at + make_interval(mins => v_dur)) < now() then
    raise exception 'This requested slot has already passed';
  end if;

  if exists (
    select 1
    from public.tutoring_sessions s
    where s.tutor_id = v_session.tutor_id
      and s.id <> v_session.id
      and s.status = 'accepted'
      and v_session.scheduled_at < (s.scheduled_at + make_interval(mins => s.duration_minutes))
      and (v_session.scheduled_at + make_interval(mins => v_dur)) > s.scheduled_at
  ) then
    raise exception 'Time conflict with an already accepted session';
  end if;

  update public.tutoring_sessions
    set status = 'accepted'
    where id = p_session_id
    returning * into v_session;

  return v_session;
end;
$$;

create or replace function public.purchase_shop_item(
  p_user_id uuid,
  p_item_id text,
  p_cost integer,
  p_use_coins boolean default false,
  p_is_cosmetic boolean default false,
  p_item_name text default null
)
returns public.profiles
language plpgsql
security definer
set search_path = public
as $$
declare
  v_profile public.profiles;
  v_cost integer := greatest(coalesce(p_cost, 0), 0);
begin
  if auth.uid() is null or auth.uid() <> p_user_id then
    raise exception 'Unauthorized shop purchase.';
  end if;

  select * into v_profile from public.profiles where id = p_user_id for update;
  if not found then
    raise exception 'Profile not found.';
  end if;

  perform set_config('aqentra.trusted_rpc', 'true', true);

  if coalesce(p_use_coins, false) then
    if coalesce(v_profile.wallet_balance, 0) < v_cost then
      raise exception 'Insufficient Study Coins.';
    end if;

    update public.profiles
      set wallet_balance = round((coalesce(wallet_balance, 0) - v_cost)::numeric, 2),
          inventory = array_append(coalesce(inventory, '{}'), p_item_id),
          equipped_cosmetic = case when coalesce(p_is_cosmetic, false) then p_item_id else equipped_cosmetic end,
          updated_at = now()
      where id = p_user_id
      returning * into v_profile;

    insert into public.wallet_transactions (user_id, type, amount, description, status)
    values (
      p_user_id,
      'shop_purchase',
      v_cost,
      format('Purchased %s in Campus Shop', coalesce(p_item_name, p_item_id)),
      'completed'
    );
  else
    if coalesce(v_profile.campus_points, 0) < v_cost then
      raise exception 'Insufficient Campus Points.';
    end if;

    update public.profiles
      set campus_points = coalesce(campus_points, 0) - v_cost,
          inventory = array_append(coalesce(inventory, '{}'), p_item_id),
          equipped_cosmetic = case when coalesce(p_is_cosmetic, false) then p_item_id else equipped_cosmetic end,
          updated_at = now()
      where id = p_user_id
      returning * into v_profile;
  end if;

  return v_profile;
end;
$$;

create or replace function public.mark_attachment_helpful(
  p_message_id uuid
)
returns public.chat_messages
language plpgsql
security definer
set search_path = public
as $$
declare
  v_msg public.chat_messages;
  v_caller uuid := auth.uid();
begin
  if v_caller is null then
    raise exception 'Authentication required.';
  end if;

  select * into v_msg from public.chat_messages where id = p_message_id for update;
  if not found then
    raise exception 'Message not found.';
  end if;

  if v_msg.sender_id = v_caller then
    raise exception 'You cannot mark your own attachment as helpful.';
  end if;

  if not exists (
    select 1 from public.tutoring_sessions s
    where s.id = v_msg.session_id
      and (s.tutor_id = v_caller or s.student_id = v_caller)
  ) then
    raise exception 'Only session participants can reward attachments.';
  end if;

  if coalesce(v_msg.is_helpful, false) then
    return v_msg;
  end if;

  perform set_config('aqentra.trusted_rpc', 'true', true);

  update public.chat_messages
    set is_helpful = true
    where id = p_message_id
    returning * into v_msg;

  update public.profiles
    set xp = coalesce(xp, 0) + 20,
        campus_points = coalesce(campus_points, 0) + 5,
        updated_at = now()
    where id = v_msg.sender_id;

  return v_msg;
end;
$$;

create or replace function public.reschedule_tutoring_session(
  p_session_id uuid,
  p_new_scheduled_at timestamptz
)
returns public.tutoring_sessions
language plpgsql
security definer
set search_path = public
as $$
declare
  v_caller uuid := auth.uid();
  v_session public.tutoring_sessions;
  v_dur integer;
begin
  if v_caller is null then
    raise exception 'Authentication required';
  end if;

  select * into v_session from public.tutoring_sessions where id = p_session_id for update;
  if v_session.id is null then
    raise exception 'Session not found';
  end if;
  if v_caller <> v_session.tutor_id and v_caller <> v_session.student_id and not public.is_platform_admin(v_caller) then
    raise exception 'Unauthorized';
  end if;
  if v_session.status not in ('pending', 'accepted') then
    raise exception 'Only pending or accepted sessions can be rescheduled';
  end if;

  v_dur := greatest(1, coalesce(v_session.duration_minutes, 60));
  if exists (
    select 1
    from public.tutoring_sessions s
    where s.tutor_id = v_session.tutor_id
      and s.id <> v_session.id
      and s.status = 'accepted'
      and p_new_scheduled_at < (s.scheduled_at + make_interval(mins => s.duration_minutes))
      and (p_new_scheduled_at + make_interval(mins => v_dur)) > s.scheduled_at
  ) then
    raise exception 'Time overlaps an already accepted session';
  end if;

  update public.tutoring_sessions
    set scheduled_at = p_new_scheduled_at
    where id = p_session_id
    returning * into v_session;

  insert into public.chat_messages (session_id, sender_id, text)
  values (
    p_session_id,
    v_caller,
    format('Schedule updated to %s', to_char(p_new_scheduled_at at time zone 'UTC', 'Dy, Mon DD · HH12:MI AM'))
  );

  return v_session;
end;
$$;

create or replace function public.purchase_shop_item(
  p_user_id uuid,
  p_item_id text,
  p_cost integer,
  p_use_coins boolean default false,
  p_is_cosmetic boolean default false,
  p_item_name text default null
)
returns public.profiles
language plpgsql
security definer
set search_path = public
as $$
declare
  v_profile public.profiles;
  v_cost integer := greatest(coalesce(p_cost, 0), 0);
begin
  if auth.uid() is null or auth.uid() <> p_user_id then
    raise exception 'Unauthorized shop purchase.';
  end if;

  select * into v_profile from public.profiles where id = p_user_id for update;
  if not found then
    raise exception 'Profile not found.';
  end if;

  perform set_config('aqentra.trusted_rpc', 'true', true);

  if coalesce(p_use_coins, false) then
    if coalesce(v_profile.wallet_balance, 0) < v_cost then
      raise exception 'Insufficient Study Coins.';
    end if;

    update public.profiles
      set wallet_balance = round((coalesce(wallet_balance, 0) - v_cost)::numeric, 2),
          inventory = array_append(coalesce(inventory, '{}'), p_item_id),
          equipped_cosmetic = case when coalesce(p_is_cosmetic, false) then p_item_id else equipped_cosmetic end,
          updated_at = now()
      where id = p_user_id
      returning * into v_profile;

    insert into public.wallet_transactions (user_id, type, amount, description, status)
    values (
      p_user_id,
      'shop_purchase',
      v_cost,
      format('Purchased %s in Campus Shop', coalesce(p_item_name, p_item_id)),
      'completed'
    );
  else
    if coalesce(v_profile.campus_points, 0) < v_cost then
      raise exception 'Insufficient Campus Points.';
    end if;

    update public.profiles
      set campus_points = coalesce(campus_points, 0) - v_cost,
          inventory = array_append(coalesce(inventory, '{}'), p_item_id),
          equipped_cosmetic = case when coalesce(p_is_cosmetic, false) then p_item_id else equipped_cosmetic end,
          updated_at = now()
      where id = p_user_id
      returning * into v_profile;
  end if;

  return v_profile;
end;
$$;

create or replace function public.mark_attachment_helpful(
  p_message_id uuid
)
returns public.chat_messages
language plpgsql
security definer
set search_path = public
as $$
declare
  v_msg public.chat_messages;
  v_caller uuid := auth.uid();
begin
  if v_caller is null then
    raise exception 'Authentication required.';
  end if;

  select * into v_msg from public.chat_messages where id = p_message_id for update;
  if not found then
    raise exception 'Message not found.';
  end if;

  if v_msg.sender_id = v_caller then
    raise exception 'You cannot mark your own attachment as helpful.';
  end if;

  if not exists (
    select 1 from public.tutoring_sessions s
    where s.id = v_msg.session_id
      and (s.tutor_id = v_caller or s.student_id = v_caller)
  ) then
    raise exception 'Only session participants can reward attachments.';
  end if;

  if coalesce(v_msg.is_helpful, false) then
    return v_msg;
  end if;

  perform set_config('aqentra.trusted_rpc', 'true', true);

  update public.chat_messages
    set is_helpful = true
    where id = p_message_id
    returning * into v_msg;

  update public.profiles
    set xp = coalesce(xp, 0) + 20,
        campus_points = coalesce(campus_points, 0) + 5,
        updated_at = now()
    where id = v_msg.sender_id;

  return v_msg;
end;
$$;

create or replace function public.topup_wallet(
  p_amount numeric,
  p_method text default 'GCash'
)
returns public.wallet_transactions
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_amount numeric(12,2) := round(p_amount::numeric, 2);
  v_tx public.wallet_transactions;
begin
  if v_user_id is null then
    raise exception 'Authentication required';
  end if;
  if v_amount <= 0 then
    raise exception 'Top-up amount must be positive';
  end if;

  perform set_config('aqentra.trusted_rpc', 'true', true);

  update public.profiles
    set wallet_balance = round((wallet_balance + v_amount)::numeric, 2),
        updated_at = now()
    where id = v_user_id;

  insert into public.wallet_transactions (user_id, type, amount, description, status)
  values (v_user_id, 'topup', v_amount, format('%s Wallet Top-up', coalesce(p_method, 'GCash')), 'completed')
  returning * into v_tx;

  return v_tx;
end;
$$;

create or replace function public.request_tutor_withdrawal(
  p_amount numeric,
  p_account text default 'GCash',
  p_qr_url text default null
)
returns public.wallet_transactions
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_amount numeric(12,2) := round(p_amount::numeric, 2);
  v_profile public.profiles;
  v_has_pending boolean;
  v_tx public.wallet_transactions;
begin
  if v_user_id is null then
    raise exception 'Authentication required';
  end if;
  if v_amount < 100.00 then
    raise exception 'Minimum withdrawal is ₱100';
  end if;

  perform set_config('aqentra.trusted_rpc', 'true', true);

  select * into v_profile from public.profiles where id = v_user_id for update;
  if not coalesce(v_profile.is_tutor, false) or not coalesce(v_profile.is_verified, false) then
    raise exception 'Only verified tutors can withdraw tutoring earnings';
  end if;

  select exists(
    select 1 from public.wallet_transactions
    where user_id = v_user_id and type = 'withdrawal' and status = 'pending'
  ) into v_has_pending;
  if v_has_pending then
    raise exception 'You already have a pending withdrawal request';
  end if;

  if coalesce(v_profile.withdrawable_balance, 0.00) < v_amount then
    raise exception 'Insufficient withdrawable tutor earnings';
  end if;

  update public.profiles
    set withdrawable_balance = round((coalesce(withdrawable_balance, 0.00) - v_amount)::numeric, 2),
        updated_at = now()
    where id = v_user_id;

  insert into public.wallet_transactions (user_id, type, amount, description, payout_qr_url, status)
  values (v_user_id, 'withdrawal', v_amount, format('Withdrawal request to %s', coalesce(p_account, 'GCash')), p_qr_url, 'pending')
  returning * into v_tx;

  return v_tx;
end;
$$;

create or replace function public.approve_withdrawal(p_tx_id uuid)
returns public.wallet_transactions
language plpgsql
security definer
set search_path = public
as $$
declare
  v_tx public.wallet_transactions;
begin
  if not public.is_platform_admin(auth.uid()) then
    raise exception 'Platform Admin access required';
  end if;

  select * into v_tx from public.wallet_transactions where id = p_tx_id for update;
  if v_tx.id is null or v_tx.type <> 'withdrawal' or v_tx.status <> 'pending' then
    raise exception 'Pending withdrawal transaction not found';
  end if;

  update public.wallet_transactions
    set status = 'completed'
    where id = p_tx_id
    returning * into v_tx;

  return v_tx;
end;
$$;

create or replace function public.reject_withdrawal(p_tx_id uuid)
returns public.wallet_transactions
language plpgsql
security definer
set search_path = public
as $$
declare
  v_tx public.wallet_transactions;
begin
  if not public.is_platform_admin(auth.uid()) then
    raise exception 'Platform Admin access required';
  end if;

  select * into v_tx from public.wallet_transactions where id = p_tx_id for update;
  if v_tx.id is null or v_tx.type <> 'withdrawal' or v_tx.status <> 'pending' then
    raise exception 'Pending withdrawal transaction not found';
  end if;

  perform set_config('aqentra.trusted_rpc', 'true', true);

  update public.wallet_transactions
    set status = 'rejected'
    where id = p_tx_id
    returning * into v_tx;

  if v_tx.user_id is not null then
    update public.profiles
      set withdrawable_balance = round((coalesce(withdrawable_balance, 0.00) + v_tx.amount)::numeric, 2),
          updated_at = now()
      where id = v_tx.user_id;
  end if;

  return v_tx;
end;
$$;

create or replace function public.update_platform_fee_percent(p_new_percent numeric)
returns numeric
language plpgsql
security definer
set search_path = public
as $$
declare
  v_clamped numeric(5,2);
begin
  if not public.is_platform_admin(auth.uid()) then
    raise exception 'Platform Admin access required';
  end if;

  v_clamped := least(50.00, greatest(0.00, round(p_new_percent::numeric, 2)));

  insert into public.platform_settings (id, platform_fee_percent, updated_by, updated_at)
  values ('default', v_clamped, auth.uid(), now())
  on conflict (id) do update set
    platform_fee_percent = excluded.platform_fee_percent,
    updated_by = excluded.updated_by,
    updated_at = excluded.updated_at;

  return v_clamped;
end;
$$;

create or replace function public.award_user_progress(
  p_xp integer default 0,
  p_campus_points integer default 0,
  p_claimed_achievement_id text default null
)
returns public.profiles
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_profile public.profiles;
  v_xp integer := greatest(coalesce(p_xp, 0), 0);
  v_pts integer := greatest(coalesce(p_campus_points, 0), 0);
begin
  if v_user_id is null then
    raise exception 'Authentication required';
  end if;

  perform set_config('aqentra.trusted_rpc', 'true', true);

  update public.profiles
    set xp = coalesce(xp, 0) + v_xp,
        campus_points = coalesce(campus_points, 0) + v_pts,
        claimed_achievements = case
          when p_claimed_achievement_id is not null
               and not (coalesce(claimed_achievements, '{}') @> array[p_claimed_achievement_id])
          then array_append(coalesce(claimed_achievements, '{}'), p_claimed_achievement_id)
          else claimed_achievements
        end,
        updated_at = now()
    where id = v_user_id
    returning * into v_profile;

  return v_profile;
end;
$$;

create or replace function public.consume_inventory_item(
  p_item_id text
)
returns public.profiles
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_profile public.profiles;
  v_inv text[];
  v_idx integer;
begin
  if v_user_id is null then
    raise exception 'Authentication required';
  end if;

  select * into v_profile from public.profiles where id = v_user_id for update;
  v_inv := coalesce(v_profile.inventory, '{}');
  v_idx := array_position(v_inv, p_item_id);
  if v_idx is null then
    return v_profile;
  end if;

  perform set_config('aqentra.trusted_rpc', 'true', true);

  v_inv := v_inv[1:v_idx-1] || v_inv[v_idx+1:coalesce(array_length(v_inv, 1), 0)];
  update public.profiles
    set inventory = v_inv,
        updated_at = now()
    where id = v_user_id
    returning * into v_profile;

  return v_profile;
end;
$$;

create or replace function public.submit_session_rating(
  p_session_id uuid,
  p_rating numeric,
  p_comment text default null
)
returns public.session_reviews
language plpgsql
security definer
set search_path = public
as $$
declare
  v_session public.tutoring_sessions;
  v_review public.session_reviews;
  v_avg numeric(3,2);
  v_snapped numeric(2,1);
begin
  v_snapped := round((p_rating * 2)::numeric) / 2.0;
  if p_rating < 1.0 or p_rating > 5.0 or abs(v_snapped - p_rating) > 0.01 then
    raise exception 'Rating must be between 1.0 and 5.0 in 0.5-star increments';
  end if;

  if v_snapped <= 2.5 and length(trim(coalesce(p_comment, ''))) < 8 then
    raise exception 'Please explain why this rating is low (minimum 8 characters)';
  end if;

  select * into v_session
  from public.tutoring_sessions
  where id = p_session_id
  for update;

  if not found then
    raise exception 'Session not found';
  end if;
  if v_session.student_id <> auth.uid() then
    raise exception 'Only the student who attended can submit a rating';
  end if;
  if v_session.status <> 'completed' then
    raise exception 'Only completed sessions can be rated';
  end if;
  if exists (select 1 from public.session_reviews where session_id = p_session_id) then
    raise exception 'Session has already been rated';
  end if;

  insert into public.session_reviews (session_id, reviewer_id, rating, comment)
  values (
    p_session_id,
    auth.uid(),
    v_snapped,
    nullif(left(trim(coalesce(p_comment, '')), 240), '')
  )
  returning * into v_review;

  perform set_config('aqentra.trusted_rpc', 'true', true);

  select round(avg(r.rating)::numeric, 2)
    into v_avg
    from public.session_reviews r
    join public.tutoring_sessions s on s.id = r.session_id
    where s.tutor_id = v_session.tutor_id
      and s.status = 'completed';

  if v_avg is not null then
    update public.profiles
      set rating = v_avg,
          updated_at = now()
      where id = v_session.tutor_id;
  end if;

  return v_review;
end;
$$;

-- ==============================================================================
-- 10. ROW LEVEL SECURITY (RLS) POLICIES
-- ==============================================================================
alter table public.colleges enable row level security;
alter table public.academic_levels enable row level security;
alter table public.subjects enable row level security;
alter table public.profiles enable row level security;
alter table public.profile_subjects enable row level security;
alter table public.tutor_availability_days enable row level security;
alter table public.tutor_supported_durations enable row level security;
alter table public.questions enable row level security;
alter table public.question_attachments enable row level security;
alter table public.answers enable row level security;
alter table public.question_likes enable row level security;
alter table public.answer_likes enable row level security;
alter table public.tutoring_sessions enable row level security;
alter table public.session_reviews enable row level security;
alter table public.chat_messages enable row level security;
alter table public.study_resources enable row level security;
alter table public.notifications enable row level security;
alter table public.tutor_applications enable row level security;
alter table public.tutor_application_subjects enable row level security;
alter table public.reports enable row level security;
alter table public.platform_settings enable row level security;
alter table public.wallet_transactions enable row level security;

-- 10.0 Lookup tables policies
drop policy if exists "Colleges viewable by everyone" on public.colleges;
create policy "Colleges viewable by everyone" on public.colleges for select using (true);

drop policy if exists "Academic levels viewable by everyone" on public.academic_levels;
create policy "Academic levels viewable by everyone" on public.academic_levels for select using (true);

drop policy if exists "Subjects viewable by everyone" on public.subjects;
create policy "Subjects viewable by everyone" on public.subjects for select using (true);

drop policy if exists "Authenticated users can add custom subjects" on public.subjects;
create policy "Authenticated users can add custom subjects" on public.subjects
  for insert with check (auth.role() = 'authenticated' and is_custom = true);

-- 10.1 Profiles & profile normalization policies
drop policy if exists "Profiles are viewable by everyone" on public.profiles;
create policy "Profiles are viewable by everyone" on public.profiles for select using (true);

drop policy if exists "Users can update own profile" on public.profiles;
create policy "Users can update own profile" on public.profiles for update using (auth.uid() = id);

drop policy if exists "Profile subjects viewable by everyone" on public.profile_subjects;
create policy "Profile subjects viewable by everyone" on public.profile_subjects for select using (true);

drop policy if exists "Users manage own profile subjects" on public.profile_subjects;
create policy "Users manage own profile subjects" on public.profile_subjects
  for all using (auth.uid() = profile_id or public.is_platform_admin(auth.uid()))
  with check (auth.uid() = profile_id or public.is_platform_admin(auth.uid()));

drop policy if exists "Tutor availability viewable by everyone" on public.tutor_availability_days;
create policy "Tutor availability viewable by everyone" on public.tutor_availability_days for select using (true);

drop policy if exists "Tutors manage own availability days" on public.tutor_availability_days;
create policy "Tutors manage own availability days" on public.tutor_availability_days
  for all using (auth.uid() = profile_id or public.is_platform_admin(auth.uid()))
  with check (auth.uid() = profile_id or public.is_platform_admin(auth.uid()));

drop policy if exists "Tutor durations viewable by everyone" on public.tutor_supported_durations;
create policy "Tutor durations viewable by everyone" on public.tutor_supported_durations for select using (true);

drop policy if exists "Tutors manage own supported durations" on public.tutor_supported_durations;
create policy "Tutors manage own supported durations" on public.tutor_supported_durations
  for all using (auth.uid() = profile_id or public.is_platform_admin(auth.uid()))
  with check (auth.uid() = profile_id or public.is_platform_admin(auth.uid()));

-- 10.2 Questions & attachments policies
drop policy if exists "Questions are viewable by everyone" on public.questions;
create policy "Questions are viewable by everyone" on public.questions for select using (true);

drop policy if exists "Authenticated users can create questions" on public.questions;
create policy "Authenticated users can create questions" on public.questions
  for insert with check (auth.role() = 'authenticated');

drop policy if exists "Authors can update own questions" on public.questions;
create policy "Authors can update own questions" on public.questions
  for update using (auth.uid() = author_id);

drop policy if exists "Authors can delete own questions" on public.questions;
create policy "Authors can delete own questions" on public.questions
  for delete using (auth.uid() = author_id);

drop policy if exists "Question attachments viewable by everyone" on public.question_attachments;
create policy "Question attachments viewable by everyone" on public.question_attachments for select using (true);

drop policy if exists "Question authors manage attachments" on public.question_attachments;
create policy "Question authors manage attachments" on public.question_attachments
  for all using (
    exists (select 1 from public.questions q where q.id = question_id and q.author_id = auth.uid())
  )
  with check (
    exists (select 1 from public.questions q where q.id = question_id and q.author_id = auth.uid())
  );

-- 10.3 Answers policies
drop policy if exists "Answers are viewable by everyone" on public.answers;
create policy "Answers are viewable by everyone" on public.answers for select using (true);

drop policy if exists "Authenticated users can post answers" on public.answers;
create policy "Authenticated users can post answers" on public.answers
  for insert with check (auth.role() = 'authenticated');

drop policy if exists "Authors can update own answers" on public.answers;
create policy "Authors can update own answers" on public.answers
  for update using (auth.uid() = author_id);

drop policy if exists "Authors or moderators can delete answers" on public.answers;
create policy "Authors or moderators can delete answers" on public.answers
  for delete using (auth.uid() = author_id or public.is_moderator_or_admin(auth.uid()));

-- 10.4 Likes policies
drop policy if exists "Likes viewable by everyone" on public.question_likes;
create policy "Likes viewable by everyone" on public.question_likes for select using (true);

drop policy if exists "Authenticated can toggle question like" on public.question_likes;
create policy "Authenticated can toggle question like" on public.question_likes for all using (auth.uid() = user_id);

drop policy if exists "Answer likes viewable by everyone" on public.answer_likes;
create policy "Answer likes viewable by everyone" on public.answer_likes for select using (true);

drop policy if exists "Authenticated can toggle answer like" on public.answer_likes;
create policy "Authenticated can toggle answer like" on public.answer_likes for all using (auth.uid() = user_id);

-- 10.5 Tutoring, Session Reviews & Chat policies
drop policy if exists "Session participants can view sessions" on public.tutoring_sessions;
create policy "Session participants can view sessions" on public.tutoring_sessions
  for select using (
    auth.uid() = tutor_id
    or auth.uid() = student_id
    or public.is_platform_admin(auth.uid())
  );

drop policy if exists "Students can book sessions" on public.tutoring_sessions;
create policy "Students can book sessions" on public.tutoring_sessions
  for insert with check (auth.uid() = student_id);

drop policy if exists "Participants can update sessions" on public.tutoring_sessions;
create policy "Participants can update sessions" on public.tutoring_sessions
  for update using (
    auth.uid() = tutor_id
    or auth.uid() = student_id
    or public.is_platform_admin(auth.uid())
  );

drop policy if exists "Session reviews viewable by everyone" on public.session_reviews;
create policy "Session reviews viewable by everyone" on public.session_reviews
  for select using (true);

drop policy if exists "Students can create session review" on public.session_reviews;
create policy "Students can create session review" on public.session_reviews
  for insert with check (
    auth.uid() = reviewer_id
    and exists (
      select 1 from public.tutoring_sessions s
      where s.id = session_id and s.student_id = auth.uid() and s.status = 'completed'
    )
  );

drop policy if exists "Participants can view messages" on public.chat_messages;
create policy "Participants can view messages" on public.chat_messages
  for select using (
    exists (
      select 1 from public.tutoring_sessions s
      where s.id = chat_messages.session_id
        and (s.tutor_id = auth.uid() or s.student_id = auth.uid())
    )
  );

drop policy if exists "Participants can send messages" on public.chat_messages;
create policy "Participants can send messages" on public.chat_messages
  for insert with check (
    exists (
      select 1 from public.tutoring_sessions s
      where s.id = chat_messages.session_id
        and (s.tutor_id = auth.uid() or s.student_id = auth.uid())
    )
  );

drop policy if exists "Participants can mark messages seen" on public.chat_messages;
create policy "Participants can mark messages seen" on public.chat_messages
  for update using (
    exists (
      select 1 from public.tutoring_sessions s
      where s.id = chat_messages.session_id
        and (s.tutor_id = auth.uid() or s.student_id = auth.uid())
    )
  );

-- 10.6 Study Resources policies
drop policy if exists "Resources viewable by everyone" on public.study_resources;
create policy "Resources viewable by everyone" on public.study_resources for select using (true);

drop policy if exists "Authenticated users can upload resources" on public.study_resources;
create policy "Authenticated users can upload resources" on public.study_resources
  for insert with check (auth.role() = 'authenticated');

-- 10.7 Notifications policies
drop policy if exists "Users can view and update own notifications" on public.notifications;
create policy "Users can view and update own notifications" on public.notifications
  for all using (auth.uid() = recipient_id);

-- 10.8 Tutor Applications, Application Subjects & Reports
drop policy if exists "Applicants view own applications" on public.tutor_applications;
create policy "Applicants view own applications" on public.tutor_applications
  for select using (auth.uid() = applicant_id or public.is_platform_admin(auth.uid()));

drop policy if exists "Applicants insert own applications" on public.tutor_applications;
create policy "Applicants insert own applications" on public.tutor_applications
  for insert with check (auth.uid() = applicant_id);

drop policy if exists "Admins update tutor applications" on public.tutor_applications;
create policy "Admins update tutor applications" on public.tutor_applications
  for update using (public.is_platform_admin(auth.uid()));

drop policy if exists "Application subjects viewable by owner or admin" on public.tutor_application_subjects;
create policy "Application subjects viewable by owner or admin" on public.tutor_application_subjects
  for select using (
    exists (
      select 1 from public.tutor_applications a
      where a.id = application_id and (a.applicant_id = auth.uid() or public.is_platform_admin(auth.uid()))
    )
  );

drop policy if exists "Applicants insert application subjects" on public.tutor_application_subjects;
create policy "Applicants insert application subjects" on public.tutor_application_subjects
  for insert with check (
    exists (
      select 1 from public.tutor_applications a
      where a.id = application_id and a.applicant_id = auth.uid()
    )
  );

drop policy if exists "Reporters insert reports" on public.reports;
create policy "Reporters insert reports" on public.reports
  for insert with check (auth.role() = 'authenticated');

drop policy if exists "Admins view and manage reports" on public.reports;
create policy "Admins view and manage reports" on public.reports
  for select using (auth.uid() = reporter_id or public.is_platform_admin(auth.uid()));

drop policy if exists "Admins update reports" on public.reports;
create policy "Admins update reports" on public.reports
  for update using (public.is_platform_admin(auth.uid()));

-- 10.9 Platform Settings policies
drop policy if exists "Platform settings are viewable by everyone" on public.platform_settings;
create policy "Platform settings are viewable by everyone" on public.platform_settings for select using (true);

drop policy if exists "Only admins can insert platform settings" on public.platform_settings;
create policy "Only admins can insert platform settings" on public.platform_settings
  for insert with check (public.is_platform_admin(auth.uid()));

drop policy if exists "Only admins can update platform settings" on public.platform_settings;
create policy "Only admins can update platform settings" on public.platform_settings
  for update using (public.is_platform_admin(auth.uid()))
  with check (public.is_platform_admin(auth.uid()));

-- 10.10 Wallet Transactions policies
drop policy if exists "Users view own wallet transactions or admins view all" on public.wallet_transactions;
create policy "Users view own wallet transactions or admins view all" on public.wallet_transactions
  for select using (auth.uid() = user_id or public.is_platform_admin(auth.uid()));

drop policy if exists "Only admins can insert wallet transactions directly" on public.wallet_transactions;
create policy "Only admins can insert wallet transactions directly" on public.wallet_transactions
  for insert with check (public.is_platform_admin(auth.uid()));

drop policy if exists "Only admins can update wallet transactions" on public.wallet_transactions;
create policy "Only admins can update wallet transactions" on public.wallet_transactions
  for update using (public.is_platform_admin(auth.uid()))
  with check (public.is_platform_admin(auth.uid()));

-- ==============================================================================
-- 11. ENABLE SUPABASE REALTIME
-- ==============================================================================
do $$ begin alter publication supabase_realtime add table public.profiles; exception when others then null; end $$;
do $$ begin alter publication supabase_realtime add table public.questions; exception when others then null; end $$;
do $$ begin alter publication supabase_realtime add table public.answers; exception when others then null; end $$;
do $$ begin alter publication supabase_realtime add table public.chat_messages; exception when others then null; end $$;
do $$ begin alter publication supabase_realtime add table public.notifications; exception when others then null; end $$;
do $$ begin alter publication supabase_realtime add table public.tutoring_sessions; exception when others then null; end $$;
do $$ begin alter publication supabase_realtime add table public.wallet_transactions; exception when others then null; end $$;
do $$ begin alter publication supabase_realtime add table public.platform_settings; exception when others then null; end $$;

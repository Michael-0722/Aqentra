-- ==============================================================================
-- AQENTRA: 3NF Sample University of Mindanao Campus Seed Data & Test Auth Users
-- Run this in Supabase SQL Editor after running schema.sql
-- ==============================================================================

create extension if not exists "pgcrypto";

-- 1. CREATE AUTH USERS IN auth.users (Default Password: CampusPass123!)
insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, recovery_token, email_change_token_new, email_change,
  email_change_token_current, reauthentication_token, phone_change, phone_change_token,
  is_sso_user, is_anonymous
)
select
  v.id,
  '00000000-0000-0000-0000-000000000000'::uuid,
  'authenticated',
  'authenticated',
  v.email,
  crypt('CampusPass123!', gen_salt('bf')),
  now(),
  '{"provider":"email","providers":["email"]}'::jsonb,
  v.meta,
  now(),
  now(),
  '', '', '', '', '', '', '', '',
  false,
  false
from (values
  ('00000000-0000-0000-0000-000000000000'::uuid, 'a.rivera.551204@umindanao.edu.ph', '{"first_name":"Alex","last_name":"Rivera","display_name":"Alex Rivera","school_name":"UM • College of Computing Education","academic_level":"2nd Year"}'::jsonb),
  ('00000000-0000-0000-0000-000000000001'::uuid, 's.chen.548912@umindanao.edu.ph', '{"first_name":"Sarah","last_name":"Chen","display_name":"Sarah Chen","school_name":"UM • College of Computing Education","academic_level":"4th Year"}'::jsonb),
  ('00000000-0000-0000-0000-000000000002'::uuid, 'm.brody.542108@umindanao.edu.ph', '{"first_name":"Marcus","last_name":"Brody","display_name":"Marcus Brody","school_name":"UM • College of Engineering Education","academic_level":"4th Year"}'::jsonb),
  ('00000000-0000-0000-0000-000000000003'::uuid, 'm.patel.553019@umindanao.edu.ph', '{"first_name":"Maya","last_name":"Patel","display_name":"Maya Patel","school_name":"UM • College of Arts and Sciences Education","academic_level":"3rd Year"}'::jsonb),
  ('00000000-0000-0000-0000-000000000004'::uuid, 'l.davies.546721@umindanao.edu.ph', '{"first_name":"Liam","last_name":"Davies","display_name":"Liam Davies","school_name":"UM • College of Arts and Sciences Education","academic_level":"4th Year"}'::jsonb),
  ('00000000-0000-0000-0000-000000000005'::uuid, 'mj.chan@umindanao.edu.ph', '{"first_name":"MJ","last_name":"Chan","display_name":"MJ Chan","school_name":"UM • Platform Administration","academic_level":"Graduate / Law"}'::jsonb),
  ('00000000-0000-0000-0000-000000000006'::uuid, 'c.mendoza.554102@umindanao.edu.ph', '{"first_name":"Camille","last_name":"Mendoza","display_name":"Camille Mendoza","school_name":"UM • College of Accounting Education","academic_level":"4th Year"}'::jsonb),
  ('00000000-0000-0000-0000-000000000007'::uuid, 'r.villanueva.551890@umindanao.edu.ph', '{"first_name":"Rafael","last_name":"Villanueva","display_name":"Rafael Villanueva","school_name":"UM • College of Engineering Education","academic_level":"3rd Year"}'::jsonb),
  ('00000000-0000-0000-0000-000000000008'::uuid, 'j.santos.556214@umindanao.edu.ph', '{"first_name":"Jasmine","last_name":"Santos","display_name":"Jasmine Santos","school_name":"UM • College of Health Sciences Education","academic_level":"4th Year"}'::jsonb),
  ('00000000-0000-0000-0000-000000000009'::uuid, 'k.reyes.558301@umindanao.edu.ph', '{"first_name":"Kevin","last_name":"Reyes","display_name":"Kevin Reyes","school_name":"UM • College of Computing Education","academic_level":"3rd Year"}'::jsonb),
  ('00000000-0000-0000-0000-000000000010'::uuid, 'n.bautista.559412@umindanao.edu.ph', '{"first_name":"Nicole","last_name":"Bautista","display_name":"Nicole Bautista","school_name":"UM • College of Business Administration Education","academic_level":"2nd Year"}'::jsonb),
  ('00000000-0000-0000-0000-000000000011'::uuid, 'd.aquino.560118@umindanao.edu.ph', '{"first_name":"Daniel","last_name":"Aquino","display_name":"Daniel Aquino","school_name":"UM • College of Criminal Justice Education","academic_level":"4th Year"}'::jsonb),
  ('00000000-0000-0000-0000-000000000012'::uuid, 'p.cruz.561240@umindanao.edu.ph', '{"first_name":"Patricia","last_name":"Cruz","display_name":"Patricia Cruz","school_name":"UM • College of Teacher Education","academic_level":"3rd Year"}'::jsonb),
  ('00000000-0000-0000-0000-000000000013'::uuid, 'g.delossantos.562005@umindanao.edu.ph', '{"first_name":"Gabriel","last_name":"Delos Santos","display_name":"Gabriel Delos Santos","school_name":"UM • College of Architecture & Fine Arts","academic_level":"4th Year"}'::jsonb),
  ('00000000-0000-0000-0000-000000000014'::uuid, 's.tan.563319@umindanao.edu.ph', '{"first_name":"Sophia","last_name":"Tan","display_name":"Sophia Tan","school_name":"UM • College of Legal Education","academic_level":"Graduate / Law"}'::jsonb),
  ('00000000-0000-0000-0000-000000000015'::uuid, 'm.lim.564882@umindanao.edu.ph', '{"first_name":"Miguel","last_name":"Lim","display_name":"Miguel Lim","school_name":"UM • College of Computing Education","academic_level":"1st Year"}'::jsonb)
) as v(id, email, meta)
on conflict (id) do update set
  email = excluded.email,
  raw_app_meta_data = excluded.raw_app_meta_data,
  raw_user_meta_data = excluded.raw_user_meta_data,
  encrypted_password = excluded.encrypted_password,
  email_confirmed_at = coalesce(auth.users.email_confirmed_at, now()),
  confirmation_token = '',
  recovery_token = '',
  email_change_token_new = '',
  email_change = '',
  email_change_token_current = '',
  reauthentication_token = '',
  phone_change = '',
  phone_change_token = '',
  is_sso_user = false,
  is_anonymous = false;

-- 2. CREATE IDENTITIES IN auth.identities
insert into auth.identities (
  id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at
)
select
  u.id,
  u.id,
  u.id::text,
  jsonb_build_object(
    'sub', u.id::text,
    'email', u.email,
    'email_verified', true,
    'phone_verified', false
  ),
  'email',
  now(),
  now(),
  now()
from auth.users u
where u.id between '00000000-0000-0000-0000-000000000000'::uuid
               and '00000000-0000-0000-0000-000000000015'::uuid
on conflict do nothing;

-- 3. INSERT / UPDATE CAMPUS PROFILES (Normalized first_name, last_name, college_id, zero arrays)
insert into public.profiles (
  id, first_name, last_name, email, academic_level, college_id, school_name, bio,
  is_tutor, is_verified, is_admin, is_online, xp, streak, rating, session_count, setup_complete,
  hourly_rate, wallet_balance, pending_escrow, campus_points, available_window
)
select
  v.id, v.first_name, v.last_name, v.email, v.academic_level, c.id, v.school_name, v.bio,
  v.is_tutor, v.is_verified, v.is_admin, v.is_online, v.xp, v.streak, v.rating, v.session_count, v.setup_complete,
  v.hourly_rate, v.wallet_balance, v.pending_escrow, v.campus_points, v.available_window
from (values
  ('00000000-0000-0000-0000-000000000000'::uuid, 'Alex', 'Rivera', 'a.rivera.551204@umindanao.edu.ph', '2nd Year', 'CCE', 'UM • College of Computing Education', 'CS sophomore passionate about algorithms, mobile apps, and math puzzles.', false, false, false, true, 420, 5, 5.00, 2, true, 0.00, 500.00, 150.00, 150, '2:00 PM - 6:00 PM'),
  ('00000000-0000-0000-0000-000000000001'::uuid, 'Sarah', 'Chen', 's.chen.548912@umindanao.edu.ph', '4th Year', 'CCE', 'UM • College of Computing Education', 'Graduating senior specializing in Distributed Systems and Discrete Math. 200+ hours peer tutoring.', true, true, false, true, 1840, 21, 4.95, 68, true, 200.00, 400.00, 0.00, 320, '2:00 PM - 6:00 PM'),
  ('00000000-0000-0000-0000-000000000002'::uuid, 'Marcus', 'Brody', 'm.brody.542108@umindanao.edu.ph', '4th Year', 'CEE', 'UM • College of Engineering Education', 'Aerospace Engineering senior. Let''s conquer thermodynamics and multivariable calculus together!', true, true, false, false, 1250, 14, 4.88, 42, true, 180.00, 153.00, 0.00, 240, '10:00 AM - 4:00 PM'),
  ('00000000-0000-0000-0000-000000000003'::uuid, 'Maya', 'Patel', 'm.patel.553019@umindanao.edu.ph', '3rd Year', 'CASE', 'UM • College of Arts and Sciences Education', 'Biochemistry junior. Passionate about cellular respiration, organic synthesis, and cognitive neuroscience.', true, true, false, true, 1530, 9, 4.98, 53, true, 0.00, 0.00, 0.00, 190, '1:00 PM - 5:00 PM'),
  ('00000000-0000-0000-0000-000000000004'::uuid, 'Liam', 'Davies', 'l.davies.546721@umindanao.edu.ph', '4th Year', 'CASE', 'UM • College of Arts and Sciences Education', 'Published essayist and senior fellow. I help with essay structuring, rhetoric analysis, and European history thesis prep.', true, true, false, true, 980, 6, 4.82, 29, true, 150.00, 255.00, 0.00, 110, '3:00 PM - 7:00 PM'),
  ('00000000-0000-0000-0000-000000000005'::uuid, 'MJ', 'Chan', 'mj.chan@umindanao.edu.ph', 'Graduate / Law', 'CCE', 'UM • Platform Administration', 'Official Aqentra platform administrator and academic moderator.', false, true, true, true, 0, 0, 5.00, 0, true, 0.00, 0.00, 0.00, 0, '8:00 AM - 5:00 PM'),
  ('00000000-0000-0000-0000-000000000006'::uuid, 'Camille', 'Mendoza', 'c.mendoza.554102@umindanao.edu.ph', '4th Year', 'CAE', 'UM • College of Accounting Education', 'BSA senior specializing in Financial Accounting, Taxation, and Auditing.', true, true, false, true, 1620, 12, 4.92, 47, true, 160.00, 320.00, 0.00, 210, '1:00 PM - 5:00 PM'),
  ('00000000-0000-0000-0000-000000000007'::uuid, 'Rafael', 'Villanueva', 'r.villanueva.551890@umindanao.edu.ph', '3rd Year', 'CEE', 'UM • College of Engineering Education', 'Civil Engineering junior helping peers with Engineering Calculus and Statics & Dynamics.', true, true, false, false, 890, 7, 4.79, 22, true, 140.00, 140.00, 0.00, 95, '4:00 PM - 8:00 PM'),
  ('00000000-0000-0000-0000-000000000008'::uuid, 'Jasmine', 'Santos', 'j.santos.556214@umindanao.edu.ph', '4th Year', 'CHSE', 'UM • College of Health Sciences Education', 'Nursing senior offering free peer review for Anatomy & Physiology and Pharmacology.', true, true, false, true, 1410, 15, 4.96, 39, true, 0.00, 0.00, 0.00, 280, '9:00 AM - 1:00 PM'),
  ('00000000-0000-0000-0000-000000000009'::uuid, 'Kevin', 'Reyes', 'k.reyes.558301@umindanao.edu.ph', '3rd Year', 'CCE', 'UM • College of Computing Education', 'Full-stack & mobile developer tutoring Object-Oriented Programming and Database Management.', true, true, false, true, 1120, 10, 4.85, 31, true, 150.00, 225.00, 0.00, 160, '6:00 PM - 9:00 PM'),
  ('00000000-0000-0000-0000-000000000010'::uuid, 'Nicole', 'Bautista', 'n.bautista.559412@umindanao.edu.ph', '2nd Year', 'CBAE', 'UM • College of Business Administration Education', 'Business Administration sophomore studying Microeconomics and Business Statistics.', false, false, false, true, 310, 4, 5.00, 1, true, 0.00, 250.00, 0.00, 80, '2:00 PM - 6:00 PM'),
  ('00000000-0000-0000-0000-000000000011'::uuid, 'Daniel', 'Aquino', 'd.aquino.560118@umindanao.edu.ph', '4th Year', 'CCJE', 'UM • College of Criminal Justice Education', 'Criminology senior mentoring peers in Criminal Law and Forensic Science.', true, true, false, false, 760, 8, 4.80, 19, true, 0.00, 0.00, 0.00, 120, '1:00 PM - 4:00 PM'),
  ('00000000-0000-0000-0000-000000000012'::uuid, 'Patricia', 'Cruz', 'p.cruz.561240@umindanao.edu.ph', '3rd Year', 'CTE', 'UM • College of Teacher Education', 'Education major sharing study guides for Assessment of Learning and Curriculum Development.', true, true, false, true, 940, 11, 4.91, 26, true, 120.00, 180.00, 0.00, 145, '3:00 PM - 6:00 PM'),
  ('00000000-0000-0000-0000-000000000013'::uuid, 'Gabriel', 'Delos Santos', 'g.delossantos.562005@umindanao.edu.ph', '4th Year', 'CAFAE', 'UM • College of Architecture & Fine Arts', 'Architecture senior focused on Architectural Design and Visual Graphics.', false, false, false, false, 275, 3, 5.00, 0, true, 0.00, 100.00, 0.00, 60, '2:00 PM - 6:00 PM'),
  ('00000000-0000-0000-0000-000000000014'::uuid, 'Sophia', 'Tan', 's.tan.563319@umindanao.edu.ph', 'Graduate / Law', 'CLE', 'UM • College of Legal Education', 'Juris Doctor student tutoring Constitutional Law and Obligations & Contracts.', true, true, false, true, 1750, 18, 4.94, 44, true, 220.00, 440.00, 0.00, 260, '5:00 PM - 9:00 PM'),
  ('00000000-0000-0000-0000-000000000015'::uuid, 'Miguel', 'Lim', 'm.lim.564882@umindanao.edu.ph', '1st Year', 'CCE', 'UM • College of Computing Education', 'Freshman CS student learning Discrete Mathematics and Programming fundamentals.', false, false, false, true, 140, 2, 5.00, 0, true, 0.00, 150.00, 0.00, 40, '2:00 PM - 6:00 PM')
) as v(id, first_name, last_name, email, academic_level, college_code, school_name, bio, is_tutor, is_verified, is_admin, is_online, xp, streak, rating, session_count, setup_complete, hourly_rate, wallet_balance, pending_escrow, campus_points, available_window)
join public.colleges c on c.code = v.college_code
on conflict (id) do update set
  first_name = excluded.first_name,
  last_name = excluded.last_name,
  email = excluded.email,
  college_id = excluded.college_id,
  academic_level = excluded.academic_level,
  is_tutor = excluded.is_tutor,
  is_verified = excluded.is_verified,
  is_admin = excluded.is_admin,
  xp = excluded.xp,
  streak = excluded.streak,
  rating = excluded.rating,
  hourly_rate = excluded.hourly_rate,
  wallet_balance = excluded.wallet_balance,
  pending_escrow = excluded.pending_escrow,
  campus_points = excluded.campus_points,
  available_window = excluded.available_window;

-- 3B. ENSURE REAL SUBJECTS EXIST & POPULATE NORMALIZED PROFILE SUBJECTS, DAYS & DURATIONS
insert into public.subjects (name, college_id, is_custom)
select v.name, c.id, false
from (values
  ('Object-Oriented Programming', 'CCE'),
  ('Database Management', 'CCE'),
  ('Discrete Mathematics', 'CCE'),
  ('Engineering Calculus', 'CEE'),
  ('Statics & Dynamics', 'CEE'),
  ('Financial Accounting', 'CAE'),
  ('Taxation', 'CAE'),
  ('Microeconomics', 'CBAE'),
  ('Business Statistics', 'CBAE'),
  ('Anatomy & Physiology', 'CHSE'),
  ('Pharmacology', 'CHSE'),
  ('Architectural Design', 'CAFAE'),
  ('Visual Graphics', 'CAFAE'),
  ('Criminal Law', 'CCJE'),
  ('Forensic Science', 'CCJE'),
  ('Assessment of Learning', 'CTE'),
  ('Curriculum Development', 'CTE'),
  ('Constitutional Law', 'CLE'),
  ('Obligations & Contracts', 'CLE')
) as v(name, college_code)
join public.colleges c on c.code = v.college_code
on conflict do nothing;

insert into public.profile_subjects (profile_id, subject_id)
select v.profile_id, s.id
from (values
  ('00000000-0000-0000-0000-000000000000'::uuid, 'Computer Science'),
  ('00000000-0000-0000-0000-000000000000'::uuid, 'Mathematics'),
  ('00000000-0000-0000-0000-000000000001'::uuid, 'Computer Science'),
  ('00000000-0000-0000-0000-000000000001'::uuid, 'Mathematics'),
  ('00000000-0000-0000-0000-000000000002'::uuid, 'Physics'),
  ('00000000-0000-0000-0000-000000000002'::uuid, 'Mathematics'),
  ('00000000-0000-0000-0000-000000000002'::uuid, 'Engineering'),
  ('00000000-0000-0000-0000-000000000003'::uuid, 'Biology'),
  ('00000000-0000-0000-0000-000000000003'::uuid, 'Chemistry'),
  ('00000000-0000-0000-0000-000000000003'::uuid, 'Psychology'),
  ('00000000-0000-0000-0000-000000000004'::uuid, 'Literature & Writing'),
  ('00000000-0000-0000-0000-000000000004'::uuid, 'History'),
  ('00000000-0000-0000-0000-000000000006'::uuid, 'Financial Accounting'),
  ('00000000-0000-0000-0000-000000000006'::uuid, 'Taxation'),
  ('00000000-0000-0000-0000-000000000007'::uuid, 'Engineering Calculus'),
  ('00000000-0000-0000-0000-000000000007'::uuid, 'Statics & Dynamics'),
  ('00000000-0000-0000-0000-000000000008'::uuid, 'Anatomy & Physiology'),
  ('00000000-0000-0000-0000-000000000008'::uuid, 'Pharmacology'),
  ('00000000-0000-0000-0000-000000000009'::uuid, 'Object-Oriented Programming'),
  ('00000000-0000-0000-0000-000000000009'::uuid, 'Database Management'),
  ('00000000-0000-0000-0000-000000000010'::uuid, 'Microeconomics'),
  ('00000000-0000-0000-0000-000000000010'::uuid, 'Business Statistics'),
  ('00000000-0000-0000-0000-000000000011'::uuid, 'Criminal Law'),
  ('00000000-0000-0000-0000-000000000011'::uuid, 'Forensic Science'),
  ('00000000-0000-0000-0000-000000000012'::uuid, 'Assessment of Learning'),
  ('00000000-0000-0000-0000-000000000012'::uuid, 'Curriculum Development'),
  ('00000000-0000-0000-0000-000000000013'::uuid, 'Architectural Design'),
  ('00000000-0000-0000-0000-000000000013'::uuid, 'Visual Graphics'),
  ('00000000-0000-0000-0000-000000000014'::uuid, 'Constitutional Law'),
  ('00000000-0000-0000-0000-000000000014'::uuid, 'Obligations & Contracts'),
  ('00000000-0000-0000-0000-000000000015'::uuid, 'Discrete Mathematics'),
  ('00000000-0000-0000-0000-000000000015'::uuid, 'Computer Science')
) as v(profile_id, subj_name)
join public.subjects s on s.name = v.subj_name
on conflict do nothing;

insert into public.tutor_availability_days (profile_id, day_of_week) values
  ('00000000-0000-0000-0000-000000000001', 'Mon'),
  ('00000000-0000-0000-0000-000000000001', 'Wed'),
  ('00000000-0000-0000-0000-000000000001', 'Fri'),
  ('00000000-0000-0000-0000-000000000002', 'Tue'),
  ('00000000-0000-0000-0000-000000000002', 'Thu'),
  ('00000000-0000-0000-0000-000000000002', 'Sat'),
  ('00000000-0000-0000-0000-000000000003', 'Mon'),
  ('00000000-0000-0000-0000-000000000003', 'Tue'),
  ('00000000-0000-0000-0000-000000000003', 'Thu'),
  ('00000000-0000-0000-0000-000000000003', 'Fri'),
  ('00000000-0000-0000-0000-000000000004', 'Wed'),
  ('00000000-0000-0000-0000-000000000004', 'Fri'),
  ('00000000-0000-0000-0000-000000000004', 'Sat'),
  ('00000000-0000-0000-0000-000000000006', 'Mon'),
  ('00000000-0000-0000-0000-000000000006', 'Wed'),
  ('00000000-0000-0000-0000-000000000007', 'Tue'),
  ('00000000-0000-0000-0000-000000000007', 'Thu'),
  ('00000000-0000-0000-0000-000000000008', 'Mon'),
  ('00000000-0000-0000-0000-000000000008', 'Fri'),
  ('00000000-0000-0000-0000-000000000009', 'Tue'),
  ('00000000-0000-0000-0000-000000000009', 'Thu'),
  ('00000000-0000-0000-0000-000000000009', 'Sat'),
  ('00000000-0000-0000-0000-000000000011', 'Mon'),
  ('00000000-0000-0000-0000-000000000011', 'Wed'),
  ('00000000-0000-0000-0000-000000000012', 'Tue'),
  ('00000000-0000-0000-0000-000000000012', 'Fri'),
  ('00000000-0000-0000-0000-000000000014', 'Wed'),
  ('00000000-0000-0000-0000-000000000014', 'Sat')
on conflict do nothing;

insert into public.tutor_supported_durations (profile_id, duration_minutes) values
  ('00000000-0000-0000-0000-000000000001', 30),
  ('00000000-0000-0000-0000-000000000001', 45),
  ('00000000-0000-0000-0000-000000000001', 60),
  ('00000000-0000-0000-0000-000000000002', 30),
  ('00000000-0000-0000-0000-000000000002', 45),
  ('00000000-0000-0000-0000-000000000002', 60),
  ('00000000-0000-0000-0000-000000000003', 30),
  ('00000000-0000-0000-0000-000000000003', 45),
  ('00000000-0000-0000-0000-000000000004', 45),
  ('00000000-0000-0000-0000-000000000004', 60),
  ('00000000-0000-0000-0000-000000000006', 30),
  ('00000000-0000-0000-0000-000000000006', 60),
  ('00000000-0000-0000-0000-000000000007', 45),
  ('00000000-0000-0000-0000-000000000007', 60),
  ('00000000-0000-0000-0000-000000000008', 30),
  ('00000000-0000-0000-0000-000000000008', 45),
  ('00000000-0000-0000-0000-000000000009', 30),
  ('00000000-0000-0000-0000-000000000009', 45),
  ('00000000-0000-0000-0000-000000000009', 60),
  ('00000000-0000-0000-0000-000000000011', 30),
  ('00000000-0000-0000-0000-000000000012', 45),
  ('00000000-0000-0000-0000-000000000014', 45),
  ('00000000-0000-0000-0000-000000000014', 60)
on conflict do nothing;

-- 4. PLATFORM SETTINGS
insert into public.platform_settings (id, platform_fee_percent)
values ('default', 15.00)
on conflict (id) do update set platform_fee_percent = excluded.platform_fee_percent;

-- 5. SAMPLE TUTORING SESSIONS (3NF — No derived total/fee/payout columns stored)
insert into public.tutoring_sessions (
  id, tutor_id, student_id, subject_id, description, scheduled_at, duration_minutes,
  status, hourly_rate, fee_percent, payment_status
)
select
  v.id, v.tutor_id, v.student_id, s.id, v.description, v.scheduled_at, v.duration_minutes,
  v.status, v.hourly_rate, v.fee_percent, v.payment_status
from (values
  ('30000000-0000-0000-0000-000000000001'::uuid, '00000000-0000-0000-0000-000000000001'::uuid, '00000000-0000-0000-0000-000000000000'::uuid, 'Computer Science', 'Review Dynamic Programming on trees and Dijkstra graph shortest paths.', now() + interval '1 day', 45, 'accepted', 200.00, 15.00, 'held_in_escrow'),
  ('30000000-0000-0000-0000-000000000002'::uuid, '00000000-0000-0000-0000-000000000002'::uuid, '00000000-0000-0000-0000-000000000000'::uuid, 'Mathematics', 'Eigenvalues, eigenvectors, and SVD decomposition walkthrough.', now() - interval '3 days', 60, 'completed', 180.00, 15.00, 'released')
) as v(id, tutor_id, student_id, subj_name, description, scheduled_at, duration_minutes, status, hourly_rate, fee_percent, payment_status)
join public.subjects s on s.name = v.subj_name
on conflict (id) do nothing;

insert into public.wallet_transactions (id, user_id, session_id, type, amount, description, status) values
('40000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000000', null, 'topup', 650.00, 'GCash Wallet Top-up', 'completed'),
('40000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-000000000000', '30000000-0000-0000-0000-000000000001', 'escrow_hold', 150.00, 'Escrow hold for Computer Science session with Sarah Chen', 'completed')
on conflict (id) do nothing;

-- 6. SAMPLE QUESTIONS (Normalized to subject_id FK)
insert into public.questions (
  id, author_id, subject_id, academic_level, title, body, is_anonymous, view_count, like_count, answer_count
)
select v.id, v.author_id, s.id, v.academic_level, v.title, v.body, v.is_anonymous, v.view_count, v.like_count, v.answer_count
from (values
  ('10000000-0000-0000-0000-000000000001'::uuid, '00000000-0000-0000-0000-000000000001'::uuid, 'Computer Science', '2nd Year', 'Difference between Process and Thread in Operating Systems?', 'I keep getting confused during OS midterm prep. Can someone explain the memory sharing differences and context switching cost between processes and threads?', false, 0, 0, 0),
  ('10000000-0000-0000-0000-000000000002'::uuid, '00000000-0000-0000-0000-000000000002'::uuid, 'Mathematics', '3rd Year', 'Intuitive geometric interpretation of Green''s Theorem?', 'I know the curl formula in 2D, but what is the visual physical intuition behind boundary line integrals equaling the double integral over the region?', false, 0, 0, 0)
) as v(id, author_id, subj_name, academic_level, title, body, is_anonymous, view_count, like_count, answer_count)
join public.subjects s on s.name = v.subj_name
on conflict (id) do update set
  view_count = 0,
  like_count = 0,
  answer_count = 0;

-- 7. SAMPLE STUDY RESOURCES (Normalized to subject_id FK)
insert into public.study_resources (
  id, uploader_id, subject_id, title, resource_type, file_url, download_count, rating
)
select v.id, v.uploader_id, s.id, v.title, v.resource_type, v.file_url, v.download_count, v.rating
from (values
  ('20000000-0000-0000-0000-000000000001'::uuid, '00000000-0000-0000-0000-000000000001'::uuid, 'Computer Science', 'Data Structures & Algorithms Cheat Sheet (Big-O, Trees, Graphs)', 'Notes', 'https://umindanao.edu.ph/resources/dsa_cheatsheet.pdf', 342, 4.95),
  ('20000000-0000-0000-0000-000000000002'::uuid, '00000000-0000-0000-0000-000000000002'::uuid, 'Mathematics', 'Multivariable Calculus: Vector Fields & Stoke''s Theorem Summary', 'Slides', 'https://umindanao.edu.ph/resources/calc3_vectors.pdf', 215, 4.88)
) as v(id, uploader_id, subj_name, title, resource_type, file_url, download_count, rating)
join public.subjects s on s.name = v.subj_name
on conflict (id) do nothing;

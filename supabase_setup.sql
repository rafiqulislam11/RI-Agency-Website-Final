-- =====================================================================
-- RI Creative Agency — Supabase Database Setup (Production Ready)
-- Run this entire script once inside: Supabase Dashboard -> SQL Editor
-- =====================================================================

-- 1. Profiles table (stores student registration & verification status)
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  email text not null,
  full_name text not null,
  mobile text not null,
  whatsapp text not null,
  regno text not null default '',
  year text not null default '',
  institute text not null default '',
  course_id text not null default 'gdf-level-4' check (course_id in ('office-application', 'basic-graphic-design', 'advanced-graphic-design', 'gdf-level-3', 'gdf-level-4')),
  course_name text not null default 'Graphic Design for Freelancing Level-4',
  course_fee integer not null default 0 check (course_fee >= 0),
  payment_method text not null default 'free' check (payment_method in ('free', 'bkash', 'bkash_payment', 'bkash_send', 'nagad_send')),
  bkash_sender text not null default '',
  bkash_trxid text not null default '',
  payment_status text not null default 'not_required' check (payment_status in ('not_required', 'pending', 'verified', 'rejected')),
  ps text not null default 'Beginner',
  ai text not null default 'Beginner',
  district text default '',
  batch_time text default 'Evening',
  portfolio_url text default '',
  why text not null,
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  is_admin boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 2. Lesson progress table (syncs completed lessons across devices)
create table if not exists public.lesson_progress (
  user_id uuid not null references auth.users (id) on delete cascade,
  lesson_id text not null,
  completed_at timestamptz not null default now(),
  primary key (user_id, lesson_id)
);

-- Safe idempotent column additions & defaults for existing deployments
alter table public.profiles alter column regno set default '';
alter table public.profiles alter column year set default '';
alter table public.profiles alter column institute set default '';
alter table public.profiles add column if not exists course_id text not null default 'gdf-level-4';
alter table public.profiles add column if not exists course_name text not null default 'Graphic Design for Freelancing Level-4';
alter table public.profiles add column if not exists course_fee integer not null default 0;
alter table public.profiles add column if not exists payment_method text not null default 'free';
alter table public.profiles drop constraint if exists profiles_payment_method_check;
alter table public.profiles add constraint profiles_payment_method_check check (payment_method in ('free', 'bkash', 'bkash_payment', 'bkash_send', 'nagad_send'));
alter table public.profiles add column if not exists bkash_sender text not null default '';
alter table public.profiles add column if not exists bkash_trxid text not null default '';
alter table public.profiles add column if not exists payment_status text not null default 'not_required';

-- Helpful indexes for admin filtering, course reporting, and bKash TrxID lookups
create index if not exists idx_profiles_status_created on public.profiles (status, created_at desc);
create index if not exists idx_profiles_course_payment on public.profiles (course_id, payment_status);
create index if not exists idx_profiles_bkash_trxid on public.profiles (bkash_trxid) where bkash_trxid <> '';
create index if not exists idx_lesson_progress_user on public.lesson_progress (user_id);

-- 3. Auto-update updated_at timestamp
create or replace function public.handle_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_profiles_updated_at on public.profiles;
create trigger trg_profiles_updated_at
  before update on public.profiles
  for each row execute function public.handle_updated_at();

-- 4. Auto-create profile row on student sign-up (server-derives fees/status — never trusts client status/fee/is_admin)
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_course_id text := coalesce(new.raw_user_meta_data ->> 'course_id', 'gdf-level-4');
  v_course_name text;
  v_course_fee integer;
  v_payment_method text;
  v_payment_status text;
begin
  case v_course_id
    when 'office-application' then
      v_course_name := 'Office Application';
      v_course_fee := 2500;
    when 'basic-graphic-design' then
      v_course_name := 'Basic Graphic Design';
      v_course_fee := 3000;
    when 'advanced-graphic-design' then
      v_course_name := 'Advanced Graphic Design';
      v_course_fee := 4500;
    when 'gdf-level-3' then
      v_course_name := 'Graphic Design for Freelancing Level-3';
      v_course_fee := 5000;
    else
      v_course_id := 'gdf-level-4';
      v_course_name := 'Graphic Design for Freelancing Level-4';
      v_course_fee := 0;
  end case;

  if v_course_fee > 0 then
    v_payment_method := coalesce(new.raw_user_meta_data ->> 'payment_method', 'bkash_payment');
    if v_payment_method not in ('bkash', 'bkash_payment', 'bkash_send', 'nagad_send') then
      v_payment_method := 'bkash_payment';
    end if;
    v_payment_status := 'pending';
  else
    v_payment_method := 'free';
    v_payment_status := 'not_required';
  end if;

  insert into public.profiles (
    id, email, full_name, mobile, whatsapp,
    course_id, course_name, course_fee, payment_method, bkash_sender, bkash_trxid, payment_status,
    regno, year, institute,
    ps, ai, district, batch_time, portfolio_url, why, status, is_admin
  )
  values (
    new.id,
    coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    coalesce(new.raw_user_meta_data ->> 'mobile', ''),
    coalesce(new.raw_user_meta_data ->> 'whatsapp', ''),
    v_course_id,
    v_course_name,
    v_course_fee,
    v_payment_method,
    case when v_course_fee > 0 then coalesce(new.raw_user_meta_data ->> 'bkash_sender', '') else '' end,
    case when v_course_fee > 0 then upper(trim(coalesce(new.raw_user_meta_data ->> 'bkash_trxid', ''))) else '' end,
    v_payment_status,
    coalesce(new.raw_user_meta_data ->> 'regno', ''),
    coalesce(new.raw_user_meta_data ->> 'year', ''),
    coalesce(new.raw_user_meta_data ->> 'institute', ''),
    coalesce(new.raw_user_meta_data ->> 'ps', 'Beginner'),
    coalesce(new.raw_user_meta_data ->> 'ai', 'Beginner'),
    coalesce(new.raw_user_meta_data ->> 'district', ''),
    coalesce(new.raw_user_meta_data ->> 'batch_time', 'Evening'),
    coalesce(new.raw_user_meta_data ->> 'portfolio_url', ''),
    coalesce(new.raw_user_meta_data ->> 'why', ''),
    'pending',
    false
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

revoke execute on function public.handle_new_user() from public, anon, authenticated;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- 5. Enable Row Level Security (RLS) & explicit Data API grants
alter table public.profiles enable row level security;
alter table public.lesson_progress enable row level security;

revoke all on public.profiles from anon;
revoke all on public.lesson_progress from anon;
grant select, update on public.profiles to authenticated;
grant select, insert, delete on public.lesson_progress to authenticated;

-- Helper: check if current authenticated user is an admin (in non-callable scope for anon)
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select case
    when (select auth.uid()) is null then false
    else coalesce((select is_admin from public.profiles where id = (select auth.uid())), false)
  end;
$$;

revoke execute on function public.is_admin() from public, anon;
grant execute on function public.is_admin() to authenticated;

-- Profiles policies (explicit TO authenticated + cached (select auth.uid()))
drop policy if exists "Students read own profile" on public.profiles;
create policy "Students read own profile"
  on public.profiles for select
  to authenticated
  using ((select auth.uid()) = id or public.is_admin());

drop policy if exists "Students update own profile safe fields" on public.profiles;
create policy "Students update own profile safe fields"
  on public.profiles for update
  to authenticated
  using ((select auth.uid()) = id or public.is_admin())
  with check (
    public.is_admin()
    or (
      (select auth.uid()) = id
      and status = (select p.status from public.profiles p where p.id = (select auth.uid()))
      and payment_status = (select p.payment_status from public.profiles p where p.id = (select auth.uid()))
      and course_fee = (select p.course_fee from public.profiles p where p.id = (select auth.uid()))
      and payment_method = (select p.payment_method from public.profiles p where p.id = (select auth.uid()))
      and course_id = (select p.course_id from public.profiles p where p.id = (select auth.uid()))
      and bkash_sender = (select p.bkash_sender from public.profiles p where p.id = (select auth.uid()))
      and bkash_trxid = (select p.bkash_trxid from public.profiles p where p.id = (select auth.uid()))
      and is_admin = false
    )
  );

-- Lesson progress policies (students manage only their own rows)
drop policy if exists "Students manage own progress" on public.lesson_progress;
create policy "Students manage own progress"
  on public.lesson_progress for select
  to authenticated
  using ((select auth.uid()) = user_id or public.is_admin());

drop policy if exists "Students insert own progress" on public.lesson_progress;
create policy "Students insert own progress"
  on public.lesson_progress for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

drop policy if exists "Students delete own progress" on public.lesson_progress;
create policy "Students delete own progress"
  on public.lesson_progress for delete
  to authenticated
  using ((select auth.uid()) = user_id);

-- =====================================================================
-- Helpful Admin SQL Snippets (run manually when managing students)
-- =====================================================================

-- Make your own account an admin (replace email first):
-- update public.profiles set is_admin = true, status = 'approved' where email = 'rafiqulislam.globalwork@gmail.com';

-- List pending registrations with bKash TrxID:
-- select full_name, email, course_name, course_fee, bkash_sender, bkash_trxid, payment_status, regno, mobile, status, created_at
-- from public.profiles where status = 'pending' order by created_at desc;

-- Approve a student & verify bKash payment by email:
-- update public.profiles set status = 'approved', payment_status = case when course_fee > 0 then 'verified' else 'not_required' end where email = 'student@example.com';

-- Reject a student by email:
-- update public.profiles set status = 'rejected', payment_status = case when course_fee > 0 then 'rejected' else 'not_required' end where email = 'student@example.com';

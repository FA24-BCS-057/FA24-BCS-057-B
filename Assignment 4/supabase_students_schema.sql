-- ============================================================================
-- SylvaAcad 057 — Assignment 4 (FA24-BCS-057 — Samiya)
-- Supabase PostgreSQL Schema for Offline-First Student Record Management System
-- Run this script once in your Supabase Project -> SQL Editor.
-- ============================================================================

create table if not exists public.students (
  id text primary key,
  name text not null,
  roll_number text not null,
  registration_number text not null,
  email text not null,
  phone text not null,
  department text not null,
  semester integer not null check (semester >= 1 and semester <= 12),
  address text,
  gender text,
  notes text,
  version integer not null default 1,
  sync_status text not null default 'synced',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

-- Enforce case-insensitive uniqueness on active (non-deleted) roll & registration numbers
create unique index if not exists idx_students_active_roll_unique
  on public.students (lower(roll_number))
  where deleted_at is null;

create unique index if not exists idx_students_active_reg_unique
  on public.students (lower(registration_number))
  where deleted_at is null;

create index if not exists idx_students_department on public.students (department);
create index if not exists idx_students_semester on public.students (semester);
create index if not exists idx_students_updated_at on public.students (updated_at desc);

-- Keep server updated_at consistent when modified from SQL Editor / Studio
create or replace function public.touch_students_updated_at()
returns trigger
language plpgsql
as $$
begin
  if new.updated_at is null then
    new.updated_at = now();
  end if;
  return new;
end;
$$;

drop trigger if exists trg_students_touch_updated_at on public.students;
create trigger trg_students_touch_updated_at
  before insert or update on public.students
  for each row
  execute function public.touch_students_updated_at();

-- Enable Row Level Security (RLS)
alter table public.students enable row level security;

-- Academic assignment client policy (using public anon publishable key).
-- For multi-tenant production deployments, scope policies to auth.uid().
drop policy if exists "SylvaAcad students read policy" on public.students;
create policy "SylvaAcad students read policy"
  on public.students
  for select
  to anon, authenticated
  using (true);

drop policy if exists "SylvaAcad students insert policy" on public.students;
create policy "SylvaAcad students insert policy"
  on public.students
  for insert
  to anon, authenticated
  with check (true);

drop policy if exists "SylvaAcad students update policy" on public.students;
create policy "SylvaAcad students update policy"
  on public.students
  for update
  to anon, authenticated
  using (true)
  with check (true);

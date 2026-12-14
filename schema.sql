-- Run this in Supabase SQL Editor.
create extension if not exists pgcrypto;

create table if not exists public.responses (
  id uuid primary key default gen_random_uuid(),
  forgiveness text not null,
  destination text not null,
  foods text[] not null default '{}',
  other_food text,
  timing text not null,
  preferred_date date,
  compensation text not null,
  message text,
  created_at timestamptz not null default now()
);

-- Authenticated admin IDs are explicitly allow-listed here.
create table if not exists public.admin_users (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

alter table public.responses enable row level security;
alter table public.admin_users enable row level security;

create or replace function public.is_admin()
returns boolean language sql stable security definer
set search_path = public
as $$
  select exists (select 1 from public.admin_users where user_id = auth.uid());
$$;

-- Anyone with the public anon key can submit a response; only allow-listed admins can read.
-- Submissions go through this narrowly-scoped function. It returns only the new UUID;
-- anonymous visitors do not receive SELECT access to the private response table.
create or replace function public.submit_response(
  p_forgiveness text,
  p_destination text,
  p_foods text[],
  p_other_food text,
  p_timing text,
  p_preferred_date date,
  p_compensation text,
  p_message text
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare new_id uuid;
begin
  if coalesce(trim(p_forgiveness), '') = ''
     or coalesce(trim(p_destination), '') = ''
     or coalesce(trim(p_timing), '') = ''
     or coalesce(trim(p_compensation), '') = ''
     or p_foods is null then
    raise exception 'Please complete all required answers.';
  end if;

  insert into public.responses
    (forgiveness, destination, foods, other_food, timing, preferred_date, compensation, message)
  values
    (p_forgiveness, p_destination, p_foods, nullif(p_other_food, ''),
     p_timing, p_preferred_date, p_compensation, nullif(p_message, ''))
  returning id into new_id;

  return new_id;
end;
$$;

revoke all on function public.submit_response(text,text,text[],text,date,text,text) from public;
grant execute on function public.submit_response(text,text,text[],text,date,text,text) to anon, authenticated;

create policy "admins can read responses"
on public.responses for select to authenticated
using (public.is_admin());

create policy "admins can delete responses"
on public.responses for delete to authenticated
using (public.is_admin());

-- Admin membership cannot be read or changed through the client API.
revoke all on public.admin_users from anon, authenticated;
grant select on public.responses to authenticated;
grant select, delete on public.responses to authenticated;

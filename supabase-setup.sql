create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  email text not null,
  full_name text not null default '',
  role text not null default 'client' check (role in ('client', 'admin')),
  created_at timestamptz not null default now()
);

create table if not exists public.service_requests (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references auth.users (id) on delete cascade,
  device text not null,
  model text not null default '',
  issue text not null,
  status text not null default 'received'
    check (status in ('received', 'reviewing', 'quoted', 'approved', 'rejected', 'completed')),
  quote_total numeric(10, 2) check (quote_total is null or quote_total >= 0),
  quote_notes text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists service_requests_customer_created_idx
  on public.service_requests (customer_id, created_at desc);

create or replace function public.is_site_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles
    where id = (select auth.uid()) and role = 'admin'
  );
$$;

create or replace function public.create_profile_for_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, email, full_name)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data ->> 'full_name', '')
  );
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_profile on auth.users;
create trigger on_auth_user_created_profile
  after insert on auth.users
  for each row execute procedure public.create_profile_for_new_user();

alter table public.profiles enable row level security;
alter table public.service_requests enable row level security;

revoke all on public.profiles from anon, authenticated;
grant select on public.profiles to authenticated;
grant update (full_name) on public.profiles to authenticated;

revoke all on public.service_requests from anon, authenticated;
grant select on public.service_requests to authenticated;
grant insert (customer_id, device, model, issue) on public.service_requests to authenticated;
grant update (status, quote_total, quote_notes, updated_at) on public.service_requests to authenticated;

drop policy if exists "Profiles visible to owner and admins" on public.profiles;
create policy "Profiles visible to owner and admins"
  on public.profiles for select to authenticated
  using (id = (select auth.uid()) or (select public.is_site_admin()));

drop policy if exists "Clients create their own requests" on public.service_requests;
create policy "Clients create their own requests"
  on public.service_requests for insert to authenticated
  with check (customer_id = (select auth.uid()));

drop policy if exists "Requests visible to owner and admins" on public.service_requests;
create policy "Requests visible to owner and admins"
  on public.service_requests for select to authenticated
  using (customer_id = (select auth.uid()) or (select public.is_site_admin()));

drop policy if exists "Admins manage request quotes" on public.service_requests;
create policy "Admins manage request quotes"
  on public.service_requests for update to authenticated
  using ((select public.is_site_admin()))
  with check ((select public.is_site_admin()));

grant execute on function public.is_site_admin() to authenticated;

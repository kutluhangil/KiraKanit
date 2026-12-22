-- KiraKanit Initial Schema (A6 + B11 RLS)
-- Region: EU (Frankfurt)

create extension if not exists pgcrypto;

-- 1. Properties
create table if not exists public.properties (
  id uuid primary key default gen_random_uuid(),
  owner uuid not null references auth.users (id) on delete cascade,
  label text not null,
  address_text text,
  city text,
  floor_unit text,
  created_at timestamptz not null default now()
);

-- 2. Reports
create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties (id) on delete cascade,
  kind text not null check (kind in ('move_in', 'move_out')),
  based_on uuid references public.reports (id),
  version int not null default 1 check (version >= 1),
  status text not null default 'draft' check (status in ('draft', 'sent', 'approved', 'disputed', 'locked')),
  manifest_sha256 text,
  locked_at timestamptz,
  key_count int not null default 0 check (key_count >= 0),
  fixtures_json jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now()
);

-- 3. Parties
create table if not exists public.parties (
  id uuid primary key default gen_random_uuid(),
  report_id uuid not null references public.reports (id) on delete cascade,
  name text not null,
  role text not null check (role in ('tenant', 'landlord', 'agent')),
  contact_hint text
);

-- 4. Rooms
create table if not exists public.rooms (
  id uuid primary key default gen_random_uuid(),
  report_id uuid not null references public.reports (id) on delete cascade,
  name text not null,
  sort int not null default 0
);

-- 5. Media
create table if not exists public.media (
  id uuid primary key default gen_random_uuid(),
  room_id uuid not null references public.rooms (id) on delete cascade,
  step_key text not null,
  kind text not null check (kind in ('photo', 'video')),
  storage_path text not null,
  sha256 text not null check (sha256 ~ '^[0-9a-f]{64}$'),
  captured_at_device timestamptz not null,
  received_at_server timestamptz not null default now(),
  width int,
  height int
);

-- 6. Damages
create table if not exists public.damages (
  id uuid primary key default gen_random_uuid(),
  media_id uuid not null references public.media (id) on delete cascade,
  shape jsonb not null,
  note text,
  severity text not null check (severity in ('scratch', 'broken', 'stain', 'missing', 'not_working')),
  existed_at_move_in boolean not null default false
);

-- 7. Meters
create table if not exists public.meters (
  id uuid primary key default gen_random_uuid(),
  report_id uuid not null references public.reports (id) on delete cascade,
  kind text not null check (kind in ('electric', 'water', 'gas')),
  value text,
  media_id uuid references public.media (id) on delete set null
);

-- 8. Approvals
create table if not exists public.approvals (
  id uuid primary key default gen_random_uuid(),
  report_id uuid not null references public.reports (id) on delete cascade,
  party_id uuid references public.parties (id) on delete set null,
  decision text not null check (decision in ('approved', 'disputed')),
  note text,
  verified_email text not null,
  ip_prefix text not null,
  manifest_sha256 text not null check (manifest_sha256 ~ '^[0-9a-f]{64}$'),
  decided_at timestamptz not null default now()
);

-- 9. Approval invites (for web counterparty view + single-use OTP)
create table if not exists public.report_invites (
  id uuid primary key default gen_random_uuid(),
  report_id uuid not null references public.reports (id) on delete cascade,
  party_id uuid references public.parties (id) on delete set null,
  token_hash text not null unique,
  otp_hash text,
  otp_expires_at timestamptz,
  recipient_email text,
  expires_at timestamptz not null,
  used_at timestamptz,
  created_at timestamptz not null default now()
);

-- 10. Entitlements (StoreKit 2 / Play Billing verified server-side)
create table if not exists public.entitlements (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  product_id text not null,
  platform text not null check (platform in ('ios', 'android')),
  transaction_id text not null unique,
  report_id uuid references public.reports (id) on delete set null,
  expires_at timestamptz,
  created_at timestamptz not null default now()
);

-- Immutability guard: locked reports cannot be modified (new version must be created)
create or replace function public.prevent_locked_report_mutation()
returns trigger
language plpgsql
as $$
begin
  if old.status = 'locked' or old.locked_at is not null then
    raise exception 'Kilitli tutanak degistirilemez; yeni surum olusturun.';
  end if;
  return new;
end;
$$;

drop trigger if exists trg_prevent_locked_report_mutation on public.reports;
create trigger trg_prevent_locked_report_mutation
  before update on public.reports
  for each row
  execute function public.prevent_locked_report_mutation();

-- Helper: check report ownership
create or replace function public.is_report_owner(target_report_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.reports r
    join public.properties p on p.id = r.property_id
    where r.id = target_report_id
      and p.owner = auth.uid()
  );
$$;

-- Enable RLS on ALL tables (B11: no table without RLS)
alter table public.properties enable row level security;
alter table public.reports enable row level security;
alter table public.parties enable row level security;
alter table public.rooms enable row level security;
alter table public.media enable row level security;
alter table public.damages enable row level security;
alter table public.meters enable row level security;
alter table public.approvals enable row level security;
alter table public.report_invites enable row level security;
alter table public.entitlements enable row level security;

-- Owner policies
create policy properties_owner_all on public.properties
  for all using (owner = auth.uid()) with check (owner = auth.uid());

create policy reports_owner_all on public.reports
  for all using (public.is_report_owner(id)) with check (
    exists (select 1 from public.properties p where p.id = property_id and p.owner = auth.uid())
  );

create policy parties_owner_all on public.parties
  for all using (public.is_report_owner(report_id)) with check (public.is_report_owner(report_id));

create policy rooms_owner_all on public.rooms
  for all using (public.is_report_owner(report_id)) with check (public.is_report_owner(report_id));

create policy media_owner_all on public.media
  for all using (
    exists (select 1 from public.rooms rm where rm.id = room_id and public.is_report_owner(rm.report_id))
  ) with check (
    exists (select 1 from public.rooms rm where rm.id = room_id and public.is_report_owner(rm.report_id))
  );

create policy damages_owner_all on public.damages
  for all using (
    exists (
      select 1 from public.media m
      join public.rooms rm on rm.id = m.room_id
      where m.id = media_id and public.is_report_owner(rm.report_id)
    )
  ) with check (
    exists (
      select 1 from public.media m
      join public.rooms rm on rm.id = m.room_id
      where m.id = media_id and public.is_report_owner(rm.report_id)
    )
  );

create policy meters_owner_all on public.meters
  for all using (public.is_report_owner(report_id)) with check (public.is_report_owner(report_id));

create policy approvals_owner_read on public.approvals
  for select using (public.is_report_owner(report_id));

create policy report_invites_owner_all on public.report_invites
  for all using (public.is_report_owner(report_id)) with check (public.is_report_owner(report_id));

create policy entitlements_owner_read on public.entitlements
  for select using (user_id = auth.uid());

-- Storage: private bucket for original media (signed URLs 15 min via Edge Function)
insert into storage.buckets (id, name, public)
values ('report-media', 'report-media', false)
on conflict (id) do nothing;

create policy report_media_owner_access on storage.objects
  for all
  using (bucket_id = 'report-media' and auth.uid()::text = (storage.foldername(name))[1])
  with check (bucket_id = 'report-media' and auth.uid()::text = (storage.foldername(name))[1]);

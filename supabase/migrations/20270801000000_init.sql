-- The office side. A phone sends changes, each with an id it made itself, and
-- may send the same one twice after losing signal half way. The second time
-- does nothing.

create table technicians (
  user_id uuid primary key references auth.users on delete cascade,
  name text not null default 'New technician'
);

create table customers (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  street text not null,
  area text not null default '',
  phone text not null default ''
);

create table parts (
  id text primary key,
  position int not null unique,
  name text not null,
  price int not null check (price >= 0)
);

create table van (
  user_id uuid not null references technicians on delete cascade,
  part_id text not null references parts on delete cascade,
  in_van int not null default 0 check (in_van >= 0),
  keep int not null default 0 check (keep >= 0),
  primary key (user_id, part_id)
);

create table jobs (
  id uuid primary key default gen_random_uuid(),
  number int generated always as identity (start with 2001) unique,
  user_id uuid references technicians on delete set null,
  customer_id uuid not null references customers on delete restrict,
  at timestamptz not null,
  problem text not null,
  unit text not null default '',
  access text not null default '',
  last_time text not null default '',
  stage text not null default 'waiting' check (stage in ('waiting', 'started', 'finished', 'failed')),
  started_at timestamptz,
  ended_at timestamptz,
  note text not null default '',
  signed_by text not null default '',
  signature jsonb not null default '[]',
  reason text check (reason in ('nobody', 'part', 'unsafe')),
  total int,
  check (ended_at is null or started_at is null or ended_at >= started_at)
);
create index on jobs (user_id, at);

create table job_checks (
  id uuid primary key default gen_random_uuid(),
  job_id uuid not null references jobs on delete cascade,
  position int not null,
  label text not null,
  done boolean not null default false,
  unique (job_id, position)
);

create table job_parts (
  job_id uuid not null references jobs on delete cascade,
  part_id text not null references parts on delete restrict,
  count int not null check (count > 0),
  -- What it cost on the day, whatever it costs later.
  price int not null,
  primary key (job_id, part_id)
);

create table job_shots (
  job_id uuid not null references jobs on delete cascade,
  "when" text not null check ("when" in ('before', 'after')),
  id uuid not null,
  path text not null,
  primary key (job_id, "when")
);

-- Every change that has been dealt with, kept as a record of who did what.
create table changes (
  id uuid primary key,
  user_id uuid not null references technicians on delete cascade,
  job_id uuid references jobs on delete cascade,
  kind text not null,
  data jsonb not null,
  at timestamptz not null,
  arrived timestamptz not null default now()
);

alter table technicians enable row level security;
alter table customers enable row level security;
alter table parts enable row level security;
alter table van enable row level security;
alter table jobs enable row level security;
alter table job_checks enable row level security;
alter table job_parts enable row level security;
alter table job_shots enable row level security;
alter table changes enable row level security;
-- No policies on purpose: a phone only has the two functions below.
revoke all on technicians, customers, parts, van, jobs, job_checks, job_parts, job_shots, changes from anon, authenticated;

create function new_technician() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into technicians (user_id, name)
  values (new.id, coalesce(nullif(trim(new.raw_user_meta_data ->> 'name'), ''), 'New technician'));
  return new;
end $$;
create trigger new_technician after insert on auth.users for each row execute function new_technician();

create function my_day(p_from timestamptz, p_to timestamptz) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'jobs', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', j.id, 'number', j.number, 'at', j.at, 'problem', j.problem, 'unit', j.unit, 'access', j.access,
        'last_time', j.last_time, 'stage', j.stage, 'started_at', j.started_at, 'ended_at', j.ended_at,
        'note', j.note, 'signed_by', j.signed_by, 'signature', j.signature, 'reason', j.reason,
        'customer', jsonb_build_object('name', c.name, 'street', c.street, 'area', c.area, 'phone', c.phone),
        'checks', coalesce((select jsonb_agg(jsonb_build_object('id', k.id, 'label', k.label, 'done', k.done) order by k.position) from job_checks k where k.job_id = j.id), '[]'),
        'used', coalesce((select jsonb_object_agg(p.part_id, p.count) from job_parts p where p.job_id = j.id), '{}'),
        'shots', coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'when', s."when", 'path', s.path)) from job_shots s where s.job_id = j.id), '[]')
      ) order by j.at)
      from jobs j join customers c on c.id = j.customer_id
      where j.user_id = auth.uid() and j.at >= p_from and j.at < p_to), '[]'),
    'van', coalesce((
      select jsonb_agg(jsonb_build_object('id', p.id, 'name', p.name, 'price', p.price, 'in_van', v.in_van, 'keep', v.keep) order by p.position)
      from van v join parts p on p.id = v.part_id where v.user_id = auth.uid()), '[]'))
$$;

-- The visit covers the first hour; after that, each half hour started.
create function time_cost(p_from timestamptz, p_to timestamptz) returns int
language sql immutable as $$
  select 9500 + 3500 * greatest(0, ceil((extract(epoch from p_to - p_from) - 3600) / 1800.0))::int
$$;

create function apply_change(p_id uuid, p_job uuid, p_kind text, p_data jsonb, p_at timestamptz) returns void
language plpgsql security definer set search_path = public as $$
declare
  me uuid := auth.uid();
  j jobs;
  v_at timestamptz := least(p_at, now());  -- A phone's clock can run ahead.
  v_had int; v_want int; v_price int;
begin
  if me is null then raise exception 'not_signed_in'; end if;
  insert into changes (id, user_id, job_id, kind, data, at) values (p_id, me, p_job, p_kind, p_data, v_at)
  on conflict (id) do nothing;
  if not found then return; end if;

  if p_kind = 'restock' then
    update van set in_van = keep where user_id = me and in_van < keep;
    return;
  end if;

  select * into j from jobs where id = p_job for update;
  if not found or j.user_id is distinct from me then raise exception 'not_yours'; end if;
  if j.stage in ('finished', 'failed') then raise exception 'already_over'; end if;

  case p_kind
  when 'start' then
    update jobs set stage = 'started', started_at = v_at where id = p_job and stage = 'waiting';
  when 'check' then
    update job_checks set done = (p_data ->> 'done')::boolean where job_id = p_job and id = (p_data ->> 'check')::uuid;
    if not found then raise exception 'bad_change'; end if;
  when 'part' then
    v_want := (p_data ->> 'count')::int;
    select price into v_price from parts where id = p_data ->> 'part';
    if not found or v_want < 0 then raise exception 'bad_change'; end if;
    select count into v_had from job_parts where job_id = p_job and part_id = p_data ->> 'part';
    v_had := coalesce(v_had, 0);
    -- The van and the job move together or not at all.
    update van set in_van = in_van + v_had - v_want
    where user_id = me and part_id = p_data ->> 'part' and in_van + v_had - v_want >= 0;
    if not found then raise exception 'not_in_van'; end if;
    if v_want = 0 then
      delete from job_parts where job_id = p_job and part_id = p_data ->> 'part';
    else
      insert into job_parts values (p_job, p_data ->> 'part', v_want, v_price)
      on conflict (job_id, part_id) do update set count = excluded.count;
    end if;
  when 'shot' then
    if split_part(p_data ->> 'path', '/', 1) <> me::text then raise exception 'bad_change'; end if;
    insert into job_shots (job_id, "when", id, path) values (p_job, p_data ->> 'when', (p_data ->> 'shot')::uuid, p_data ->> 'path')
    on conflict (job_id, "when") do update set id = excluded.id, path = excluded.path;
  when 'note' then
    update jobs set note = left(p_data ->> 'text', 2000) where id = p_job;
  when 'finish' then
    if j.stage <> 'started' or length(trim(coalesce(p_data ->> 'name', ''))) = 0 or jsonb_array_length(p_data -> 'signature') = 0 then
      raise exception 'bad_change';
    end if;
    v_at := greatest(v_at, j.started_at);
    -- The price is worked out here. The phone's sum is only for showing.
    update jobs set stage = 'finished', ended_at = v_at, signed_by = trim(p_data ->> 'name'), signature = p_data -> 'signature',
      total = time_cost(j.started_at, v_at) + (select coalesce(sum(count * price), 0) from job_parts where job_id = p_job)
    where id = p_job;
  when 'fail' then
    update jobs set stage = 'failed', ended_at = greatest(v_at, j.started_at), reason = p_data ->> 'reason' where id = p_job;
  else
    raise exception 'bad_change';
  end case;
end $$;

revoke execute on all functions in schema public from public, anon, authenticated;
grant execute on function my_day, apply_change to authenticated;

-- Photos, in a private bucket with a folder for each technician.
do $$ begin
  if to_regclass('storage.buckets') is not null then
    insert into storage.buckets (id, name, public) values ('job-photos', 'job-photos', false) on conflict do nothing;
    create policy "your own photos" on storage.objects for all to authenticated
      using (bucket_id = 'job-photos' and (storage.foldername(name))[1] = (select auth.uid())::text)
      with check (bucket_id = 'job-photos' and (storage.foldername(name))[1] = (select auth.uid())::text);
  end if;
end $$;

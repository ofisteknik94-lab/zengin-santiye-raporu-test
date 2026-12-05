-- Zengin İzolasyon: kişi ve malzeme bazlı günlük rapor icmali
-- Supabase > SQL Editor ekranında bu dosyanın TAMAMINI çalıştırın.
create table if not exists public.icmal_reports (
  id uuid primary key default gen_random_uuid(),
  report_key text not null unique,
  report_date date not null,
  site_name text not null,
  supervisor_name text,
  photo_count integer not null default 0,
  updated_at timestamptz not null default now()
);

create table if not exists public.icmal_report_personnel (
  id uuid primary key default gen_random_uuid(),
  report_id uuid not null references public.icmal_reports(id) on delete cascade,
  person_name text not null,
  start_time text,
  end_time text,
  yevmiye numeric(8,2) not null default 0
);

create table if not exists public.icmal_report_materials (
  id uuid primary key default gen_random_uuid(),
  report_id uuid not null references public.icmal_reports(id) on delete cascade,
  material_name text not null,
  quantity numeric(12,2) not null default 0,
  unit_name text not null
);

create index if not exists idx_icmal_reports_date_site
  on public.icmal_reports(report_date, site_name);
create index if not exists idx_icmal_personnel_report
  on public.icmal_report_personnel(report_id);
create index if not exists idx_icmal_materials_report
  on public.icmal_report_materials(report_id);

alter table public.icmal_reports enable row level security;
alter table public.icmal_report_personnel enable row level security;
alter table public.icmal_report_materials enable row level security;

-- Uygulama giriş sistemi kullanmadığı için yazma yalnızca doğrulamalı RPC üzerinden yapılır.
revoke all on public.icmal_reports from anon, authenticated;
revoke all on public.icmal_report_personnel from anon, authenticated;
revoke all on public.icmal_report_materials from anon, authenticated;

create or replace function public.upsert_daily_report_details(
  p_report_key text,
  p_report_date date,
  p_site_name text,
  p_supervisor_name text,
  p_people jsonb,
  p_materials jsonb,
  p_photo_count integer default 0
) returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_report_id uuid;
  v_person jsonb;
  v_material jsonb;
begin
  if coalesce(trim(p_report_key), '') = '' or coalesce(trim(p_site_name), '') = '' then
    raise exception 'Rapor anahtarı ve şantiye adı zorunludur';
  end if;
  if jsonb_typeof(coalesce(p_people, '[]'::jsonb)) <> 'array'
     or jsonb_typeof(coalesce(p_materials, '[]'::jsonb)) <> 'array' then
    raise exception 'Personel ve malzeme verileri liste olmalıdır';
  end if;

  insert into public.icmal_reports
    (report_key, report_date, site_name, supervisor_name, photo_count, updated_at)
  values
    (p_report_key, p_report_date, p_site_name, p_supervisor_name, greatest(coalesce(p_photo_count,0),0), now())
  on conflict (report_key) do update set
    report_date = excluded.report_date,
    site_name = excluded.site_name,
    supervisor_name = excluded.supervisor_name,
    photo_count = excluded.photo_count,
    updated_at = now()
  returning id into v_report_id;

  delete from public.icmal_report_personnel where report_id = v_report_id;
  delete from public.icmal_report_materials where report_id = v_report_id;

  for v_person in select value from jsonb_array_elements(coalesce(p_people, '[]'::jsonb))
  loop
    insert into public.icmal_report_personnel
      (report_id, person_name, start_time, end_time, yevmiye)
    values (
      v_report_id,
      coalesce(nullif(trim(v_person->>'name'), ''), 'İsimsiz personel'),
      nullif(v_person->>'start',''),
      nullif(v_person->>'end',''),
      greatest(coalesce(nullif(v_person->>'yevmiye','')::numeric,0),0)
    );
  end loop;

  for v_material in select value from jsonb_array_elements(coalesce(p_materials, '[]'::jsonb))
  loop
    insert into public.icmal_report_materials
      (report_id, material_name, quantity, unit_name)
    values (
      v_report_id,
      coalesce(nullif(trim(v_material->>'name'), ''), 'İsimsiz malzeme'),
      greatest(coalesce(nullif(v_material->>'quantity','')::numeric,0),0),
      coalesce(nullif(trim(v_material->>'unit'), ''), 'birim')
    );
  end loop;

  return v_report_id;
end;
$$;

revoke all on function public.upsert_daily_report_details(text,date,text,text,jsonb,jsonb,integer) from public;
grant execute on function public.upsert_daily_report_details(text,date,text,text,jsonb,jsonb,integer) to anon, authenticated;


-- İcmal ekranının günlük kayıtları okuyabilmesi için test ortamı okuma yetkileri.
-- Yazma işlemleri yalnızca yukarıdaki SECURITY DEFINER RPC üzerinden yapılır.
grant select on public.icmal_reports to anon, authenticated;
grant select on public.icmal_report_personnel to anon, authenticated;
grant select on public.icmal_report_materials to anon, authenticated;

do $$ begin
  create policy "test read icmal reports" on public.icmal_reports
    for select to anon, authenticated using (true);
exception when duplicate_object then null; end $$;

do $$ begin
  create policy "test read icmal personnel" on public.icmal_report_personnel
    for select to anon, authenticated using (true);
exception when duplicate_object then null; end $$;

do $$ begin
  create policy "test read icmal materials" on public.icmal_report_materials
    for select to anon, authenticated using (true);
exception when duplicate_object then null; end $$;

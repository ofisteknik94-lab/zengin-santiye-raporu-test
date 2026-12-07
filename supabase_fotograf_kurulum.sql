-- Zengin İzolasyon: günlük rapor fotoğrafları için Supabase Storage ve URL alanı
-- Supabase Dashboard > SQL Editor ekranında bu dosyanın tamamını bir kez çalıştırın.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('zengin-report-photos','zengin-report-photos',true,10485760,array['image/jpeg'])
on conflict (id) do update set public=true, file_size_limit=10485760, allowed_mime_types=array['image/jpeg'];

drop policy if exists "Zengin report photos upload" on storage.objects;
create policy "Zengin report photos upload"
on storage.objects for insert to anon, authenticated
with check (bucket_id = 'zengin-report-photos');

drop policy if exists "Zengin report photos read" on storage.objects;
create policy "Zengin report photos read"
on storage.objects for select to anon, authenticated
using (bucket_id = 'zengin-report-photos');

alter table public.icmal_reports
  add column if not exists photo_urls text[] not null default '{}';

drop function if exists public.upsert_daily_report_details(text,date,text,text,jsonb,jsonb,integer);

create or replace function public.upsert_daily_report_details(
  p_report_key text,
  p_report_date date,
  p_site_name text,
  p_supervisor_name text,
  p_people jsonb,
  p_materials jsonb,
  p_photo_count integer default 0,
  p_photo_urls text[] default array[]::text[]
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
    (report_key, report_date, site_name, supervisor_name, photo_count, photo_urls, updated_at)
  values
    (p_report_key, p_report_date, p_site_name, p_supervisor_name,
     greatest(coalesce(p_photo_count,0),0), coalesce(p_photo_urls,array[]::text[]), now())
  on conflict (report_key) do update set
    report_date = excluded.report_date,
    site_name = excluded.site_name,
    supervisor_name = excluded.supervisor_name,
    photo_count = excluded.photo_count,
    photo_urls = excluded.photo_urls,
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

revoke all on function public.upsert_daily_report_details(text,date,text,text,jsonb,jsonb,integer,text[]) from public;
grant execute on function public.upsert_daily_report_details(text,date,text,text,jsonb,jsonb,integer,text[]) to anon, authenticated;

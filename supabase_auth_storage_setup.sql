-- ZENGIN IZOLASYON TEST: kimlik dogrulama, yonetici yetkisi ve rapor fotograf deposu
-- Yonetici e-posta: ofisteknik@gmail.com degil; dogru adres asagidaki allowlist'tir.
create or replace function public.is_zengin_admin()
returns boolean
language sql stable
as $$
  select lower(coalesce(auth.jwt()->>'email','')) = 'ofisteknik94@gmail.com';
$$;

-- Master listeler: herkes okuyabilir, yalniz yonetici degistirebilir.
do $$ declare t text; begin
 foreach t in array array['icmal_sites','icmal_supervisors','icmal_material_master','icmal_units'] loop
   execute format('alter table public.%I enable row level security',t);
   execute format('drop policy if exists "test public edit sites" on public.%I',t);
   execute format('drop policy if exists "test public edit supervisors" on public.%I',t);
   execute format('drop policy if exists "test public edit materials" on public.%I',t);
   execute format('drop policy if exists "test public edit units" on public.%I',t);
 end loop;
end $$;

drop policy if exists "test access sites" on public.icmal_sites;
drop policy if exists "test access supervisors" on public.icmal_supervisors;
drop policy if exists "test access materials" on public.icmal_material_master;
drop policy if exists "test access units" on public.icmal_units;
drop policy if exists "admin manage sites" on public.icmal_sites;
drop policy if exists "admin manage supervisors" on public.icmal_supervisors;
drop policy if exists "admin manage materials" on public.icmal_material_master;
drop policy if exists "admin manage units" on public.icmal_units;

create policy "authenticated read sites" on public.icmal_sites for select to authenticated using (true);
create policy "admin manage sites" on public.icmal_sites for all to authenticated using (public.is_zengin_admin()) with check (public.is_zengin_admin());
create policy "authenticated read supervisors" on public.icmal_supervisors for select to authenticated using (true);
create policy "admin manage supervisors" on public.icmal_supervisors for all to authenticated using (public.is_zengin_admin()) with check (public.is_zengin_admin());
create policy "authenticated read materials" on public.icmal_material_master for select to authenticated using (true);
create policy "admin manage materials" on public.icmal_material_master for all to authenticated using (public.is_zengin_admin()) with check (public.is_zengin_admin());
create policy "authenticated read units" on public.icmal_units for select to authenticated using (true);
create policy "admin manage units" on public.icmal_units for all to authenticated using (public.is_zengin_admin()) with check (public.is_zengin_admin());

revoke all on public.icmal_sites, public.icmal_supervisors, public.icmal_material_master, public.icmal_units from anon;
grant select on public.icmal_sites, public.icmal_supervisors, public.icmal_material_master, public.icmal_units to authenticated;
grant insert, update, delete on public.icmal_sites, public.icmal_supervisors, public.icmal_material_master, public.icmal_units to authenticated;

-- Aylik icmal yalniz yoneticiye acik.
drop policy if exists "test read icmal reports" on public.icmal_reports;
drop policy if exists "test read icmal personnel" on public.icmal_report_personnel;
drop policy if exists "test read icmal materials" on public.icmal_report_materials;
drop policy if exists "admin read icmal reports" on public.icmal_reports;
drop policy if exists "admin read icmal personnel" on public.icmal_report_personnel;
drop policy if exists "admin read icmal materials" on public.icmal_report_materials;
create policy "admin read icmal reports" on public.icmal_reports for select to authenticated using (public.is_zengin_admin());
create policy "admin read icmal personnel" on public.icmal_report_personnel for select to authenticated using (public.is_zengin_admin());
create policy "admin read icmal materials" on public.icmal_report_materials for select to authenticated using (public.is_zengin_admin());
revoke all on public.icmal_reports, public.icmal_report_personnel, public.icmal_report_materials from anon, authenticated;
grant select, update, delete on public.icmal_reports, public.icmal_report_personnel, public.icmal_report_materials to authenticated;

-- Fotograflar Supabase Storage'da tutulur; yonetici goruntuler, giris yapmis kullanici yukleyebilir.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values ('report-photos','report-photos',false,10485760,array['image/jpeg','image/png','image/webp'])
on conflict(id) do update set public=false,file_size_limit=10485760,allowed_mime_types=array['image/jpeg','image/png','image/webp'];

drop policy if exists "authenticated upload report photos" on storage.objects;
drop policy if exists "admin read report photos" on storage.objects;
drop policy if exists "admin delete report photos" on storage.objects;
create policy "authenticated upload report photos" on storage.objects
for insert to authenticated with check (bucket_id='report-photos' and (storage.foldername(name))[1]=auth.uid()::text);
create policy "admin read report photos" on storage.objects
for select to authenticated using (bucket_id='report-photos' and public.is_zengin_admin());
create policy "admin delete report photos" on storage.objects
for delete to authenticated using (bucket_id='report-photos' and public.is_zengin_admin());

-- Rapor kayitlarina fotograf yollarini bagla.
alter table public.icmal_reports add column if not exists photo_paths text[] not null default '{}';
alter table public.icmal_reports add column if not exists created_by uuid references auth.users(id);

-- Eski anonim RPC cagrisini kapat; rapor kaydi artik oturum acmis kullanici gerektirir.
revoke execute on function public.upsert_daily_report_details(text,date,text,text,jsonb,jsonb,integer) from anon, public;
grant execute on function public.upsert_daily_report_details(text,date,text,text,jsonb,jsonb,integer) to authenticated;

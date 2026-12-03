-- Run ONCE in Supabase: SQL Editor > New query > paste ALL > Run. (Safe to run again.)
-- Shared model: ANYONE who opens the site can see the printed-certificate history and the templates
-- and can make certificates. Only the ADMIN (signed in) can add/delete templates and delete history.

-- 1) CHANGE THIS to your admin e-mail:
create table if not exists public.ices_admins (email text primary key);
insert into public.ices_admins (email) values ('YOUR-ADMIN-EMAIL@example.com') on conflict do nothing;
alter table public.ices_admins enable row level security;

create or replace function public.is_admin() returns boolean
language sql security definer set search_path = public stable as
$$ select exists (select 1 from public.ices_admins a where lower(a.email) = lower(coalesce(auth.jwt() ->> 'email', ''))) $$;
revoke all on function public.is_admin() from public;
grant execute on function public.is_admin() to anon, authenticated;

-- 2) Templates (rename a wrongly shaped old table instead of deleting it)
do $$ begin
  if to_regclass('public.ices_templates') is not null and not exists (
     select 1 from information_schema.columns where table_schema='public' and table_name='ices_templates' and column_name='docx_b64')
  then alter table public.ices_templates rename to ices_templates_old_backup; end if;
end $$;
create table if not exists public.ices_templates (
  id text primary key, name text not null, phs jsonb not null default '[]'::jsonb, size integer,
  docx_b64 text not null, pdf_b64 text,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now());
alter table public.ices_templates enable row level security;
drop policy if exists ices_templates_admin on public.ices_templates;
drop policy if exists ices_templates_read  on public.ices_templates;
drop policy if exists ices_templates_write on public.ices_templates;
create policy ices_templates_read  on public.ices_templates for select to anon, authenticated using (true);
create policy ices_templates_write on public.ices_templates for all    to authenticated using (public.is_admin()) with check (public.is_admin());

-- 3) History of printed certificates (small text only; no PDFs or Word files are ever stored)
create table if not exists public.ices_history (
  id text primary key, created_at timestamptz not null default now(), rec jsonb not null);
alter table public.ices_history enable row level security;
drop policy if exists ices_history_read   on public.ices_history;
drop policy if exists ices_history_insert on public.ices_history;
drop policy if exists ices_history_admin  on public.ices_history;
create policy ices_history_read   on public.ices_history for select to anon, authenticated using (true);
create policy ices_history_insert on public.ices_history for insert to anon, authenticated with check (true);
create policy ices_history_admin  on public.ices_history for all    to authenticated using (public.is_admin()) with check (public.is_admin());

-- 4) Shared settings (admin writes, everyone reads)
create table if not exists public.ices_settings (
  key text primary key, value text not null default '', updated_at timestamptz not null default now());
alter table public.ices_settings enable row level security;
drop policy if exists ices_settings_read  on public.ices_settings;
drop policy if exists ices_settings_write on public.ices_settings;
create policy ices_settings_read  on public.ices_settings for select to anon, authenticated using (key <> 'skey');
create policy ices_settings_write on public.ices_settings for all    to authenticated using (public.is_admin()) with check (public.is_admin());

-- 5) Permissions
grant usage on schema public to anon, authenticated;
grant select on public.ices_templates, public.ices_history, public.ices_settings to anon;
grant insert on public.ices_history to anon;
grant select, insert, update, delete on public.ices_templates, public.ices_history, public.ices_settings to authenticated;

notify pgrst, 'reload schema';
select 'ok' as status, (select count(*) from public.ices_admins) as admins;

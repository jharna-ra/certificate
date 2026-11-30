-- ICES shared certificate list: run ONCE in Supabase > SQL Editor.
-- 1) Replace REPLACE_WITH_ADMIN_EMAIL below (twice) with the admin e-mail you use in QR & Settings.
-- 2) Press Run.
-- Stores only small text records. No certificate files are stored.

alter table public.certificates add column if not exists hidden boolean not null default false;
alter table public.certificates add column if not exists layout_id text;

-- Blank certificate designs (no personal data). Everyone may read, only the admin may write.
create table if not exists public.template_layouts (
  id text primary key,
  name text not null,
  pdf_b64 text not null,
  marks jsonb not null,
  created_at timestamptz not null default now()
);
alter table public.template_layouts enable row level security;
drop policy if exists layouts_read on public.template_layouts;
create policy layouts_read on public.template_layouts for select to anon, authenticated using (true);
drop policy if exists layouts_admin on public.template_layouts;
create policy layouts_admin on public.template_layouts for all to authenticated
  using ((auth.jwt() ->> 'email') = 'REPLACE_WITH_ADMIN_EMAIL')
  with check ((auth.jwt() ->> 'email') = 'REPLACE_WITH_ADMIN_EMAIL');
grant select on public.template_layouts to anon;
grant select, insert, update, delete on public.template_layouts to authenticated;

-- Public search. Without a search text only the newest 25 are shown; searches need 3+ letters.
create or replace function public.list_certificates(p_q text default '', p_limit int default 25, p_offset int default 0)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  q text := trim(coalesce(p_q, ''));
  pat text;
  lim int := least(greatest(coalesce(p_limit, 25), 1), 25);
  off int := greatest(coalesce(p_offset, 0), 0);
  total bigint;
  rows jsonb;
begin
  if length(q) < 3 then
    q := ''; off := 0;
  end if;
  pat := '%' || replace(replace(replace(q, '\', '\\'), '%', '\%'), '_', '\_') || '%';
  select count(*) into total from certificates c
    where not c.hidden and (q = '' or c.name ilike pat or c.certificate_no ilike pat);
  select coalesce(jsonb_agg(t), '[]'::jsonb) into rows from (
    select c.token, c.certificate_no, c.name, c.created_at, c.revoked, c.layout_id, c.data
    from certificates c
    where not c.hidden and (q = '' or c.name ilike pat or c.certificate_no ilike pat)
    order by c.created_at desc
    limit lim offset off
  ) t;
  return jsonb_build_object('total', total, 'rows', rows);
end;
$$;
revoke all on function public.list_certificates(text, int, int) from public;
grant execute on function public.list_certificates(text, int, int) to anon, authenticated;

-- ICES shared data WITHOUT any login. Run ONCE in Supabase > SQL Editor, then press Run.
-- Everyone who opens the website can READ and ADD templates, PDF layouts, history and certificates.
-- Nobody can edit or delete through the website: to delete rows, use Supabase > Table Editor.
-- Only small text/design data is stored. No certificate files.

create table if not exists public.shared_templates (
  id text primary key,
  name text not null check (char_length(name) <= 120),
  size int not null,
  phs jsonb not null,
  docx_b64 text not null check (char_length(docx_b64) <= 12000000),
  created_at timestamptz not null default now()
);
create table if not exists public.shared_layouts (
  id bigint generated always as identity primary key,
  template_id text not null check (char_length(template_id) <= 80),
  pdf_b64 text not null check (char_length(pdf_b64) <= 6000000),
  marks jsonb not null,
  created_at timestamptz not null default now()
);
create table if not exists public.shared_history (
  id text primary key check (char_length(id) <= 120),
  template_id text,
  template_name text,
  excel_name text,
  total int, ok int, failed int,
  format text,
  rows jsonb not null,
  created_at timestamptz not null default now()
);
create table if not exists public.shared_certs (
  id bigint generated always as identity primary key,
  certificate_no text not null check (char_length(certificate_no) <= 80),
  name text not null check (char_length(name) <= 200),
  data jsonb not null,
  template_id text,
  batch_id text,
  created_at timestamptz not null default now()
);
create index if not exists shared_certs_no_idx on public.shared_certs (certificate_no);
create index if not exists shared_layouts_tpl_idx on public.shared_layouts (template_id, created_at desc);

alter table public.shared_templates enable row level security;
alter table public.shared_layouts   enable row level security;
alter table public.shared_history   enable row level security;
alter table public.shared_certs     enable row level security;

do $$
declare t text;
begin
  foreach t in array array['shared_templates','shared_layouts','shared_history','shared_certs'] loop
    execute format('drop policy if exists %I on public.%I', t || '_read', t);
    execute format('drop policy if exists %I on public.%I', t || '_add', t);
    execute format('create policy %I on public.%I for select to anon, authenticated using (true)', t || '_read', t);
    execute format('create policy %I on public.%I for insert to anon, authenticated with check (true)', t || '_add', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('grant select, insert on public.%I to anon, authenticated', t);
  end loop;
end $$;
grant usage, select on all sequences in schema public to anon, authenticated;

-- Template list without the big file (with the time of its newest PDF layout).
create or replace function public.list_templates() returns jsonb
language sql security definer set search_path = public as $$
  select coalesce(jsonb_agg(x order by x.created_at), '[]'::jsonb) from (
    select t.id, t.name, t.size, t.phs, t.created_at,
           (select max(l.created_at) from shared_layouts l where l.template_id = t.id) as layout_at
    from shared_templates t
  ) x;
$$;

-- History list without the student rows.
create or replace function public.list_history(p_limit int default 100) returns jsonb
language sql security definer set search_path = public as $$
  select coalesce(jsonb_agg(x), '[]'::jsonb) from (
    select id, created_at, template_id, template_name, excel_name, total, ok, failed, format
    from shared_history order by created_at desc limit least(greatest(coalesce(p_limit,100),1),200)
  ) x;
$$;

-- Public certificate search. Without search text only the newest 25 show; a search needs 3+ letters.
create or replace function public.list_certificates(p_q text default '', p_limit int default 25, p_offset int default 0)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  q text := trim(coalesce(p_q, ''));
  pat text;
  lim int := least(greatest(coalesce(p_limit, 25), 1), 25);
  off int := greatest(coalesce(p_offset, 0), 0);
  total bigint; rows jsonb;
begin
  if length(q) < 3 then q := ''; off := 0; end if;
  pat := '%' || replace(replace(replace(q, '\', '\\'), '%', '\%'), '_', '\_') || '%';
  with latest as (
    select distinct on (c.certificate_no) c.certificate_no, c.name, c.data, c.template_id, c.created_at
    from shared_certs c
    where (q = '' or c.name ilike pat or c.certificate_no ilike pat)
    order by c.certificate_no, c.created_at desc
  )
  select count(*) into total from latest;
  with latest as (
    select distinct on (c.certificate_no) c.certificate_no, c.name, c.data, c.template_id, c.created_at
    from shared_certs c
    where (q = '' or c.name ilike pat or c.certificate_no ilike pat)
    order by c.certificate_no, c.created_at desc
  )
  select coalesce(jsonb_agg(t), '[]'::jsonb) into rows from (
    select * from latest order by created_at desc limit lim offset off
  ) t;
  return jsonb_build_object('total', total, 'rows', rows);
end $$;

revoke all on function public.list_templates() from public;
revoke all on function public.list_history(int) from public;
revoke all on function public.list_certificates(text, int, int) from public;
grant execute on function public.list_templates() to anon, authenticated;
grant execute on function public.list_history(int) to anon, authenticated;
grant execute on function public.list_certificates(text, int, int) to anon, authenticated;

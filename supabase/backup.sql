-- Wekelijkse reservekopie van alle gezinsgegevens (tabel docs), 8 weken bewaard.
-- Enkel de server kan erbij: RLS aan zonder policies, geen rechten voor de app.
-- De kopie staat in hetzelfde Supabase-project: ze beschermt tegen vergissingen (iets gewist of overschreven),
-- niet tegen het verlies van het project zelf.
create table if not exists public.docs_backup (
  snap date not null,
  col text not null,
  id text not null,
  data jsonb,
  updated_at timestamptz,
  primary key (snap, col, id)
);
alter table public.docs_backup enable row level security;
revoke all on public.docs_backup from anon, authenticated;

create or replace function public.docs_snapshot() returns integer
language plpgsql security definer set search_path = public as $$
declare n integer;
begin
  insert into docs_backup (snap, col, id, data, updated_at)
    select current_date, col, id, data, updated_at from docs where col not like 'test~%'
  on conflict (snap, col, id) do update set data = excluded.data, updated_at = excluded.updated_at;
  get diagnostics n = row_count;
  delete from docs_backup where snap < current_date - 56;
  return n;
end $$;
revoke execute on function public.docs_snapshot() from public, anon, authenticated;

-- Iets terugzetten (voorbeeld: één document uit de kopie van een bepaalde zondag):
--   insert into docs (col, id, data) select col, id, data from docs_backup where snap = '2027-01-03' and col = 'events' and id = '...'
--   on conflict (col, id) do update set data = excluded.data, updated_at = now();

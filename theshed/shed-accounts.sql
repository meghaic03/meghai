-- The Shed accounts: run once in Supabase > SQL Editor.
-- Login is email + password; emails (confirm, reset) need custom SMTP. See Authentication settings.
create table public.shed_items (
  user_id    uuid not null default auth.uid() references auth.users (id) on delete cascade,
  item_id    text not null check (item_id ~ '^[A-Za-z0-9_-]{11}$'),
  data       jsonb not null check (pg_column_size(data) < 200000),
  primary key (user_id, item_id)
);
alter table public.shed_items enable row level security;
create policy "own items" on public.shed_items for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
grant select, insert, update, delete on public.shed_items to authenticated;

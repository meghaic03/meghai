-- The Shed message form: run once in Supabase > SQL Editor.
-- Visitors can only call send_shed_message(); nobody can read messages through the API.
create table public.shed_messages (
  id         bigint generated always as identity primary key,
  created_at timestamptz not null default now(),
  message    text not null check (char_length(message) between 1 and 4000),
  sender     text not null
);
alter table public.shed_messages enable row level security;
revoke all on public.shed_messages from anon, authenticated;
create index on public.shed_messages (sender, created_at);
create index on public.shed_messages (created_at);

create function public.send_shed_message(body text, website text default '')
returns void language plpgsql security definer set search_path = '' as $$
declare
  h   json := nullif(current_setting('request.headers', true), '')::json;
  who text := md5(coalesce(h->>'cf-connecting-ip', split_part(h->>'x-forwarded-for', ',', 1), 'unknown'));
begin
  if website <> '' then return; end if; -- hidden field that only bots fill in
  if (select count(*) from public.shed_messages where sender = who and created_at > now() - interval '1 hour') >= 5
     or (select count(*) from public.shed_messages where created_at > now() - interval '1 day') >= 500 then
    raise exception 'Too many messages' using errcode = 'P0001';
  end if;
  insert into public.shed_messages (message, sender) values (btrim(body), who);
end $$;
revoke all on function public.send_shed_message(text, text) from public;
grant execute on function public.send_shed_message(text, text) to anon, authenticated;

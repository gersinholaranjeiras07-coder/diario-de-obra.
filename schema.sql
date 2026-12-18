-- Diário de obra Artech: tabelas, regras de segurança e tempo real.
-- Cole este arquivo inteiro no Supabase em SQL Editor > New query e clique em Run.

-- 1) Perfis (nome e papel de cada pessoa que tem login)
create table if not exists public.perfis (
  id uuid primary key references auth.users on delete cascade,
  nome text not null default '',
  papel text not null default 'engenheiro' check (papel in ('admin', 'engenheiro'))
);
alter table public.perfis enable row level security;

create or replace function public.eh_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.perfis where id = auth.uid() and papel = 'admin')
$$;

drop policy if exists perfis_ler on public.perfis;
create policy perfis_ler on public.perfis for select to authenticated using (true);
drop policy if exists perfis_admin on public.perfis;
create policy perfis_admin on public.perfis for all to authenticated
  using (public.eh_admin()) with check (public.eh_admin());

-- Cria o perfil automaticamente quando um usuário é criado
create or replace function public.novo_usuario() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.perfis (id, nome)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'nome', split_part(new.email, '@', 1)));
  return new;
end $$;
drop trigger if exists ao_criar_usuario on auth.users;
create trigger ao_criar_usuario after insert on auth.users
  for each row execute function public.novo_usuario();

-- Cria o perfil de quem já existe
insert into public.perfis (id, nome)
select id, split_part(email, '@', 1) from auth.users
on conflict (id) do nothing;

-- 2) Obras: todos leem, só o administrador cadastra e altera
create table if not exists public.obras (
  id text primary key,
  dados jsonb not null default '{}'::jsonb,
  criado_em timestamptz not null default now()
);
alter table public.obras enable row level security;
drop policy if exists obras_ler on public.obras;
create policy obras_ler on public.obras for select to authenticated using (true);
drop policy if exists obras_admin on public.obras;
create policy obras_admin on public.obras for all to authenticated
  using (public.eh_admin()) with check (public.eh_admin());

-- 3) Diários (RDO): todos leem, cada engenheiro grava só os seus, o administrador grava todos
create table if not exists public.rdos (
  id text primary key,
  obra_id text not null references public.obras (id) on delete cascade,
  data date not null,
  autor_id uuid not null default auth.uid() references auth.users,
  status text not null default 'rascunho' check (status in ('rascunho', 'finalizado')),
  dados jsonb not null default '{}'::jsonb,
  atualizado_em timestamptz not null default now(),
  atualizado_por uuid default auth.uid()
);
create index if not exists rdos_obra_data on public.rdos (obra_id, data);
alter table public.rdos enable row level security;

drop policy if exists rdos_ler on public.rdos;
create policy rdos_ler on public.rdos for select to authenticated using (true);
drop policy if exists rdos_inserir on public.rdos;
create policy rdos_inserir on public.rdos for insert to authenticated
  with check (autor_id = auth.uid() or public.eh_admin());
drop policy if exists rdos_editar on public.rdos;
create policy rdos_editar on public.rdos for update to authenticated
  using (autor_id = auth.uid() or public.eh_admin())
  with check (autor_id = auth.uid() or public.eh_admin());
drop policy if exists rdos_apagar on public.rdos;
create policy rdos_apagar on public.rdos for delete to authenticated using (public.eh_admin());

-- 4) Atualização ao vivo na tela de todo mundo
do $$ begin
  begin alter publication supabase_realtime add table public.obras; exception when duplicate_object then null; end;
  begin alter publication supabase_realtime add table public.rdos; exception when duplicate_object then null; end;
end $$;

-- 5) Fotos
insert into storage.buckets (id, name, public)
values ('fotos', 'fotos', false)
on conflict (id) do nothing;

drop policy if exists fotos_ler on storage.objects;
create policy fotos_ler on storage.objects for select to authenticated
  using (bucket_id = 'fotos');

drop policy if exists fotos_enviar on storage.objects;
create policy fotos_enviar on storage.objects for insert to authenticated
  with check (bucket_id = 'fotos');

drop policy if exists fotos_apagar on storage.objects;
create policy fotos_apagar on storage.objects for delete to authenticated
  using (bucket_id = 'fotos' and (owner_id = (select auth.uid())::text or public.eh_admin()));

-- 6) Depois de criar o seu usuário, torne-se administrador (troque o e-mail):
-- update public.perfis set papel = 'admin' where id = (select id from auth.users where email = 'seu@email.com');

-- BIBLIOTECA DIGITAL - ESCOLA RAIMUNDO LUSTOSA NOGUEIRA
-- Execute TODO este script no SQL Editor do projeto Supabase.
-- As políticas abaixo protegem os dados no banco; não use service_role no navegador.

create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default 'Usuário',
  role text not null default 'student' check (role in ('student','admin')),
  created_at timestamptz not null default now()
);

create table if not exists public.books (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  author text not null,
  category text not null,
  publication_year integer,
  total_copies integer not null default 1 check (total_copies > 0),
  description text,
  created_at timestamptz not null default now()
);

create table if not exists public.loans (
  id uuid primary key default gen_random_uuid(),
  book_id uuid not null references public.books(id) on delete restrict,
  student_id uuid not null references public.profiles(id) on delete restrict,
  status text not null default 'pending' check (status in ('pending','approved','returned','rejected')),
  requested_at timestamptz not null default now(),
  due_date date not null default (current_date + 7),
  updated_at timestamptz not null default now()
);

-- Cria automaticamente o perfil do usuário após cadastro. O papel inicial é sempre student.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public
as $$
begin
  insert into public.profiles (id, full_name, role)
  values (new.id, coalesce(new.raw_user_meta_data->>'full_name', 'Aluno'), 'student')
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute procedure public.handle_new_user();

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public
as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'admin');
$$;

alter table public.profiles enable row level security;
alter table public.books enable row level security;
alter table public.loans enable row level security;

drop policy if exists "profile read self or admin" on public.profiles;
create policy "profile read self or admin" on public.profiles
for select to authenticated using (id = auth.uid() or public.is_admin());

drop policy if exists "profile update self" on public.profiles;
create policy "profile update self" on public.profiles
for update to authenticated using (id = auth.uid()) with check (id = auth.uid() and role = 'student');

drop policy if exists "authenticated read books" on public.books;
create policy "authenticated read books" on public.books
for select to authenticated using (true);

drop policy if exists "admin insert books" on public.books;
create policy "admin insert books" on public.books
for insert to authenticated with check (public.is_admin());

drop policy if exists "admin update books" on public.books;
create policy "admin update books" on public.books
for update to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "admin delete books" on public.books;
create policy "admin delete books" on public.books
for delete to authenticated using (public.is_admin());

drop policy if exists "student read own loans or admin all" on public.loans;
create policy "student read own loans or admin all" on public.loans
for select to authenticated using (student_id = auth.uid() or public.is_admin());

drop policy if exists "student request own loan" on public.loans;
create policy "student request own loan" on public.loans
for insert to authenticated with check (
  student_id = auth.uid() and status = 'pending'
);

drop policy if exists "admin update loans" on public.loans;
create policy "admin update loans" on public.loans
for update to authenticated using (public.is_admin()) with check (public.is_admin());

-- Impede mais de uma solicitação/empréstimo pendente ou aprovado do mesmo livro pelo mesmo aluno.
create unique index if not exists one_open_loan_per_student_book
on public.loans (student_id, book_id)
where status in ('pending','approved');

-- Índices para consultas frequentes.
create index if not exists loans_student_id_idx on public.loans(student_id);
create index if not exists loans_book_id_idx on public.loans(book_id);
create index if not exists books_title_idx on public.books(title);


-- Retorna apenas a contagem de exemplares em solicitações/empréstimos ativos.
-- SECURITY DEFINER permite agregar empréstimos de todos os alunos sem expor
-- a identidade nem os registros individuais de outros estudantes.
create or replace function public.get_book_availability()
returns table (book_id uuid, active_loans bigint)
language sql
stable
security definer
set search_path = public
as $$
  select l.book_id, count(*)::bigint
  from public.loans l
  where l.status in ('pending','approved')
  group by l.book_id;
$$;

revoke all on function public.get_book_availability() from public;
grant execute on function public.get_book_availability() to authenticated;

-- Dados de demonstração: execute uma única vez, se desejar.
insert into public.books (title, author, category, publication_year, total_copies, description)
select * from (values
 ('O Pequeno Príncipe','Antoine de Saint-Exupéry','Literatura',1943,3,'Uma história sobre amizade, afeto e descobertas.'),
 ('Dom Casmurro','Machado de Assis','Literatura brasileira',1899,2,'Clássico da literatura brasileira.'),
 ('Quarto de Despejo','Carolina Maria de Jesus','Literatura brasileira',1960,2,'Relato marcante sobre desigualdade social.'),
 ('O Mundo de Sofia','Jostein Gaarder','Filosofia',1991,2,'Uma introdução à história da filosofia.'),
 ('Uma Breve História do Tempo','Stephen Hawking','Ciências',1988,1,'Uma viagem por questões fundamentais do universo.'),
 ('Algoritmos: Lógica para Desenvolvimento de Programação','José Augusto N. G. Manzano','Tecnologia',2019,2,'Conceitos introdutórios de lógica e algoritmos.')
) as v(title,author,category,publication_year,total_copies,description)
where not exists (select 1 from public.books);

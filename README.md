# Biblioteca Digital Online — Escola Raimundo Lustosa Nogueira

Aplicação web para a biblioteca escolar com autenticação, catálogo compartilhado, solicitações de empréstimo e painel administrativo. Feita com HTML, CSS, JavaScript e Supabase.

## O que está incluído
- Cadastro e login de usuários (novas contas recebem papel de aluno).
- Catálogo online com pesquisa.
- Solicitação de empréstimo pelo aluno.
- Consulta do histórico e situação das próprias solicitações.
- Painel administrativo para cadastrar/editar/excluir livros, aprovar/recusar solicitações e registrar devoluções.
- Banco de dados PostgreSQL no Supabase e políticas de segurança (RLS).

## 1. Criar o banco de dados
1. Acesse https://supabase.com e crie uma conta/projeto.
2. Escolha uma senha forte para o banco e guarde-a em local seguro.
3. No painel do projeto, abra **SQL Editor** > **New query**.
4. Copie todo o conteúdo de `supabase/schema.sql`, cole no editor e clique em **Run**.
5. Aguarde a confirmação de execução. O script cria tabelas, perfil automático, regras de acesso e uma função segura que calcula a disponibilidade total sem revelar empréstimos de outros alunos, além de livros de demonstração.

## 2. Configurar a aplicação
1. No Supabase, abra **Project Settings** > **API** (em algumas versões, **Data API**).
2. Copie a **Project URL** e a chave pública **anon / publishable**.
3. Abra `js/config.js`.
4. Substitua os dois textos `COLE_AQUI...` pelos valores do seu projeto:
   - `SUPABASE_URL`: URL do projeto.
   - `SUPABASE_ANON_KEY`: chave pública anon/publishable.
5. Não coloque a chave `service_role` ou `secret` no JavaScript, no GitHub ou em qualquer arquivo público.

## 3. Criar o primeiro administrador
1. Na aplicação, crie uma conta normalmente usando o formulário **Criar cadastro**.
2. Confirme o e-mail, se a confirmação estiver ativada, e entre na aplicação pelo menos uma vez.
3. No Supabase, abra **SQL Editor** e execute o comando abaixo, substituindo pelo e-mail real usado no cadastro:

```sql
update public.profiles
set role = 'admin'
where id = (
  select id from auth.users
  where lower(email) = lower('COLOQUE_AQUI_O_EMAIL_DO_RESPONSAVEL')
);
```

4. Saia e entre novamente. A aba **Administração** aparecerá para essa conta.
5. Faça isso somente para o responsável autorizado pela biblioteca. Os demais cadastros permanecem como alunos.

## 4. Publicar gratuitamente no GitHub Pages
1. Crie uma conta em https://github.com.
2. Crie um repositório novo, por exemplo `biblioteca-digital-rln`.
3. Envie os arquivos e pastas deste pacote mantendo a estrutura:
   - `index.html`
   - `style.css`
   - `js/config.js`
   - `js/app.js`
4. No repositório, vá em **Settings** > **Pages**.
5. Em **Build and deployment**, escolha **Deploy from a branch**.
6. Selecione a branch `main` e a pasta `/ (root)`; clique em **Save**.
7. Aguarde a publicação. O GitHub exibirá um endereço parecido com `https://SEU-USUARIO.github.io/biblioteca-digital-rln/`.
8. Compartilhe esse endereço ou gere um QR Code para ele.

O GitHub Pages hospeda arquivos estáticos. O Supabase fornece autenticação e banco de dados online.

## 5. Configurar URLs de autenticação no Supabase
No painel Supabase, abra **Authentication** > **URL Configuration**:
- **Site URL**: informe o endereço público publicado no GitHub Pages.
- **Redirect URLs**: adicione o mesmo endereço (incluindo o caminho do projeto e `/**`, se o painel aceitar curingas).
Depois, teste cadastro, confirmação de e-mail e login.

## Como o sistema funciona
- Aluno: cria a conta, entra, consulta livros, solicita empréstimo e acompanha o status.
- Administrador: gerencia livros e analisa solicitações; ao aprovar, o livro passa a contar como emprestado; ao registrar devolução, volta a ficar disponível.
- Os dados são compartilhados porque todos os usuários conectam ao mesmo projeto Supabase.

## Antes de usar oficialmente
Este pacote é uma base funcional para demonstração e implantação inicial. Antes de operar a biblioteca real:
- Teste com contas fictícias de aluno e administrador.
- Confirme as regras de acesso com o responsável técnico da escola.
- Use e-mails institucionais, se disponíveis.
- Defina quem pode criar contas e como serão encerradas contas de ex-alunos.
- Configure políticas de backup e revise a política de privacidade.
- Não cadastre dados pessoais desnecessários de estudantes. Para menores, siga as orientações da escola e da legislação de proteção de dados.
- A aplicação não envia e-mails de aviso de vencimento nem faz reserva automática de exemplar; essas funções podem ser adicionadas em uma próxima versão.

## Solução de problemas
- **"Configure a URL..."**: confira `js/config.js` e salve os valores corretos.
- **Perfil não encontrado**: execute novamente a parte de criação do trigger do `schema.sql`; confira se o usuário foi criado após o trigger.
- **Cadastro sem login**: confirme o e-mail e revise Authentication > URL Configuration.
- **Não aparece Administração**: execute o comando de promoção de administrador e saia/entre novamente.
- **Não carrega o catálogo**: verifique se o script SQL foi executado e se o usuário está autenticado.

## Tecnologias
HTML5, CSS3, JavaScript, Supabase Auth, PostgreSQL e Row Level Security (RLS).

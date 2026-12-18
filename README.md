# Diário de obra Artech

Site de diário de obra (RDO) para os engenheiros da Artech lançarem o dia e a empresa acompanhar as obras.
Roda no GitHub Pages. Os dados e o login ficam no Supabase.

Cada engenheiro tem e-mail e senha próprios. Ele lê todos os diários, mas só edita os que ele mesmo lançou.
O administrador cadastra as obras e pode editar qualquer diário. Essa regra é garantida pelo banco de dados.

## Passo a passo

### 1. Criar o banco no Supabase
1. Crie uma conta em https://supabase.com e um projeto novo (guarde a senha do banco).
2. Abra **SQL Editor > New query**, cole o conteúdo de `schema.sql` e clique em **Run**.
   (Quem já rodou uma versão anterior só precisa rodar o `fotos.sql`, que cria o local das fotos.)

### 2. Criar os usuários
1. Em **Authentication > Users > Add user > Create new user**, informe e-mail e senha de cada engenheiro
   e marque **Auto Confirm User**.
2. Torne o seu usuário administrador. No **SQL Editor**, rode (trocando o e-mail):
   `update public.perfis set papel = 'admin' where id = (select id from auth.users where email = 'seu@email.com');`
3. Para o nome aparecer certo nos diários, abra **Table Editor > perfis** e ajuste a coluna `nome` de cada pessoa.
4. Para redefinir uma senha esquecida: **Authentication > Users**, no menu da pessoa.

### 3. Ligar o site ao Supabase
1. Em **Project Settings > API**, copie a **Project URL** e a chave **anon public**.
2. Cole os dois valores em `config.js`.

### 4. Publicar no GitHub
1. Crie o repositório (por exemplo `diario-de-obra`) e envie todos os arquivos desta pasta.
2. No repositório, abra **Settings > Pages**, escolha **Deploy from a branch**, branch `main`, pasta `/ (root)`.
3. Em alguns minutos o endereço aparece nessa mesma tela.

### 5. Usar
Entre com o e-mail e a senha, cadastre as obras (só o administrador) e peça aos engenheiros para lançarem o diário.

## Segurança
- A chave `anon` é pública por natureza. Quem protege os dados são o login e as regras do `schema.sql`.
  Nunca coloque no site a chave `service_role`.
- Em repositório público, o código fica visível para todos, mas os dados não. Para esconder também o código,
  use repositório privado (o GitHub Pages em repositório privado exige plano pago do GitHub).
- Para impedir que estranhos criem conta, em **Authentication > Providers > Email** desligue **Allow new users to sign up**.

## Limites desta versão
- O ditado por voz usa o reconhecimento do navegador e funciona no Chrome e no Android.
- O PDF é feito pelo botão **Imprimir / salvar PDF** do próprio navegador, na tela do diário.
- Ainda não há o aviso automático de obra sem diário.

## Formato do diário
O diário segue o modelo de RDO da Artech: equipe de produção (Hidráulica, Dutos, Elétrica e Mecânica) com efetivo, faltas e total, equipe indireta, ferramental, descrição das atividades com fotos, comentários e assinaturas.
No cadastro da obra, preencha cliente, objeto do contrato, responsável Artech, responsável do cliente e o número do primeiro RDO no sistema (para continuar a numeração do papel).

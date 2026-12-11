# PERFUMÉDIA — app web para iPhone (sem Mac)

O GitHub compila o app Flutter sozinho e publica num site seu (GitHub Pages).
No iPhone você abre o site no Safari e adiciona à Tela de Início: ganha ícone, abre em tela cheia e não expira.
Você não precisa instalar Flutter nem Supabase CLI no computador.

Dados: Scento Perfume API (gratuita). Fotos: ainda não; o app desenha o frasco.

---

## Passo 1 — Supabase (uns 5 minutos)

1. Crie uma conta em **supabase.com** e clique em **New project**. Guarde a **senha do banco** que você escolher.
2. Anote três coisas:
   - **Project ref**: o código no endereço do projeto, `https://ESTE-CODIGO.supabase.co`
   - **Anon key**: *Project Settings → API Keys → anon public*
   - **Access token**: clique no seu avatar → *Account → Access Tokens → Generate new token*
3. Login por e-mail: em *Authentication → Sign In / Providers → Email*, deixe **Confirm email** ligado.
4. Depois que o app estiver publicado (Passo 3), em *Authentication → URL Configuration*:
   - **Site URL**: o endereço do app, ex. `https://SEU-USUARIO.github.io/perfumedia/`
   - **Redirect URLs**: adicione o mesmo endereço. Sem isso, os links de confirmação e de nova senha não voltam para o app.
5. Os e-mails grátis do Supabase têm limite baixo por hora. Para lançar de verdade, configure um SMTP próprio (Resend, Brevo etc.) em *Authentication → Emails → SMTP Settings*.

## Passo 2 — GitHub

1. Crie um repositório **público** chamado `perfumedia` (o GitHub Pages grátis exige público).
2. Envie todos os arquivos desta pasta para ele, inclusive a pasta `.github`.
   Pelo computador: *Add file → Upload files* e arraste o conteúdo da pasta. (Ou peça ao Claude para enviar por você.)
3. Em *Settings → Secrets and variables → Actions → New repository secret*, crie:

| Nome | Valor |
| --- | --- |
| `SUPABASE_URL` | `https://SEU-PROJECT-REF.supabase.co` |
| `SUPABASE_ANON_KEY` | a anon key |
| `SUPABASE_PROJECT_REF` | o project ref |
| `SUPABASE_ACCESS_TOKEN` | o access token |
| `SUPABASE_DB_PASSWORD` | a senha do banco |

4. Em *Settings → Pages → Build and deployment → Source*, escolha **GitHub Actions**.

## Passo 3 — Publicar

1. Aba **Actions** → **Banco e função (Supabase)** → *Run workflow*. Cria as tabelas e publica a função `scento`.
2. Aba **Actions** → **Publicar app web** → *Run workflow*. Leva uns 3 a 5 minutos.
3. O endereço aparece no fim da execução, algo como `https://SEU-USUARIO.github.io/perfumedia/`.

Depois disso, todo envio novo para a branch `main` republica o app sozinho.

## Passo 4 — No iPhone

Abra o endereço no **Safari** → botão **Compartilhar** → **Adicionar à Tela de Início**.

---

## Se algo der errado

- **Uma execução no Actions ficou vermelha:** abra a execução, copie o erro e mande para o Claude.
- **A busca não traz nada ou dá erro:** confira se a execução "Banco e função" passou.
- **O link do e-mail abre uma página de erro:** confira a Site URL e as Redirect URLs (Passo 1, item 4).
- **A pirâmide de notas vem vazia:** a Scento não documenta os nomes dos campos. Rode
  `curl "https://www.scento.com/api/perfume/v1/perfumes/aventus"` e mande o resultado para o Claude ajustar.

## Opcional — fotos dos usuários

Para a futura função "foto do meu frasco", rode uma vez o arquivo `supabase/fotos_storage.sql`
no *SQL Editor* do Supabase. Ele cria uma pasta privada em que cada usuário só vê as próprias fotos.

## Regras da fonte (Scento)

- Mostrar o crédito "Scento Perfume API, scento.com" com link (as telas já mostram).
- Não copiar o catálogo inteiro: cada perfume entra no seu banco só quando alguém o abre.
- Sem excesso de chamadas: a função espera 250 ms entre as chamadas e guarda as respostas por 7 dias.

## LGPD — o que já está no app

- Cadastro com aceite dos Termos de Uso e da Política de Privacidade, com a versão e a data gravadas no perfil.
- Se você mudar os textos (aumente `termsVersion` em `lib/core/legal_texts.dart`), todo mundo precisa aceitar de novo ao entrar.
- **Baixar meus dados**: em Conta, gera uma cópia em JSON (função `export_my_data`).
- **Excluir minha conta**: em Conta, apaga a conta, a coleção, as avaliações, as amizades e as fotos (função `delete-account`).
- Senhas: guardadas pelo Supabase Auth só como hash.

**Antes de lançar:** troque os campos entre colchetes nos textos (`[SEU NOME OU EMPRESA]`, `[E-MAIL DE CONTATO]`) e peça para um advogado revisar. Os textos são modelos.

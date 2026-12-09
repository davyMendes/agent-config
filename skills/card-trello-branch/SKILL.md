---
name: card-trello-branch
description: Cria um card no Trello com o resumo do branch atual (novidades, telas, correções), checklist de testes e imagens antes × depois das janelas WPF alteradas. Use quando o usuário pedir para criar, gerar ou publicar um card no Trello sobre um branch, PR, versão ou conjunto de alterações, ou pedir "card do branch", "card das mudanças", "põe no Trello", mesmo sem citar a skill. Não use para só ler ou mover cards existentes.
---

# Card do branch no Trello

Fluxo: coletar → perguntar destino → (telas) → rascunho para aprovação → publicar → conferir.
Responda em português. Nada vai ao Trello antes do ok do usuário no rascunho.

Preferências do usuário (fixas):
- **Destino:** perguntar sempre: quadro, lista e etiqueta. Sugira as últimas escolhas de `references/destinos.md`.
- **Posição:** fim da lista.
- **Membro:** sempre Davy Mendes (`davymendes2`).
- **Título:** `<Produto> v<versão> – <resumo curto>`, com no máximo ~90 caracteres. Sem versão no diff: `<Produto> – <resumo>`.
- **Links:** a primeira linha da descrição traz o link do branch no GitHub e o do PR aberto. Sem PR, vai só o branch.
- **Datas:** a data de início é a do primeiro commit do branch. Data de entrega só entra se o usuário informar.
- **Cliente:** perguntar sempre se o card é para um cliente específico. Se for, os dados vão nos campos personalizados do card (Empresa, Contato, Telefone, CNPJ) e o resto na seção "Cliente".
- **Texto:** para a equipe técnica. Termos do produto (F7, NFC-e, extrato) sim; nomes de classe ou arquivo não.
- **Fluxos para testar:** checklist do Trello **"Testar"**, um item por fluxo. Não entram na descrição.
- **Imagens:** só quando o branch alterou `.xaml` de janela ou controle; sem `.xaml`, o card sai só com texto.
- **Projetos:** qualquer repositório git. O render vale para apps WPF com a JRControlesPersonalizados.

## 1. Coletar (uma chamada Bash)

```bash
base="${BASE:-}"
if [ -z "$base" ]; then
  for c in "$(git symbolic-ref -q --short refs/remotes/origin/HEAD)" origin/master origin/main master main; do
    [ -n "$c" ] && git rev-parse -q --verify "$c^{commit}" >/dev/null && base="$c" && break
  done
fi
mb=$(git merge-base "$base" HEAD)
echo "repo: $(basename "$(git rev-parse --show-toplevel)") | branch: $(git branch --show-current) | base: $base | mb: $mb"
echo "--- status"; git status --short | head -20
echo "--- commits"; git log --no-merges --format='### %s%n%b' "$mb"..HEAD -- . ':!docs' | grep -v '^Co-Authored' | sed '/^$/d'
echo "--- arquivos"; git diff --stat=120 "$mb"..HEAD | tail -40
echo "--- xaml"; git diff --name-status "$mb"..HEAD -- '*.xaml'
echo "--- versao"; git diff "$mb"..HEAD -- '*AssemblyInfo.cs' '*Versao.txt' '*.csproj' | grep -E '^[+-].*(AssemblyVersion|Version>|^[+-][0-9]+\.[0-9]+)' || echo "(sem versão no diff)"
echo "--- inicio"; git log --reverse --format='%cs' "$mb"..HEAD | head -1
echo "--- links"; echo "branch: $(gh repo view --json url -q .url 2>/dev/null)/tree/$(git branch --show-current)"
gh pr view --json number,url,state -q '"pr: #\(.number) \(.state) \(.url)"' 2>/dev/null || echo "pr: (nenhum)"
```

- O resumo vem do diff `mb..HEAD`. Os corpos dos commits explicam o porquê; use-os.
- Ignore `docs/`, `.md` de plano e o commit de versão.
- Alterações não commitadas ficam fora do card. Se houver, avise.
- O produto e o arquivo de versão de cada repositório estão em `references/destinos.md`.
- Sem `gh` ou sem remoto no GitHub, monte o link do branch pela URL do `origin`; se não der, pergunte.

## 2. Perguntar destino e cliente (AskUserQuestion, antes do trabalho pesado)

Numa única chamada, faça quatro perguntas: quadro, lista, etiqueta e cliente. Nas três primeiras:
- a primeira opção é a última escolha registrada em `references/destinos.md`, marcada "(Recomendado)";
- as opções seguintes são alternativas conhecidas do mesmo arquivo;
- "Other" serve para o resto.

Na do cliente, as opções são "Não, uso geral" e "Sim, vou informar", pedindo em "Other" o nome e os dados que devem ir no card.

Se também houver telas, pergunte numa segunda chamada se quer as imagens e mostre a lista dos `.xaml` (a ferramenta aceita até quatro perguntas por chamada).

Tudo no Trello vai pelo Chrome (`references/trello-chrome.md`). O conector Trello fica desligado por decisão do usuário: não o use nem sugira religá-lo.

## 3. Telas antes × depois (só se houver `.xaml` e o usuário não recusou)

Use o scratchpad da sessão, em `<scratch>/card-trello/`.

1. **Build atual:** o render carrega os tipos do build. Confira se o `.exe`/`.dll` do projeto da tela é mais novo que o último commit que mexeu em `.cs`. Se não for, compile conforme o `AGENTS.md` do repositório (no PDV: MSBuild na solution com Any CPU).
2. **Exportar as cópias:**
   `powershell.exe -NoProfile -ExecutionPolicy Bypass -File "<skill>/scripts/ExportarTelas.ps1" -Base <mb> -Saida "<scratch>/card-trello"`
   O script:
   - copia o XAML da base (`antes/`) e o atual (`depois/`);
   - troca `WindowState="Maximized"` por 1366×768;
   - converte `ResourceDictionary Source` relativo em pack URI;
   - ignora `App.xaml` e dicionários;
   - imprime `TELA`, `PROJETO` e `BIN` para cada tela.
3. **Dados de exemplo:** escreva `<scratch>/card-trello/preparar.ps1` a partir de `references/preparar-modelo.ps1`.
   - Use os **mesmos dados** no antes e no depois.
   - Antes de escrever, olhe o `ItemsSource`, o `DataContext` e os `Binding` das duas versões.
   - Para que nenhum painel vazio apareça, deixe visíveis os painéis que o code-behind liga em uso normal (aviso de carregamento oculto, garçom padrão visível etc.).
4. **Render**, uma chamada por projeto e por lado:
   `powershell.exe -STA -NoProfile -ExecutionPolicy Bypass -File "<skills>/aplicar-leiaute-v3/scripts/RenderizarTela.ps1" -Tela "<a.xaml>,<b.xaml>" -Projeto "<csproj>" -Bin "<BIN do passo 2>" -Saida "<scratch>/card-trello/png/depois" -Preparar ". <scratch>/card-trello/preparar.ps1"`
   - **Sempre passe `-Bin`**: sem ele, o script pode pegar um `bin\Release` antigo.
   - Repita com `antes/` e `png/antes`.
   - Erro no antes não bloqueia: a tela sai só com o depois e o card explica o motivo.
5. **Montar as imagens:**
   `powershell.exe -NoProfile -ExecutionPolicy Bypass -File "<skill>/scripts/MontarAntesDepois.ps1" -Pasta "<scratch>/card-trello"`
   - Gera `card/NN-<tela>.png`.
   - Fica lado a lado quando cabe e empilhado quando a tela é larga.
   - Tela nova sai só com o DEPOIS.
6. **Olhe cada PNG** (Read) antes de mostrar. Procure lista vazia, texto cortado, dados incoerentes entre antes e depois, ou garçom que não bate com a lista.

## 4. Rascunho para aprovação

Mostre no chat, sem criar nada ainda:
- destino (quadro, lista, etiqueta e membro), título e datas;
- descrição em Markdown, seguindo o modelo de `references/modelo-descricao.md`;
- itens do checklist "Testar";
- imagens: envie os PNG com SendUserFile (`display: render`).

Termine com uma pergunta só: criar o card assim?

## 5. Publicar (depois do ok)

Siga `references/trello-chrome.md`, na ordem: card, descrição, etiqueta, membro, datas, cliente (se houver), checklist, anexos.

## 6. Conferir e registrar

- **Conferir:** releia o card com `get_page_text` na página dele. Confirme título, descrição (com os links), etiqueta, membro, datas, os itens do checklist e o número de anexos. Relate só o que conferiu.
- **Registrar:** atualize "Últimas escolhas" em `references/destinos.md` com o quadro, a lista e a etiqueta usados, e acrescente IDs novos. Não registre dados de cliente.
- **Responder:** com o link do card e uma linha por item publicado.

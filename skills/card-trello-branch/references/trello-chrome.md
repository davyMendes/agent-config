# Trello pelo Chrome (Claude in Chrome)

Carregue as ferramentas numa única chamada `ToolSearch`:
`select:mcp__claude-in-chrome__tabs_context_mcp,mcp__claude-in-chrome__navigate,mcp__claude-in-chrome__computer,mcp__claude-in-chrome__find,mcp__claude-in-chrome__read_page,mcp__claude-in-chrome__get_page_text,mcp__claude-in-chrome__javascript_tool,mcp__claude-in-chrome__file_upload,mcp__claude-in-chrome__browser_batch`

- O usuário já está logado no Trello. Se a página pedir login, peça para ele entrar.
- Use `find` e `ref` em vez de coordenadas sempre que der. O screenshot às vezes trava por timeout; nesse caso, confira por `find`, `get_page_text` ou `javascript_tool`.
- Agrupe as ações com `browser_batch`.

## 1. Criar o card no fim da lista

1. `tabs_context_mcp` (`createIfEmpty`), depois `navigate` para a URL do quadro.
2. `find` "Adicionar um cartão em <Lista>", que é o botão do rodapé da lista e cria o card no fim.
3. Clique nele, digite o título com `type`, pressione `Return` e depois `Escape`.
4. `find` o link do card pelo título, depois `scroll_to` e clique para abrir. A URL vira `trello.com/c/<id>/...`.

## 2. Descrição (Markdown convertido)

1. Clique na área "Adicione uma descrição mais detalhada…" para abrir o editor.
   - O botão **M↓** da barra só exibe o Markdown; não serve para editar.
2. Gere o JS de colagem com Node, para escapar o texto com segurança:
   `node -e "const t=require('fs').readFileSync('descricao.md','utf8');require('fs').writeFileSync('paste.js','(()=>{const el=document.querySelector(\'[contenteditable=true]\');el.focus();const dt=new DataTransfer();dt.setData(\'text/plain\','+JSON.stringify(t)+');el.dispatchEvent(new ClipboardEvent(\'paste\',{clipboardData:dt,bubbles:true,cancelable:true}));return el.innerText.length})()')"`
3. Rode o conteúdo de `paste.js` com `javascript_tool`. O editor converte títulos, listas, negrito e código.
4. `find` "Salvar" (o botão do editor) e clique.

## 3. Etiqueta

- Clique em **Etiquetas**, que fica no alto do card.
- Marque o checkbox da etiqueta. Ela costuma aparecer em "Sugestões"; use `find` "checkbox <etiqueta>".
- Pressione `Escape`.
- Confirme: a etiqueta deve aparecer no detalhe do card. A lista do popover se reorganiza depois do clique, então não clique de novo por coordenada.

## 4. Membro

1. Clique em **Membros** (ou "Adicionar" > Membros).
2. Use `read_page` no popover para achar o botão "Adicionar Davy Mendes" e clique nele.
3. Pressione `Escape`.
4. Confira com `javascript_tool`: na seção "Membros" do card, procure `aria-label`/`title` "Davy Mendes (davymendes2)".

## 5. Checklist "Testar"

1. Clique em **Checklist**.
2. No popover, troque o título padrão por `Testar` e confirme em "Adicionar".
3. O campo "Adicionar um item" fica aberto. Para cada fluxo, digite o texto com `type` e pressione `Return`.
4. Ao terminar, pressione `Escape`.
5. Confira com `get_page_text`: devem aparecer "Testar" e todos os itens.

## 6. Anexos

1. Abra **Adicionar** > **Anexo**.
2. `find` "input type=file", que é o file-input escondido.
3. Use `file_upload` com os PNG de `<scratch>/card-trello/card/` em ordem. A primeira imagem vira a capa, então ponha a tela principal primeiro.
   - Limite: 10 MB por chamada.
   - Não clique no input: isso abre o seletor nativo.
4. Aguarde cerca de 4 s e confira com `get_page_text` a seção "Anexos": os nomes dos arquivos devem estar lá.

## 7. Fechar

Deixe a aba do card aberta: o usuário costuma querer ver o resultado.

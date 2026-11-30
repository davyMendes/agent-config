---
name: aplicar-leiaute-v3
description: Lê uma janela ou tela WPF (.xaml + .xaml.cs), analisa o que ela faz e a converte para o leiaute v3 da JRControlesPersonalizados (padrão visual novo), ajustando o code-behind de comportamento da janela, e valida com build e render em PNG. Use sempre que pedirem para aplicar, migrar, converter ou passar uma tela para a v3, o "novo padrão visual", o "leiaute/layout novo", deixar uma janela "igual à sangria" ou "no padrão do JR Técnico", ou modernizar/redesenhar uma janela WPF do JRPDV, JR Técnico, JR Painel/JR_Instaladores ou outro app que use a JRControlesPersonalizados, mesmo sem citar "v3". Não use para criar ou alterar estilos dentro da própria biblioteca (isso é o docs/v3/componentes.md dela).
---

# Aplicar o leiaute v3 numa janela

A documentação da v3 vive na biblioteca e muda com frequência. Esta skill não a repete: ela diz **como** converter uma tela existente. Os valores (margens, fontes, chaves) vêm sempre da doc atual.

Biblioteca: `C:\Davy\Projetos\C#\JRControlesPersonalizados` (repositório irmão dos apps). Guias em `docs/v3/`, lidos sob demanda:

- `estrutura-de-janela.md`: índice curto que aponta um guia por padrão (`janela-de-operacao.md`, `janela-sem-borda.md`, `tela-de-configuracao.md`). Leia **só o guia do padrão escolhido**, inteiro: esqueleto, regras e checklist estão nele.
- `linguagem-visual.md`: medidas, fontes, cores semânticas e estados por densidade. Curto; leia.
- `catalogo.md`: todas as chaves. **Não leia inteiro**: confira com `grep` só as chaves que pretende usar e que não estão no guia do padrão (`grep -n "MolduraCampo\|BarraProgresso" catalogo.md`). O render (passo 6) acusa qualquer chave inexistente.
- `componentes.md`: só se a tela precisar de um estilo que não existe (passo 4).

`references/mapa-legado-v3.md` (nesta skill) traduz estilos e cores antigos (v1, v2, locais) para a v3, com base nas conversões já feitas. Leia quando a tela tiver estilos legados.

**Custo**: cada chamada de ferramenta reenvia o contexto inteiro, então o número de passos pesa mais que o tamanho de cada leitura. Faça leituras independentes na mesma rodada, em paralelo; escreva o XAML de uma vez; renderize uma vez (antes e depois juntos) e só renderize de novo para conferir uma correção.

## 1. Ler a janela e o contexto

Numa única rodada, em paralelo: o `.xaml`, o `.xaml.cs`, o `App.xaml` do app, o `AGENTS.md` do repositório da tela, o `grep "new <NomeDaTela>("` de quem abre a tela, o índice `estrutura-de-janela.md` e o `linguagem-visual.md`. Antes de editar, copie o `.xaml` original para `<scratchpad>/telas/<Tela>-antes.xaml` (`cp`, sem ler de novo): ele vira o "antes" do render.

Levante:

- **App e merge**: se o `App.xaml` já mescla `v3/Geral.xaml` (JR Técnico), não repita o merge na tela; se não mescla (JRPDV, JR Painel/JR_Instaladores), a tela faz o merge em `Window.Resources`, como no esqueleto.
- **Quem abre a tela**: se é `ShowDialog()`, se recebe `Owner`, se lê propriedades públicas depois de fechar (`DialogResult`, `Telefone`, etc.): esse contrato não pode mudar.
- **Contrato com o code-behind**: todo `x:Name` usado no `.cs`, todo handler ligado no XAML, bindings e `DataContext`, e o tipo de cada controle nomeado (trocar `CaixaDeTextoBase` por `TextBox` muda a API: `CampoInvalido`, `Texto`...).
- **Comportamento de tela**: atalhos do `KeyDown`/`PreviewKeyDown`, validações que mostram `MessageBox` ou mexem em `Height`/`RowDefinition`, cores definidas em código (`Brushes.Red`), timers, progresso.
- **Tela de referência**: o guia do padrão cita telas vivas (sangria, motivo da sangria, saída do operador no JRPDV; login, backup, teste de serviço no JR Técnico). Leia o `.xaml` da mais parecida com a sua (o `.cs` só se tiver dúvida de comportamento): ela resolve o que o esqueleto não cobre. Se a referência divergir de uma regra explícita do guia, siga o guia e mencione a divergência no relatório.

## 2. Analisar e decidir

Escolha o padrão pela função da tela, não pela aparência atual, e então leia o guia dele:

| Situação | Guia | Densidade |
|---|---|---|
| Operação do caixa no PDV com lista/grade, totais e campos (sangria, consulta com ação) | `janela-de-operacao.md` | operação (56) |
| Diálogo do PDV: pergunta, motivo, confirmação, envio, mensagem, aguarde | `janela-sem-borda.md`, seção "Diálogo do PDV" | operação (56) |
| App de técnico/desktop (JR Técnico, JR Painel, instaladores): login, diálogo, assistente, progresso, resultado | `janela-sem-borda.md`, seção "Desktop" | desktop (42) |
| `UserControl` exibido dentro de uma janela principal com menu | `tela-de-configuracao.md` | desktop |

Monte um mapa região a região (o que existe hoje → região v3) e um mapa de estilos (antigo → chave v3). Mostre ao usuário uma análise curta:

```
Tela: <arquivo> (<app>)
Padrão: <padrão> · densidade <operação|desktop> · merge da v3: <App.xaml|na tela>
Regiões: cabeçalho <ícone/cor semântica, título, subtítulo> · <totais/conteúdo/campos> · rodapé <botões e atalhos>
Trocas: <antigo → v3>, ...
Code-behind: <o que muda: teclado, Fechar, arraste, avisos...>
Contrato mantido: <nomes/propriedades/eventos que quem abre a tela usa>
```

Em seguida aplique, **sem esperar aprovação**, a menos que:

- o padrão ou a densidade estejam genuinamente ambíguos (ex.: diálogo do PDV que também abre no desktop);
- a conversão exija mudar o fluxo (abrir/fechar outra tela, trocar `MessageBox` de erro de serviço, alterar o que a tela devolve a quem a abriu);
- faltar um componente na v3 (passo 4).

Nesses casos, pare e pergunte, com a sua recomendação.

## 3. Aplicar no XAML

Parta do esqueleto do guia e encaixe o conteúdo da tela nele, na ordem das regiões. Numa conversão o arquivo muda quase todo: escreva o `.xaml` novo inteiro com `Write`, numa vez, em vez de vários `Edit`. O que costuma dar errado:

- **Só chaves que existem**: cada `StaticResource` novo precisa estar no catálogo (ou no `App.xaml`/v1/v2 do app, se for legado que você decidiu manter). O build não acusa chave inexistente; o render acusa.
- **Sem cor fixa**: só tokens `Cor...` e `White`. A exceção é cor de marca de terceiro (iFood, Anota AI...), que fica em hexadecimal.
- **Rodapé simétrico e sem botões gigantes**: com dois botões, `220`/`*`/`220` em janela de 560 ou mais e `*`/14/`*` abaixo disso; texto que não cabe em 220 aumenta as duas colunas igualmente. Nunca larguras diferentes entre botões nem `2*`. Voltar à esquerda com `BotaoAcaoSecundaria` e `ESC`, ação principal à direita.
- **`BotaoFechar` no cabeçalho** e cabeçalho arrastável (`MouseLeftButtonDown`).
- **Título da janela** em caixa alta (o `Title`, mesmo sem barra visível, aparece na barra de tarefas e no Alt+Tab).
- **Diálogo**: `SizeToContent="Height"` sem `Height`; o `Rect` do `Grid.Clip` do cabeçalho acompanha o `Width` (largura − 24). As conversões de diálogo do PDV padronizaram `Width="644"`.
- **Avisos inline**: erro de validação de campo vira `TextBlock` `CorPerigo` com `Visibility="Hidden"` abaixo do campo + `Tag="Erro"` na moldura; `Hidden` reserva o espaço e a janela não pula.
- **Mantenha o contrato**: mesmos `x:Name` usados no `.cs` (ou renomeie nos dois lados), mesmos handlers, mesmos bindings. Ponha `d:Text`/`d:ItemsSource` em tudo que o code-behind preenche: o designer e o render passam a mostrar conteúdo.
- **Campos touch no PDV**: estilo `BasedOn` local que liga `ExibirBotaoTouch` ao `ModoTouch` (veja como a tela de referência faz); o estilo explícito desliga o implícito do `App.xaml`.
- Preserve formatação do arquivo (4 espaços, atributos longos quebrados e alinhados) e comentários curtos em português só onde o motivo não é óbvio.

## 4. Quando falta um componente

Se a tela precisa de algo que a v3 não tem (um tipo de cartão, um estado novo), não invente cor ou template na tela. Pare e proponha ao usuário: (a) resolver com o que existe, ou (b) criar o componente na biblioteca seguindo `docs/v3/componentes.md` (chave genérica, registro no `Geral.xaml` e no `.csproj`, catálogo atualizado). A biblioteca é outro repositório: só mexa nela com o OK do usuário.

Estilo que depende do app (binding para configuração, `ModoTouch`) é a exceção: fica local, `BasedOn` de uma chave v3.

## 5. Ajustar o code-behind (comportamento da janela)

Pode e deve mudar o que o leiaute exige, seguindo a seção de comportamento do guia (para diálogos do PDV, a da janela de operação):

- `KeyDown` → `Window_PreviewKeyDown` com um `switch (e.Key)` e `e.Handled = true`; `Esc`/`F9` voltam, `Enter`/`F12` confirmam; atalhos do `switch` iguais aos `TextoSecundario` dos botões. Atalho sem controle visível vai para a `FaixaAtalhos`.
- `Fechar()` (`Close(); Owner?.Focus();`) usado por Voltar, `BotaoFechar_Click` e atalhos; `Cabecalho_MouseLeftButtonDown` → `DragMove()`.
- Ação principal habilitada/desabilitada pela validação; aviso inline (`Tag = "Erro"`, `ClearValue(TagProperty)`, `Visibility`) no lugar de `Label` vermelho ou de mexer em `Height`/`RowDefinition`.
- Cores em código via `FindResource("CorPerigo")`, não `Brushes.Red`.
- Grade: `ScrollChanged` da compensação de rolagem e `ManipulationBoundaryFeedback` (`e.Handled = true`).
- Remova handlers que ficaram órfãos (ex.: `Window_SizeChanged` que recalculava `Window.Clip`).

Não mexa em regra de negócio, chamadas de serviço, SQL, o que a tela devolve a quem a abriu, nem no tratamento de erro (`TratarErro()`). Se encontrar um bug no caminho, **relate** no fim com arquivo e linha, sem corrigir. Respeite o framework do projeto (normalmente .NET Framework 4.6.2, C# 7.3: nada de `is not`, `switch` expression, `new()` alvo-tipado, records).

Arquivo novo (raro numa conversão) precisa entrar no `.csproj` clássico (`Page`, `Compile` com `DependentUpon`).

## 6. Validar

1. **Build** do projeto do app. No Git Bash, escreva as opções com `-` (`-p:`, `-v:`): com `/` o bash as converte em caminhos. `-restore` é necessário (os projetos irmãos usam PackageReference):
   ```bash
   MSBUILD="$("/c/Program Files (x86)/Microsoft Visual Studio/Installer/vswhere.exe" -latest -requires Microsoft.Component.MSBuild -find 'MSBuild\**\Bin\MSBuild.exe' | tr -d '\r')"
   "$MSBUILD" "<projeto ou solution>" -restore -p:Configuration=Debug -p:Platform="<plataforma>" -v:minimal -nologo 2>&1 | grep -E "error|->" | tail -20
   ```
   Plataforma: `AnyCPU` para um `.csproj`, `"Any CPU"` para a solution. Use o alvo indicado no `AGENTS.md` do repositório (ex.: JRPDV compila a solution; JR_Instaladores compila o `.csproj` do app afetado). Se o build não for possível (repositório irmão ausente), diga isso no relatório.
2. **Render, numa chamada só, do antes e do depois** (Windows PowerShell 5.1; reabre em 32 bits sozinho se o app for x86):
   ```bash
   powershell.exe -STA -NoProfile -ExecutionPolicy Bypass -File "<dir desta skill>/scripts/RenderizarTela.ps1" -Tela "<.xaml editado>,<scratchpad>/telas/<Tela>-antes.xaml" -Projeto "<.csproj da tela>" -Saida "<scratchpad>/telas"
   ```
   - `ERRO <tela> (linha N): ...` aponta chave inexistente, tipo ou prefixo errado. Corrija e renderize só o depois de novo. Erro no antes não bloqueia: anote e siga.
   - O script usa sozinho a `JRControlesPersonalizados.dll` mais nova entre a do `bin` e a do build da biblioteca (linha `BIBLIOTECA ...`); não monte bin paralelo. Sem build do app (ex.: editando cópias), compilar só a biblioteca (`JRControlesPersonalizados.csproj`) já basta para o render.
   - `AVISO ... anterior à última mudança na v3`: até a DLL mais nova é velha; compile a biblioteca ou o app antes de confiar num erro de chave.
   - Telas de biblioteca sem `App.xaml` (ex.: `JRUtilitariosDeInstalacao`) usam v1+v2; passe `-App "<App.xaml do app que abre a tela>"` para ficar fiel.
   - Estado extra (aviso de erro, teclado touch) só quando ele for novo na tela, e no máximo um, com `-Preparar "<PowerShell>"` (`$t` é a tela): `-Preparar "\$t.FindName('AvisoTelefone').Visibility = 'Visible'"`. Popups abertos não aparecem.
3. **Olhe o PNG do depois** com `Read` e confira contra o guia: margens, simetria do rodapé, cor do círculo, alinhamento de valores. Abra o do antes só se precisar comparar algo específico.
4. Percorra o checklist do guia do padrão.

## 7. Relatório

Feche com:

- padrão e densidade escolhidos, e por quê (uma linha);
- o que mudou no XAML e no code-behind (lista curta), incluindo nomes renomeados e handlers removidos;
- o que **não** foi validado e precisa de teste manual: abrir a tela pelo fluxo real, atalhos, `ModoTouch` ligado e desligado (PDV), estados de erro/aviso, textos longos;
- bugs encontrados e não corrigidos (arquivo:linha) e divergências entre a referência e o guia;
- caminho dos PNGs gerados;
- sugestão de commit no padrão do repositório: `🎨 style(<escopo>): aplica o leiaute v3 na tela de <nome>`, com o corpo descrevendo o resultado visual. Não faça commit sem pedido; nunca em `main`/`master`.

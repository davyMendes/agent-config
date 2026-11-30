# Mapa: legado (v1/v2/local) → v3

Extraído das conversões já feitas no JRPDV (`git log --grep="leiaute v3"`) e no JR Técnico (migração `fa9a77d`). Use como ponto de partida, não como regra cega: o papel do elemento na tela decide, e a chave final precisa existir no `docs/v3/catalogo.md` atual da biblioteca. Linhas marcadas "(por papel)" não são troca 1:1: o antigo foi redesenhado.

## Estrutura da janela

| Antigo | v3 |
|---|---|
| `WindowStyle="ToolWindow"`/padrão, `Height` fixo, `Window.Clip` + `Window_SizeChanged` recalculando o clip | `WindowStyle="None"`; diálogo: `AllowsTransparency="True" Background="Transparent" ShowInTaskbar="False" FontFamily="Segoe UI"`, `SizeToContent="Height"` sem `Height`, e `Grid.Clip` só no cabeçalho |
| `DockPanel Style="FundoPadraoNFCE"` + `BordaFundoSecundariaBranca(Margem5)` em diálogo | `Grid Margin="12"` + `Border` de sombra (CornerRadius 12) + conteúdo + `Border Style="ContornoJanela"` |
| `DockPanel Background="LightGray"` + `BordaFundoSecundariaBranca` | idem acima (janela sem borda) |
| `EstiloBorderTecnico` + `EstiloTextBlockTecnico` (título), `Background="{StaticResource Roxo}"` no topo | cabeçalho `CorFundoCabecalho`: círculo de 46 na cor semântica + título + subtítulo + `BotaoFechar` |
| `Grid` solto com os botões no fim | `Border Style="RodapeJanela"` com colunas `220`/`*`/`220` (janela de 560 ou mais) ou `*`/14/`*` |
| Sem botão de fechar | `BotaoFechar` no cabeçalho (entrou em todas as conversões) |

## Botões

| Antigo | v3 |
|---|---|
| `BotaoPrincipalHorizontalAmarelo` (voltar) | `BotaoAcaoSecundaria`, `TextoPrincipal="VOLTAR" TextoSecundario="ESC"`, sem `Imagem` nem `ToolTip` |
| `BotaoPrincipalHorizontalVerde` (confirmar, salvar, enviar, copiar) | `BotaoAcao` |
| `BotaoPrincipalVertical{Vermelho,Verde,Laranja,Azul}` lado a lado | `BotaoAcaoGrande` com `Background`/`BorderBrush` = `CorPerigo`/`CorConfirmar`/`CorAviso`/`CorAcao` |
| `BotaoArredondado` (Background `Principal`) | `BotaoAcao` |
| Lista de opções com botões grandes/cartões locais (por papel) | `BotaoOpcaoLista` (lista vertical) ou `BotaoOpcaoLadrilho` (grade de ladrilhos) |
| Desktop (JR Técnico): `BotaoDestaqueStyle`, `BotaoSecundarioStyle`, `BotaoFecharStyle` | `BotaoDestaque`, `BotaoSecundario`, `BotaoFechar` |

## Campos

| Antigo | v3 |
|---|---|
| `caixaDeTexto:CaixaDeTextoBase` + `CaixaDeTextoBase(Centralizado)SemAnimacaoStyle` (texto livre) | `Border Style="MolduraCampo"` (operação: `Height="56" BorderThickness="2"`, fonte 22) + `TextBox Style="CampoTexto"` |
| Campo numérico/senha com teclado touch | `CampoTouch`/`CampoSenhaTouch`/`CampoValorMonetario`, com estilo `BasedOn` local que liga `ExibirBotaoTouch` ao `ModoTouch` do app |
| `RichTextBox` de log/erro | `TextBox Style="CampoTextoMultilinha" IsReadOnly="True"` dentro de `MolduraCampo` com altura |
| `Label Foreground="Red"` de validação, ou linha de grid que cresce (`this.Height = ...`) | `TextBlock` `Foreground="{StaticResource CorPerigo}" Visibility="Hidden"` abaixo do campo + `Tag="Erro"` na moldura |
| `GroupBox Style="EstiloGroupBoxHeader"` com combo | `TextBlock Style="Rotulo"` + `ComboBox Style="ComboLimpo"` (operação) ou `RotuloCampo` + `ComboBoxModerno` (desktop) |
| `EstiloCheckBoxTecnico2` (opção em cartão) | `CheckBoxCartao` |
| Desktop: `RotuloCampoStyle`, `MolduraCampoStyle`, `ComboBoxCompactoStyle`, `CampoAtalhoStyle`, `CampoValorStyle` | mesmas chaves sem o sufixo `Style` |

## Texto, totais e grade

| Antigo | v3 |
|---|---|
| `TextoTitulo`, `TextBlockStyle1`, títulos de seção locais | `Rotulo` (operação) ou `TituloSecao`/`RotuloCampo` (desktop) |
| `TextoInformativo`, `EstiloFontePadrao` | `TextBlock` com `Foreground` `CorTinta`/`CorTintaSuave` (sem estilo) |
| `EstiloDosTotais`, `EstiloDosTotaisValor`, `CaixaDeTextoTotalBaseStyle` | `FaixaTotais` + `ItemFaixaTotais` + `Rotulo` + `ValorFaixaTotais` |
| `EstiloDataGridSimples` + `EstiloDaLinhaSimples` + `EstiloCelulaSimples` | `GradeLimpa` + `CabecalhoGrade` + `LinhaGrade` + `CelulaGrade` (variantes `...Direita` para valores); total em `RodapeTotalGrade`/`ValorTotalGrade` |
| `progressbar:ProgessBarComMudancaDeCorNoTexto` (texto no `Tag`) | `TextBlock` do andamento (22 negrito `CorTinta`) + `ProgressBar Style="BarraProgresso" Height="10"`; resultado com `CirculoEstado`/`GlifoEstado`/`TituloEstado`/`DescricaoEstado` |
| Desktop: `CartaoSecaoStyle`, `CabecalhoSecaoStyle`, `TituloSecaoStyle`, `DescricaoSecaoStyle`, `TelaConfiguracaoStyle`, `TituloTelaStyle`, `SubtituloTelaStyle`, `IconeTelaStyle` | mesmas chaves sem `Style` |

## Cores

| Antigo | v3 |
|---|---|
| `Alerta`, `#FF6666`, `Red`, `Brushes.Red`/`Firebrick` | `CorPerigo` |
| `Sucesso`, `Brushes.SeaGreen` | `CorConfirmar` |
| `Laranja` | `CorAviso` |
| `Principal`, azul de ação | `CorAcao` |
| `Preto`, `Roxo` em cabeçalho | `CorFundoCabecalho` |
| `Branco` | `White` |
| `DimGray`, cinzas de texto | `CorTinta`, `CorTintaSuave`, `CorTintaDiscreta` |
| `LightGray`, `WhiteSmoke`, `#99F5F5F5` em fundos | `White`, `CorFundoSuave`, `CorFundoArea` |

Exceção: cor de marca de terceiro (iFood `#FF0000`/`#C8021D`, Anota AI, Accon...) continua em hexadecimal na tela.

No code-behind, troque `Brushes.X` por `(Brush)FindResource("CorPerigo")` (as conversões criaram um `ObterCor(string chave)` local quando havia várias).

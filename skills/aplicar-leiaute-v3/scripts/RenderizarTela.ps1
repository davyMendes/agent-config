<#
    Renderiza telas XAML (Window ou UserControl) de qualquer app que use a JRControlesPersonalizados em PNG,
    sem executar o aplicativo: não roda code-behind, não abre banco nem API.

    O que ele faz com o XAML antes de carregar:
      - remove x:Class, os atributos de evento (Click="...", Loaded="...") e os EventSetter;
      - completa clr-namespace sem ;assembly= com o assembly do projeto da tela;
      - mescla na raiz os dicionários do App.xaml do app (que o XamlReader não enxerga sozinho);
      - promove d:Text, d:Content... a valores reais, para a imagem mostrar os exemplos do designer.

    Uso (Windows PowerShell 5.1; reabre sozinho em 32 bits se o app for x86):
      powershell.exe -STA -NoProfile -ExecutionPolicy Bypass -File RenderizarTela.ps1 `
          -Tela "C:\...\Apresentacao\TelaX.xaml","C:\...\TelaY.xaml" -Saida "C:\...\scratchpad\telas"

    -Tela        um ou mais XAML do MESMO projeto (separados por vírgula).
    -Saida       pasta (gera <Tela>.png) ou, com uma tela só, o arquivo .png.
    -Bin         pasta com o build. Padrão: o bin\(x86\)Debug|Release mais recente do projeto da tela.
    -Projeto     .csproj de contexto (assembly, bin, App.xaml), para renderizar uma cópia fora do projeto
                 (ex.: a versão do git ou um rascunho no scratchpad). Padrão: o .csproj acima da tela.
    -App         App.xaml cujos dicionários valem para a tela. Padrão: o App.xaml do projeto da tela;
                 sem ele, mescla v1 e v2 e avisa (telas de biblioteca que abrem dentro de outro app).
    -Preparar    código executado antes de desenhar; $t é a raiz carregada e $janela a janela.
    -SemExemplo  não promove os atributos d:.
    -Tema        Padrao (paleta da biblioteca, padrão deste script), Claro e/ou Escuro, separados por vírgula.
                 Claro e Escuro são os temas do JRPDV e geram <Tela>-claro.png e <Tela>-escuro.png.
    -Cor         cor principal do tema. Padrão: #1976D2, o azul do JRPDV.

    Saída: linhas "BIN ..." e "AVISO ...", depois uma por tela: "OK <tela> -> <png>" ou "ERRO <tela>: <causa>".
    Código de saída = número de telas com erro.

    Nota: o PowerShell desenrola XmlNode/XmlDocument devolvidos por função; por isso os retornos usam a vírgula
    (return ,$x) e as listas de nós são List[XmlNode] percorridas com foreach.
#>
param(
    [Parameter(Mandatory = $true)][string[]]$Tela,
    [Parameter(Mandatory = $true)][string]$Saida,
    [string]$Bin = '',
    [string]$App = '',
    [string]$Projeto = '',
    [string]$Preparar = '',
    [switch]$SemExemplo,
    [string[]]$Tema = 'Padrao',
    [string]$Cor = '#1976D2',
    [int]$Largura = 800,
    [int]$Altura = 600
)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8

if ($PSVersionTable.PSEdition -eq 'Core') {
    Write-Output 'ERRO: use o Windows PowerShell 5.1 (powershell.exe), não o pwsh: as telas são .NET Framework.'
    exit 1
}

# Com -File a lista chega como um texto só: "a.xaml,b.xaml"
$Tela = @($Tela -split ',' | ForEach-Object { $_.Trim().Trim('"') } | Where-Object { $_ } |
    ForEach-Object { [IO.Path]::GetFullPath($_) })

$Tema = @($Tema -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ } | Select-Object -Unique)
$temaInvalido = $Tema | Where-Object { $_ -notin 'Padrao', 'Claro', 'Escuro' }
if ($temaInvalido -or -not $Tema) { Write-Output "ERRO: -Tema aceita Padrao, Claro e Escuro (recebido: $($Tema -join ', '))"; exit 1 }
if ($Cor -notmatch '^#[0-9A-Fa-f]{6}$') { Write-Output "ERRO: -Cor deve ser #RRGGBB (recebido: $Cor)"; exit 1 }

function Find-Projeto([string]$caminho) {
    $dir = Split-Path -Parent $caminho
    while ($dir) {
        $csproj = Get-ChildItem -LiteralPath $dir -Filter *.csproj -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -notlike '*_wpftmp.csproj' } | Select-Object -First 1
        if ($csproj) { return $csproj }
        $pai = Split-Path -Parent $dir
        if (-not $pai -or $pai -eq $dir) { break }
        $dir = $pai
    }
    return $null
}

function Get-NomeAssembly($csproj) {
    $m = [regex]::Match([IO.File]::ReadAllText($csproj.FullName), '<AssemblyName>([^<]+)</AssemblyName>')
    if ($m.Success) { return $m.Groups[1].Value }
    return [IO.Path]::GetFileNameWithoutExtension($csproj.Name)
}

function Get-ArquivoPrincipal([string]$pasta, [string]$assembly) {
    foreach ($extensao in '.exe', '.dll') {
        $arquivo = Join-Path $pasta "$assembly$extensao"
        if (Test-Path -LiteralPath $arquivo) { return Get-Item -LiteralPath $arquivo }
    }
    return $null
}

$csprojTela = if ($Projeto) { Get-Item -LiteralPath $Projeto } else { Find-Projeto $Tela[0] }
if (-not $csprojTela) { Write-Output "ERRO: nenhum .csproj acima de $($Tela[0])"; exit 1 }
$dirProjeto = $csprojTela.DirectoryName
$assemblyTela = Get-NomeAssembly $csprojTela

if (-not $Bin) {
    $melhor = $null
    foreach ($sub in 'bin\Debug', 'bin\x86\Debug', 'bin\Release', 'bin\x86\Release') {
        $pasta = Join-Path $dirProjeto $sub
        $principal = Get-ArquivoPrincipal $pasta $assemblyTela
        if ($principal -and (-not $melhor -or $principal.LastWriteTime -gt $melhor.LastWriteTime)) { $melhor = $principal }
    }
    if (-not $melhor) { Write-Output "ERRO: sem build de $assemblyTela em $dirProjeto\bin. Compile o projeto antes."; exit 1 }
    $Bin = $melhor.DirectoryName
}
$Bin = [IO.Path]::GetFullPath($Bin)
$arquivoPrincipal = Get-ArquivoPrincipal $Bin $assemblyTela
if (-not $arquivoPrincipal) { Write-Output "ERRO: $assemblyTela.exe/.dll não está em $Bin"; exit 1 }

# App x86 (PlatformTarget fixo) não carrega num processo de 64 bits: reabre no PowerShell de 32 bits
if ([Environment]::Is64BitProcess) {
    $arquitetura = [Reflection.AssemblyName]::GetAssemblyName($arquivoPrincipal.FullName).ProcessorArchitecture
    if ($arquitetura -eq 'X86') {
        $ps32 = Join-Path $env:WINDIR 'SysWOW64\WindowsPowerShell\v1.0\powershell.exe'
        $argumentos = @('-STA', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $PSCommandPath,
            '-Tela', ($Tela -join ','), '-Saida', $Saida, '-Bin', $Bin, '-Largura', $Largura, '-Altura', $Altura,
            '-Tema', ($Tema -join ','), '-Cor', $Cor)
        if ($App) { $argumentos += @('-App', $App) }
        if ($Projeto) { $argumentos += @('-Projeto', $csprojTela.FullName) }
        if ($Preparar) { $argumentos += @('-Preparar', $Preparar) }
        if ($SemExemplo) { $argumentos += '-SemExemplo' }
        & $ps32 @argumentos
        exit $LASTEXITCODE
    }
}

if ([Threading.Thread]::CurrentThread.ApartmentState -ne 'STA') {
    Write-Output 'ERRO: rode com powershell.exe -STA.'
    exit 1
}

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Xaml

Write-Output ("BIN {0} ({1} compilado em {2:dd/MM/yyyy HH:mm})" -f $Bin, $arquivoPrincipal.Name, $arquivoPrincipal.LastWriteTime)

# A JRControlesPersonalizados.dll do bin só muda quando o app compila, e a v3 muda com frequência: usa a mais
# nova entre a do bin e a do build da própria biblioteca. Carregada primeiro, ela vale no lugar da do bin
# (LoadFrom devolve o assembly já carregado com a mesma identidade).
$dirBiblioteca = $null
$dir = $dirProjeto
while ($dir) {
    $tentativa = Join-Path $dir 'JRControlesPersonalizados'
    if (Test-Path -LiteralPath (Join-Path $tentativa 'v3')) { $dirBiblioteca = $tentativa; break }
    $pai = Split-Path -Parent $dir
    if (-not $pai -or $pai -eq $dir) { break }
    $dir = $pai
}
$dllDoBin = Join-Path $Bin 'JRControlesPersonalizados.dll'
$candidatas = @($dllDoBin)
if ($dirBiblioteca) {
    $candidatas += 'bin\Debug', 'bin\Release' | ForEach-Object { Join-Path $dirBiblioteca "$_\JRControlesPersonalizados.dll" }
}
$dllUsada = $candidatas | Where-Object { Test-Path -LiteralPath $_ } | ForEach-Object { Get-Item -LiteralPath $_ } |
    Sort-Object LastWriteTime -Descending | Select-Object -First 1
$usaBiblioteca = $dllUsada -and $dllUsada.FullName -ne [IO.Path]::GetFullPath($dllDoBin)
if ($usaBiblioteca) {
    [void][Reflection.Assembly]::LoadFrom($dllUsada.FullName)
    Write-Output ("BIBLIOTECA {0} ({1:dd/MM/yyyy HH:mm}), mais nova que a do bin" -f $dllUsada.FullName, $dllUsada.LastWriteTime)
}

foreach ($arquivo in Get-ChildItem -LiteralPath $Bin | Where-Object { $_.Extension -in '.dll', '.exe' }) {
    # Com versão diferente, a do bin também carregaria e o pack URI poderia achar ela em vez da nova
    if ($usaBiblioteca -and $arquivo.Name -eq 'JRControlesPersonalizados.dll') { continue }
    try { [void][Reflection.Assembly]::LoadFrom($arquivo.FullName) } catch { }
}

# Mesmo a mais nova pode ser de antes da última mudança na v3: aí uma chave nova aparece como inexistente
if ($dllUsada -and $dirBiblioteca) {
    $ultimaMudanca = Get-ChildItem -LiteralPath (Join-Path $dirBiblioteca 'v3') -Recurse -Include *.xaml, *.cs |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($ultimaMudanca -and $ultimaMudanca.LastWriteTime -gt $dllUsada.LastWriteTime) {
        Write-Output ("AVISO JRControlesPersonalizados.dll ({0:dd/MM/yyyy HH:mm}) é anterior à última mudança na v3 ({1:dd/MM/yyyy HH:mm}, {2}): compile a biblioteca (JRControlesPersonalizados.csproj, rápido) ou o app; chave nova pode aparecer como inexistente." -f $dllUsada.LastWriteTime, $ultimaMudanca.LastWriteTime, $ultimaMudanca.Name)
    }
}

$application = New-Object System.Windows.Application
$application.ShutdownMode = 'OnExplicitShutdown'

# Tipos buscados por nome: a biblioteca de um branch sem os temas ainda renderiza na paleta padrão
$biblioteca = [AppDomain]::CurrentDomain.GetAssemblies() |
    Where-Object { $_.GetName().Name -eq 'JRControlesPersonalizados' } | Select-Object -First 1
$tipoTema = if ($biblioteca) { $biblioteca.GetType('JRControlesPersonalizados.v3.Cores.TemaV3') }
$tipoCalculadora = if ($biblioteca) { $biblioteca.GetType('JRControlesPersonalizados.v3.Cores.CalculadoraDeTemaV3') }
$metodosDoTema = @{}
if ($tipoTema -and $tipoCalculadora) {
    foreach ($modo in 'Claro', 'Escuro') {
        $metodosDoTema[$modo] = $tipoCalculadora.GetMethod("Tema$modo", [type[]]@([System.Windows.Media.Color]))
    }
}
$temasAusentes = @($Tema | Where-Object { $_ -ne 'Padrao' -and -not $metodosDoTema[$_] })
if ($temasAusentes) {
    Write-Output ("AVISO a JRControlesPersonalizados.dll não tem o tema {0}: use um branch da biblioteca com os temas e compile. Seguindo sem ele." -f ($temasAusentes -join ', '))
    $Tema = @($Tema | Where-Object { $_ -notin $temasAusentes })
    if (-not $Tema) { $Tema = @('Padrao') }
}

# As cores são lidas quando a tela carrega: o tema precisa estar definido antes (o -Preparar seria tarde)
function Set-Tema([string]$modo) {
    if ($modo -eq 'Padrao') {
        if ($tipoTema) { [void]$tipoTema.GetMethod('RestaurarPadrao').Invoke($null, @()) }
        return
    }
    $corPrincipal = [System.Windows.Media.ColorConverter]::ConvertFromString($Cor)
    $paleta = $metodosDoTema[$modo].Invoke($null, [object[]]@($corPrincipal))
    [void]$tipoTema.GetMethod('Definir').Invoke($null, [object[]]@($paleta))
}

# Nomes de evento: atributo com um desses nomes e valor de identificador é um handler do code-behind
$eventos = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($e in [System.Windows.EventManager]::GetRoutedEvents()) { [void]$eventos.Add($e.Name) }
foreach ($asm in [AppDomain]::CurrentDomain.GetAssemblies()) {
    try { $tipos = $asm.GetExportedTypes() } catch { continue }
    foreach ($tipo in $tipos) {
        if ($tipo.IsSubclassOf([System.Windows.DependencyObject])) {
            foreach ($ev in $tipo.GetEvents()) { [void]$eventos.Add($ev.Name) }
        }
        # Eventos anexados de classes que não são DependencyObject (DataObject.Pasting, Mouse.MouseDown...)
        foreach ($campo in $tipo.GetFields([Reflection.BindingFlags]'Public, Static')) {
            if ($campo.FieldType -eq [System.Windows.RoutedEvent] -and $campo.Name.EndsWith('Event')) {
                [void]$eventos.Add($campo.Name.Substring(0, $campo.Name.Length - 5))
            }
        }
    }
}

$nsXaml = 'http://schemas.microsoft.com/winfx/2006/xaml'
$nsDesign = 'http://schemas.microsoft.com/expression/blend/2008'
$propriedadesExemplo = 'Text', 'Content', 'Value', 'IsChecked', 'Visibility', 'Tag', 'SelectedIndex'

function Read-Xaml([string]$caminho, [string]$assembly) {
    $texto = [IO.File]::ReadAllText($caminho, [Text.Encoding]::UTF8)
    # clr-namespace sem assembly só funciona compilado; no XamlReader precisa do nome
    $texto = [regex]::Replace($texto, "xmlns:(\w+)\s*=\s*([`"'])clr-namespace:([^`"';]+)\2", "xmlns:`$1=`"clr-namespace:`$3;assembly=$assembly`"")
    $doc = New-Object System.Xml.XmlDocument
    $doc.PreserveWhitespace = $true
    $doc.LoadXml($texto)
    return ,$doc
}

function Clear-CodeBehind([System.Xml.XmlDocument]$doc, [bool]$promoverExemplo) {
    foreach ($atributo in 'Class', 'Subclass', 'ClassModifier') {
        $doc.DocumentElement.RemoveAttribute($atributo, $nsXaml)
    }
    $elementos = New-Object 'System.Collections.Generic.List[System.Xml.XmlElement]'
    foreach ($no in $doc.SelectNodes('//*')) { $elementos.Add($no) }
    foreach ($elemento in $elementos) {
        if ($elemento.LocalName -eq 'EventSetter') {
            if ($elemento.ParentNode) { [void]$elemento.ParentNode.RemoveChild($elemento) }
            continue
        }
        $atributos = New-Object 'System.Collections.Generic.List[System.Xml.XmlAttribute]'
        foreach ($a in $elemento.Attributes) { $atributos.Add($a) }
        foreach ($atributo in $atributos) {
            $nome = $atributo.LocalName.Split('.')[-1]
            if ($atributo.Prefix -ne 'xmlns' -and $atributo.Name -ne 'xmlns' -and $eventos.Contains($nome) -and
                $atributo.Value -match '^[A-Za-z_][A-Za-z0-9_]*$') {
                [void]$elemento.Attributes.Remove($atributo)
            }
        }
        if ($promoverExemplo) {
            foreach ($atributo in $atributos) {
                if ($atributo.NamespaceURI -eq $nsDesign -and $propriedadesExemplo -contains $atributo.LocalName -and
                    -not $elemento.HasAttribute($atributo.LocalName)) {
                    $elemento.SetAttribute($atributo.LocalName, $atributo.Value)
                }
            }
        }
    }
}

function New-Dicionario([System.Xml.XmlDocument]$doc, [string]$fonte) {
    $rd = $doc.CreateElement('ResourceDictionary', $doc.DocumentElement.NamespaceURI)
    if ($fonte) { $rd.SetAttribute('Source', $fonte) }
    return ,$rd
}

# Dicionários do App.xaml, com Source relativo convertido em pack URI do assembly do app
$script:avisouSemApp = $false
function Get-DicionariosDoApp([System.Xml.XmlDocument]$destino) {
    $lista = New-Object 'System.Collections.Generic.List[System.Xml.XmlNode]'
    $caminhoApp = $App
    if (-not $caminhoApp) {
        $candidato = Join-Path $dirProjeto 'App.xaml'
        if (Test-Path -LiteralPath $candidato) { $caminhoApp = $candidato }
    }
    if (-not $caminhoApp) {
        if (-not $script:avisouSemApp) {
            Write-Host "AVISO sem App.xaml em $dirProjeto (passe -App): usando só v1 e v2 da biblioteca."
            $script:avisouSemApp = $true
        }
        $lista.Add((New-Dicionario $destino 'pack://application:,,,/JRControlesPersonalizados;component/v1/Geral.xaml'))
        $lista.Add((New-Dicionario $destino 'pack://application:,,,/JRControlesPersonalizados;component/v2/Geral.xaml'))
        return ,$lista
    }
    $caminhoApp = [IO.Path]::GetFullPath($caminhoApp)
    $projetoApp = Find-Projeto $caminhoApp
    $assemblyApp = Get-NomeAssembly $projetoApp
    $docApp = Read-Xaml $caminhoApp $assemblyApp
    Clear-CodeBehind $docApp $false
    $recursos = $null
    foreach ($no in $docApp.DocumentElement.ChildNodes) { if ($no.LocalName -eq 'Application.Resources') { $recursos = $no; break } }
    if (-not $recursos) { return ,$lista }
    $relativoApp = (Split-Path -Parent $caminhoApp).Substring($projetoApp.DirectoryName.Length).Trim('\').Replace('\', '/')
    foreach ($rd in $recursos.SelectNodes('.//*[@Source]')) {
        $fonte = $rd.GetAttribute('Source')
        if ($fonte -notmatch '^(/|pack:)') {
            $prefixo = if ($relativoApp) { "$relativoApp/" } else { '' }
            $rd.SetAttribute('Source', "/$assemblyApp;component/$prefixo$fonte")
        }
    }
    $filhos = New-Object 'System.Collections.Generic.List[System.Xml.XmlNode]'
    foreach ($no in $recursos.ChildNodes) { if ($no.NodeType -eq 'Element') { $filhos.Add($no) } }
    if ($filhos.Count -eq 1 -and $filhos[0].LocalName -eq 'ResourceDictionary') {
        $rd = $destino.ImportNode($filhos[0], $true)
    } else {
        $rd = New-Dicionario $destino ''
        foreach ($filho in $filhos) { [void]$rd.AppendChild($destino.ImportNode($filho, $true)) }
    }
    # Prefixos usados em valores (TargetType="prefixo:Tipo") não viajam com o nó: declara os do App nele
    foreach ($atributo in $docApp.DocumentElement.Attributes) {
        if ($atributo.Prefix -eq 'xmlns' -and -not $rd.HasAttribute($atributo.Name)) {
            [void]$rd.SetAttributeNode($destino.ImportNode($atributo, $true))
        }
    }
    $lista.Add($rd)
    return ,$lista
}

function Add-DicionariosNaRaiz([System.Xml.XmlDocument]$doc, $dicionarios) {
    $raiz = $doc.DocumentElement
    $ns = $raiz.NamespaceURI
    $recursos = $null
    foreach ($no in $raiz.ChildNodes) { if ($no.NodeType -eq 'Element' -and $no.LocalName -like '*.Resources') { $recursos = $no; break } }
    if (-not $recursos) {
        $recursos = $doc.CreateElement("$($raiz.LocalName).Resources", $ns)
        [void]$raiz.PrependChild($recursos)
    }
    $filhos = New-Object 'System.Collections.Generic.List[System.Xml.XmlNode]'
    foreach ($no in $recursos.ChildNodes) { if ($no.NodeType -eq 'Element') { $filhos.Add($no) } }
    if ($filhos.Count -eq 1 -and $filhos[0].LocalName -eq 'ResourceDictionary' -and -not $filhos[0].HasAttribute('Key', $nsXaml)) {
        $rd = $filhos[0]
    } else {
        # Recursos soltos viram itens de um ResourceDictionary que também mescla os do app
        $rd = New-Dicionario $doc ''
        $soltos = New-Object 'System.Collections.Generic.List[System.Xml.XmlNode]'
        foreach ($no in $recursos.ChildNodes) { $soltos.Add($no) }
        foreach ($filho in $soltos) { [void]$rd.AppendChild($recursos.RemoveChild($filho)) }
        [void]$recursos.AppendChild($rd)
    }
    $mesclados = $null
    foreach ($no in $rd.ChildNodes) { if ($no.NodeType -eq 'Element' -and $no.LocalName -eq 'ResourceDictionary.MergedDictionaries') { $mesclados = $no; break } }
    if (-not $mesclados) {
        $mesclados = $doc.CreateElement('ResourceDictionary.MergedDictionaries', $ns)
        [void]$rd.PrependChild($mesclados)
    }
    # Os do app vêm antes: os da própria tela continuam valendo por cima
    for ($i = $dicionarios.Count - 1; $i -ge 0; $i--) { [void]$mesclados.PrependChild($dicionarios[$i]) }
}

$umArquivo = $Tela.Count -eq 1 -and $Saida -like '*.png'
$pastaSaida = if ($umArquivo) { Split-Path -Parent ([IO.Path]::GetFullPath($Saida)) } else { $Saida }
[void](New-Item -ItemType Directory -Force $pastaSaida)
$falhas = 0

$itens = foreach ($modo in $Tema) { foreach ($caminho in $Tela) { [pscustomobject]@{ Caminho = $caminho; Tema = $modo } } }
foreach ($item in $itens) {
    $caminho = $item.Caminho
    $sufixo = if ($item.Tema -eq 'Padrao') { '' } else { '-' + $item.Tema.ToLowerInvariant() }
    $nome = [IO.Path]::GetFileNameWithoutExtension($caminho) + $sufixo
    $arquivoPng = if ($umArquivo) { [IO.Path]::ChangeExtension($Saida, $null).TrimEnd('.') + "$sufixo.png" } else { Join-Path $Saida "$nome.png" }
    try {
        Set-Tema $item.Tema
        $doc = Read-Xaml $caminho $assemblyTela
        $larguraDesenho = $doc.DocumentElement.GetAttribute('DesignWidth', $nsDesign)
        $alturaDesenho = $doc.DocumentElement.GetAttribute('DesignHeight', $nsDesign)
        Clear-CodeBehind $doc (-not $SemExemplo)
        Add-DicionariosNaRaiz $doc (Get-DicionariosDoApp $doc)

        $relativo = $caminho.Substring($dirProjeto.Length).Trim('\').Replace('\', '/')
        $contexto = New-Object System.Windows.Markup.ParserContext
        $contexto.BaseUri = New-Object Uri("pack://application:,,,/$assemblyTela;component/$relativo")
        $fluxo = New-Object IO.MemoryStream (, [Text.Encoding]::UTF8.GetBytes($doc.OuterXml))
        $t = [Windows.Markup.XamlReader]::Load($fluxo, $contexto)

        if ($t -is [System.Windows.Window]) {
            $janela = $t
        } else {
            if ([double]::IsNaN($t.Width)) { $t.Width = if ($larguraDesenho) { [double]$larguraDesenho } else { $Largura } }
            if ([double]::IsNaN($t.Height)) { $t.Height = if ($alturaDesenho) { [double]$alturaDesenho } else { $Altura } }
            $t.HorizontalAlignment = 'Left'; $t.VerticalAlignment = 'Top'
            $janela = New-Object System.Windows.Window
            $janela.SizeToContent = 'WidthAndHeight'
            $janela.Content = $t
        }
        $janela.WindowStartupLocation = 'Manual'
        $janela.Left = -10000; $janela.Top = 0
        $janela.Topmost = $false
        $janela.ShowActivated = $false; $janela.ShowInTaskbar = $false
        $janela.Show()

        if ($Preparar) { Invoke-Expression $Preparar }

        $janela.UpdateLayout()
        $quadro = New-Object System.Windows.Threading.DispatcherFrame
        [System.Windows.Threading.Dispatcher]::CurrentDispatcher.BeginInvoke([System.Windows.Threading.DispatcherPriority]::ContextIdle, [Action]{ $quadro.Continue = $false }) | Out-Null
        [System.Windows.Threading.Dispatcher]::PushFrame($quadro)

        $conteudo = $janela.Content
        # A margem entra no tamanho: as janelas sem borda reservam margem para a sombra
        $larguraImagem = [Math]::Max(1, $conteudo.ActualWidth + $conteudo.Margin.Left + $conteudo.Margin.Right)
        $alturaImagem = [Math]::Max(1, $conteudo.ActualHeight + $conteudo.Margin.Top + $conteudo.Margin.Bottom)
        $bmp = New-Object System.Windows.Media.Imaging.RenderTargetBitmap([int]$larguraImagem, [int]$alturaImagem, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
        $bmp.Render($conteudo)
        $codificador = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
        $codificador.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($bmp))
        $arquivo = [IO.File]::Create($arquivoPng); $codificador.Save($arquivo); $arquivo.Close()
        $janela.Close()
        Write-Output "OK $nome -> $arquivoPng"
    } catch {
        # A causa mais interna nomeia a chave ou o elemento; a linha vem da XamlParseException
        $e = $_.Exception; $linha = $null
        while ($e) {
            if ($e -is [System.Windows.Markup.XamlParseException] -and $e.LineNumber -gt 0 -and -not $linha) { $linha = $e.LineNumber }
            if (-not $e.InnerException) { break }
            $e = $e.InnerException
        }
        $onde = if ($linha) { " (linha $linha)" } else { '' }
        Write-Output "ERRO $nome$onde`: $($e.Message)"
        try { if ($janela) { $janela.Close() } } catch { }
        $falhas++
    }
    $janela = $null
}
exit $falhas

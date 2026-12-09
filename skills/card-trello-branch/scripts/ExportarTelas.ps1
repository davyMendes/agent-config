<#
    Exporta as janelas/controles XAML alterados entre a base e o HEAD, prontos para o RenderizarTela.ps1.

    Uso (Windows PowerShell 5.1 ou pwsh):
      powershell.exe -NoProfile -ExecutionPolicy Bypass -File ExportarTelas.ps1 -Base <commit> -Saida <pasta> [-Repo <pasta do repo>]

    Gera <Saida>\antes\<Tela>.xaml (versão da base) e <Saida>\depois\<Tela>.xaml (versão do HEAD), e:
      - troca WindowState="Maximized" por Width="1366" Height="768" na raiz (o render não desenha janela maximizada);
      - converte ResourceDictionary Source relativo ("CartaoDeMesa.xaml") em pack URI do assembly do projeto;
      - ignora App.xaml e arquivos cuja raiz é ResourceDictionary (lista-os como DEPENDENCIA).

    Saída:
      PROJETO <csproj> | ASSEMBLY <nome> | BIN <pasta do build mais novo> (<data>) [| AVISO ...]
      TELA <M|A|D> <Tela> | antes: <xaml ou -> | depois: <xaml ou -> | projeto: <csproj>
      DEPENDENCIA <caminho>   (dicionário alterado que as telas usam)
#>
param(
    [Parameter(Mandatory = $true)][string]$Base,
    [Parameter(Mandatory = $true)][string]$Saida,
    [string]$Repo = ''
)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$utf8Bom = New-Object Text.UTF8Encoding($true)
if (-not $Repo) { $Repo = (Get-Location).Path }

function Invoke-GitBytes([string[]]$argumentos) {
    $psi = New-Object Diagnostics.ProcessStartInfo 'git'
    $psi.Arguments = (@('-C', "`"$Repo`"", '-c', 'core.quotepath=false') + ($argumentos | ForEach-Object { "`"$_`"" })) -join ' '
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $p = [Diagnostics.Process]::Start($psi)
    $ms = New-Object IO.MemoryStream
    $p.StandardOutput.BaseStream.CopyTo($ms)
    $erro = $p.StandardError.ReadToEnd()
    $p.WaitForExit()
    if ($p.ExitCode -ne 0) { throw "git $($argumentos -join ' '): $erro" }
    return , $ms.ToArray()
}
function Invoke-GitTexto([string[]]$argumentos) {
    $bytes = Invoke-GitBytes $argumentos
    return (New-Object Text.UTF8Encoding($false)).GetString($bytes).TrimStart([char]0xFEFF)
}

function Find-Projeto([string]$caminhoAbsoluto) {
    $dir = Split-Path -Parent $caminhoAbsoluto
    while ($dir) {
        if (Test-Path -LiteralPath $dir) {
            $csproj = Get-ChildItem -LiteralPath $dir -Filter *.csproj -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -notlike '*_wpftmp.csproj' } | Select-Object -First 1
            if ($csproj) { return $csproj }
        }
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

function Get-RaizXaml([string]$texto) {
    # primeiro elemento depois de declaração XML e comentários
    $semComentario = [regex]::Replace($texto, '<!--.*?-->', '', 'Singleline')
    $m = [regex]::Match($semComentario, '<(?![?!])([\w:.]+)')
    if (-not $m.Success) { return '' }
    $nome = $m.Groups[1].Value
    if ($nome.Contains(':')) { $nome = $nome.Split(':')[-1] }
    return $nome
}

function Set-AtributoRaiz([string]$tagRaiz, [string]$atributo, [string]$valor) {
    $padrao = '(?<=\s)' + [regex]::Escape($atributo) + '="[^"]*"'
    if ([regex]::IsMatch($tagRaiz, $padrao)) { return [regex]::Replace($tagRaiz, $padrao, "$atributo=`"$valor`"") }
    return [regex]::Replace($tagRaiz, '(\s*/?>)$', " $atributo=`"$valor`"`$1")
}

function Convert-XamlParaRender([string]$texto, [string]$caminhoOriginal, $csproj, [string]$assembly) {
    # 1) janela maximizada -> 1366x768
    $mRaiz = [regex]::Match($texto, '<(?![?!])[\w:.]+\b[^>]*>', 'Singleline')
    if ($mRaiz.Success -and $mRaiz.Value -match '(?<=\s)WindowState="Maximized"') {
        $tag = [regex]::Replace($mRaiz.Value, '\s+WindowState="Maximized"', '')
        $tag = Set-AtributoRaiz $tag 'Width' '1366'
        $tag = Set-AtributoRaiz $tag 'Height' '768'
        $texto = $texto.Substring(0, $mRaiz.Index) + $tag + $texto.Substring($mRaiz.Index + $mRaiz.Length)
    }
    # 2) ResourceDictionary Source relativo -> pack URI do assembly
    if ($csproj) {
        $dirTela = Split-Path -Parent $caminhoOriginal
        $dirProjeto = $csproj.DirectoryName.TrimEnd('\') + '\'
        $texto = [regex]::Replace($texto, '(?<=<ResourceDictionary\s[^>]*?Source=")(?!/|pack:|[\w.]+;component)([^"{]+\.xaml)(?=")', {
                param($m)
                $absoluto = [IO.Path]::GetFullPath((Join-Path $dirTela ($m.Groups[1].Value -replace '/', '\')))
                if (-not $absoluto.StartsWith($dirProjeto, [StringComparison]::OrdinalIgnoreCase)) { return $m.Value }
                return "/$assembly;component/" + ($absoluto.Substring($dirProjeto.Length) -replace '\\', '/')
            })
    }
    return $texto
}

$raiz = (Invoke-GitTexto @('rev-parse', '--show-toplevel')).Trim() -replace '/', '\'
$listaDiff = Invoke-GitTexto @('diff', '--name-status', '--no-renames', "$Base..HEAD", '--', '*.xaml')
$pastaAntes = Join-Path $Saida 'antes'
$pastaDepois = Join-Path $Saida 'depois'
New-Item -ItemType Directory -Force $pastaAntes, $pastaDepois | Out-Null

$usados = @{}
$projetos = @{}
$telas = New-Object System.Collections.ArrayList
foreach ($linha in ($listaDiff -split "`n" | Where-Object { $_.Trim() })) {
    $partes = $linha.Trim() -split "`t"
    $status = $partes[0].Substring(0, 1)
    $relativo = $partes[1]
    $absoluto = Join-Path $raiz ($relativo -replace '/', '\')
    $nomeArquivo = [IO.Path]::GetFileNameWithoutExtension($relativo)
    if ($nomeArquivo -eq 'App') { continue }

    $textoAntes = $null; $textoDepois = $null
    if ($status -ne 'A') { $textoAntes = Invoke-GitTexto @('show', "$($Base):$relativo") }
    if ($status -ne 'D') { $textoDepois = Invoke-GitTexto @('show', "HEAD:$relativo") }
    $referencia = if ($textoDepois) { $textoDepois } else { $textoAntes }
    if ((Get-RaizXaml $referencia) -eq 'ResourceDictionary') { Write-Output "DEPENDENCIA $relativo"; continue }

    $csproj = Find-Projeto $absoluto
    $assembly = if ($csproj) { Get-NomeAssembly $csproj } else { '' }
    if ($csproj) { $projetos[$csproj.FullName] = @($csproj, $assembly) }

    $nome = $nomeArquivo; $n = 2
    while ($usados.ContainsKey($nome)) { $nome = "$nomeArquivo-$n"; $n++ }
    $usados[$nome] = $true

    $saidaAntes = '-'; $saidaDepois = '-'
    if ($textoAntes) {
        $saidaAntes = Join-Path $pastaAntes "$nome.xaml"
        [IO.File]::WriteAllText($saidaAntes, (Convert-XamlParaRender $textoAntes $absoluto $csproj $assembly), $utf8Bom)
    }
    if ($textoDepois) {
        $saidaDepois = Join-Path $pastaDepois "$nome.xaml"
        [IO.File]::WriteAllText($saidaDepois, (Convert-XamlParaRender $textoDepois $absoluto $csproj $assembly), $utf8Bom)
    }
    $projetoTexto = if ($csproj) { $csproj.FullName } else { '(sem .csproj)' }
    [void]$telas.Add("TELA $status $nome | antes: $saidaAntes | depois: $saidaDepois | projeto: $projetoTexto")
}

$dataUltimoCommit = [DateTime]::Parse((Invoke-GitTexto @('log', '-1', '--format=%cI', 'HEAD')).Trim())
foreach ($item in $projetos.Values) {
    $csproj = $item[0]; $assembly = $item[1]
    $bin = Join-Path $csproj.DirectoryName 'bin'
    $build = $null
    if (Test-Path -LiteralPath $bin) {
        $build = Get-ChildItem -LiteralPath $bin -Recurse -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -eq "$assembly.exe" -or $_.Name -eq "$assembly.dll" } |
            Sort-Object LastWriteTime -Descending | Select-Object -First 1
    }
    if ($build) {
        $aviso = if ($build.LastWriteTime -lt $dataUltimoCommit) { ' | AVISO build mais antigo que o último commit: compile antes de renderizar' } else { '' }
        Write-Output ("PROJETO {0} | ASSEMBLY {1} | BIN {2} ({3:dd/MM/yyyy HH:mm}){4}" -f $csproj.FullName, $assembly, $build.DirectoryName, $build.LastWriteTime, $aviso)
    }
    else {
        Write-Output ("PROJETO {0} | ASSEMBLY {1} | BIN (nenhum build encontrado: compile antes de renderizar)" -f $csproj.FullName, $assembly)
    }
}
if ($telas.Count -eq 0) { Write-Output 'NENHUMA TELA alterada (só dicionários ou nenhum .xaml)' }
$telas | ForEach-Object { Write-Output $_ }

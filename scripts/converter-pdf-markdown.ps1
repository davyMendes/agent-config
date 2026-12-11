<#
.SYNOPSIS
    Converte um PDF (Nota Tecnica, manual, leiaute) em Markdown compacto com o Docling.

.DESCRIPTION
    Roda o Docling instalado em %USERPROFILE%\.venvs\docling, sem imagens embutidas, e:
      - remove os marcadores de imagem;
      - remove os espacos de alinhamento das tabelas (reduz o arquivo pela metade);
      - junta linhas em branco repetidas;
      - grava um cabecalho com o PDF de origem, a versao do Docling e a data.
    O resultado e o texto integral do PDF para consulta. O PDF continua sendo a fonte
    oficial: a conversao pode fundir colunas vizinhas de tabela.

.PARAMETER Pdf
    Caminho do PDF.

.PARAMETER Saida
    Arquivo .md de saida. Se omitido, grava na pasta docs\ do diretorio atual (ou no proprio
    diretorio atual, se nao houver docs\), com o nome montado a partir do PDF:
      NFe_NT_2026.008_v1.02_RTC_ValorLiquido.pdf -> NT-2026.008-v1.02-texto-integral.md
      Manual SiTef.pdf                           -> Manual-SiTef-texto-integral.md

.PARAMETER Sobrescrever
    Permite substituir um .md ja existente.

.EXAMPLE
    # Na raiz do projeto que vai receber o .md:
    & "C:\Davy\Projetos\C#\agent-config\scripts\converter-pdf-markdown.ps1" "$env:USERPROFILE\Downloads\NFe_NT_2026.008_v1.02_RTC_ValorLiquido.pdf"
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Pdf,

    [string]$Saida,

    [switch]$Sobrescrever
)

$ErrorActionPreference = 'Stop'

$venv = Join-Path $env:USERPROFILE '.venvs\docling'
$docling = Join-Path $venv 'Scripts\docling.exe'
$python = Join-Path $venv 'Scripts\python.exe'

if (-not (Test-Path $docling)) {
    throw "Docling nao encontrado em $venv. Instale com:`n  python -m venv `"$venv`"`n  & `"$python`" -m pip install docling"
}

$pdfInfo = Get-Item -LiteralPath $Pdf
if ($pdfInfo.Extension -ne '.pdf') {
    throw "O arquivo informado nao e um PDF: $($pdfInfo.FullName)"
}

$diretorioAtual = (Get-Location).ProviderPath

if (-not $Saida) {
    # NT_2026.011.v_1_0, NFe_NT_2026.008_v1.02, NT2026.010_v1_10 -> NT-2026.011-v1.0 ...
    $m = [regex]::Match($pdfInfo.BaseName, 'NT[\s_]?(\d{4}\.\d{3})[\s._]*v[\s._]*(\d+)[._](\d+)', 'IgnoreCase')
    if ($m.Success) {
        $nome = 'NT-{0}-v{1}.{2}-texto-integral.md' -f $m.Groups[1].Value, $m.Groups[2].Value, $m.Groups[3].Value
    }
    else {
        $nome = ([regex]::Replace($pdfInfo.BaseName.Trim(), '[\s-]+', '-')) + '-texto-integral.md'
    }

    $pastaDocs = Join-Path $diretorioAtual 'docs'
    $pastaSaida = if (Test-Path -LiteralPath $pastaDocs -PathType Container) { $pastaDocs } else { $diretorioAtual }
    $Saida = Join-Path $pastaSaida $nome
}
elseif (-not [IO.Path]::IsPathRooted($Saida)) {
    # [IO.Path]::GetFullPath usaria o diretorio do processo, que pode diferir do Set-Location.
    $Saida = Join-Path $diretorioAtual $Saida
}

$Saida = [IO.Path]::GetFullPath($Saida)
if (-not (Test-Path -LiteralPath (Split-Path $Saida -Parent) -PathType Container)) {
    throw "A pasta de saida nao existe: $(Split-Path $Saida -Parent)"
}
if ((Test-Path $Saida) -and -not $Sobrescrever) {
    throw "Ja existe $Saida. Use -Sobrescrever para substituir."
}

$temp = Join-Path ([IO.Path]::GetTempPath()) ('docling-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $temp | Out-Null

try {
    Write-Host "Convertendo $($pdfInfo.Name) (pode levar alguns minutos)..."
    $cronometro = [Diagnostics.Stopwatch]::StartNew()
    & $docling $pdfInfo.FullName --to md --image-export-mode placeholder --output $temp 2>&1 |
        Where-Object { "$_" -match 'ERROR|Finished converting' } |
        ForEach-Object { Write-Host "  $_" }
    if ($LASTEXITCODE -ne 0) {
        throw "O Docling terminou com codigo $LASTEXITCODE."
    }

    $gerado = Get-ChildItem -LiteralPath $temp -Filter '*.md' | Select-Object -First 1
    if (-not $gerado) {
        throw "O Docling nao gerou o arquivo .md."
    }

    $versaoDocling = (& $python -c "import importlib.metadata as m; print(m.version('docling'))").Trim()
    $linhas = [IO.File]::ReadAllLines($gerado.FullName, [Text.Encoding]::UTF8)

    $resultado = New-Object System.Collections.Generic.List[string]
    $resultado.Add("<!-- Texto integral de $($pdfInfo.Name),")
    $resultado.Add("     convertido do PDF com Docling $versaoDocling em $(Get-Date -Format 'dd/MM/yyyy') (agent-config/scripts/converter-pdf-markdown.ps1).")
    $resultado.Add('     Conversao automatica: colunas vizinhas de tabela podem sair fundidas e textos que continuam')
    $resultado.Add('     na pagina seguinte podem cair na linha de baixo. Conferir no PDF antes de decidir. -->')
    $resultado.Add('')

    $anteriorEmBranco = $true
    foreach ($linha in $linhas) {
        if ($linha -eq '<!-- image -->') { continue }

        if ($linha.StartsWith('|')) {
            $linha = [regex]::Replace($linha, ' {2,}', ' ')
            $linha = [regex]::Replace($linha, '-{3,}', '---')
        }

        $emBranco = [string]::IsNullOrWhiteSpace($linha)
        if ($emBranco -and $anteriorEmBranco) { continue }
        $resultado.Add($linha)
        $anteriorEmBranco = $emBranco
    }

    while ($resultado.Count -gt 0 -and [string]::IsNullOrWhiteSpace($resultado[$resultado.Count - 1])) {
        $resultado.RemoveAt($resultado.Count - 1)
    }

    $texto = ($resultado -join "`r`n") + "`r`n"
    [IO.File]::WriteAllText($Saida, $texto, (New-Object System.Text.UTF8Encoding($false)))

    $tamanho = (Get-Item -LiteralPath $Saida).Length
    Write-Host ("Gerado {0} ({1:N0} KB, ~{2:N0} tokens) em {3:N0} s." -f $Saida, ($tamanho / 1KB), ($texto.Length / 3.5), $cronometro.Elapsed.TotalSeconds)
}
finally {
    Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
}

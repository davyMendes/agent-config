<#
    Monta uma imagem por tela com ANTES e DEPOIS, a partir de <Pasta>\png\antes e <Pasta>\png\depois.

    Uso:
      powershell.exe -NoProfile -ExecutionPolicy Bypass -File MontarAntesDepois.ps1 -Pasta <pasta> [-Ordem "TelaA,TelaB"]

    -Ordem   nomes (sem .png) na ordem dos anexos; a primeira imagem vira a capa do card. Os demais vêm em ordem alfabética.
    Lado a lado quando a soma das larguras cabe em ~2200 px; empilhado quando a tela é larga.
    Tela só em depois sai como "DEPOIS (tela nova)"; só em antes, como "ANTES (tela removida)".
    Saída: <Pasta>\card\NN-<Tela>.png e uma linha "OK <png> (LxA)" por imagem.
#>
param(
    [Parameter(Mandatory = $true)][string]$Pasta,
    [string]$Ordem = '',
    [int]$LarguraMaxima = 2200
)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
Add-Type -AssemblyName System.Drawing

$pastaAntes = Join-Path $Pasta 'png\antes'
$pastaDepois = Join-Path $Pasta 'png\depois'
$saida = Join-Path $Pasta 'card'
New-Item -ItemType Directory -Force $saida | Out-Null
Get-ChildItem -LiteralPath $saida -Filter '*.png' -ErrorAction SilentlyContinue | Remove-Item -Force

$fonte = New-Object System.Drawing.Font('Segoe UI', 22, [System.Drawing.FontStyle]::Bold)
$corAntes = [System.Drawing.Color]::FromArgb(120, 120, 120)
$corDepois = [System.Drawing.Color]::FromArgb(22, 163, 74)
$faixa = 56; $espaco = 30; $margem = 20

$nomes = New-Object System.Collections.Generic.List[string]
foreach ($pasta in $pastaAntes, $pastaDepois) {
    if (Test-Path -LiteralPath $pasta) {
        Get-ChildItem -LiteralPath $pasta -Filter '*.png' | ForEach-Object {
            if (-not $nomes.Contains($_.BaseName)) { $nomes.Add($_.BaseName) }
        }
    }
}
$ordenados = New-Object System.Collections.Generic.List[string]
foreach ($n in ($Ordem -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })) {
    if ($nomes.Contains($n) -and -not $ordenados.Contains($n)) { $ordenados.Add($n) }
}
$nomes | Sort-Object | ForEach-Object { if (-not $ordenados.Contains($_)) { $ordenados.Add($_) } }

$indice = 0
foreach ($nome in $ordenados) {
    $indice++
    $partes = New-Object System.Collections.ArrayList
    $arqAntes = Join-Path $pastaAntes "$nome.png"
    $arqDepois = Join-Path $pastaDepois "$nome.png"
    $temAntes = Test-Path -LiteralPath $arqAntes
    $temDepois = Test-Path -LiteralPath $arqDepois
    if ($temAntes) {
        $rotulo = if ($temDepois) { 'ANTES' } else { 'ANTES (tela removida)' }
        [void]$partes.Add([pscustomobject]@{ Rotulo = $rotulo; Img = [System.Drawing.Image]::FromFile($arqAntes); Cor = $corAntes })
    }
    if ($temDepois) {
        $rotulo = if ($temAntes) { 'DEPOIS' } else { 'DEPOIS (tela nova)' }
        [void]$partes.Add([pscustomobject]@{ Rotulo = $rotulo; Img = [System.Drawing.Image]::FromFile($arqDepois); Cor = $corDepois })
    }

    [int]$somaLarguras = 0; [int]$maxLargura = 0; [int]$maxAltura = 0; [int]$somaAlturas = 0
    foreach ($p in $partes) {
        $somaLarguras += $p.Img.Width; $somaAlturas += $p.Img.Height + $faixa
        if ($p.Img.Width -gt $maxLargura) { $maxLargura = $p.Img.Width }
        if ($p.Img.Height -gt $maxAltura) { $maxAltura = $p.Img.Height }
    }
    $empilhar = ($partes.Count -gt 1) -and (($somaLarguras + $espaco + 2 * $margem) -gt $LarguraMaxima)
    if ($empilhar) {
        [int]$largura = $maxLargura + 2 * $margem
        [int]$altura = $somaAlturas + $espaco * ($partes.Count - 1) + 2 * $margem
    }
    else {
        [int]$largura = $somaLarguras + $espaco * ($partes.Count - 1) + 2 * $margem
        [int]$altura = $maxAltura + $faixa + 2 * $margem
    }

    $bmp = New-Object System.Drawing.Bitmap -ArgumentList $largura, $altura
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.Clear([System.Drawing.Color]::White)
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    [int]$x = $margem; [int]$y = $margem
    foreach ($p in $partes) {
        $pincel = New-Object System.Drawing.SolidBrush -ArgumentList $p.Cor
        $g.DrawString($p.Rotulo, $fonte, $pincel, [single]$x, [single]$y)
        $g.DrawImage($p.Img, $x, $y + $faixa, $p.Img.Width, $p.Img.Height)
        if ($empilhar) { $y += $p.Img.Height + $faixa + $espaco } else { $x += $p.Img.Width + $espaco }
        $pincel.Dispose(); $p.Img.Dispose()
    }
    $g.Dispose()
    $destino = Join-Path $saida ('{0:00}-{1}.png' -f $indice, $nome)
    $bmp.Save($destino, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    Write-Output "OK $destino ($largura x $altura)"
}
if ($indice -eq 0) { Write-Output "NENHUMA imagem em $pastaAntes ou $pastaDepois" }

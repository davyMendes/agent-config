# Modelo de -Preparar para o RenderizarTela.ps1 (aplicar-leiaute-v3).
# Executado com ponto (dot-source) no escopo do render: $t = raiz carregada, $janela = janela.
# Regras:
#   - MESMOS dados no antes e no depois; o script roda nas duas versões, então teste com FindName e ignore o que não existir.
#   - Prefixe as variáveis com $prep: nomes como $nome, $tela, $arquivo sobrescrevem variáveis do render.
#   - Tipos internos do app não são acessíveis; crie classes públicas com Add-Type, protegidas contra recompilação.
#   - Tipos públicos do app (ex.: DesignData) saem do assembly já carregado, por reflexão.

if (-not ('PrepItemExemplo' -as [type])) {
    Add-Type -TypeDefinition @"
public class PrepContexto {
    public int Altura { get; set; }
    public int Largura { get; set; }
    public int TamanhoTexto { get; set; }
    public decimal ValorTotal { get; set; }
}
public class PrepItemExemplo {
    public int Codigo { get; set; }
    public string Nome { get; set; }
}
"@
}

$prepCtx = New-Object PrepContexto -Property @{ Altura = 124; Largura = 150; TamanhoTexto = 12; ValorTotal = 700 }

$prepItens = New-Object 'System.Collections.Generic.List[PrepItemExemplo]'
$prepNomes = 'MARIA', 'JOAO', 'CARLOS', 'ANA PAULA', 'PEDRO', 'FERNANDA'
for ($prepI = 0; $prepI -lt $prepNomes.Count; $prepI++) {
    $prepItens.Add((New-Object PrepItemExemplo -Property @{ Codigo = $prepI + 1; Nome = $prepNomes[$prepI] }))
}

# Lista pública de exemplo do próprio app (DesignData), quando existir:
# $prepAsm = [AppDomain]::CurrentDomain.GetAssemblies() | Where-Object { $_.GetName().Name -eq 'JRPDV' } | Select-Object -First 1
# $prepTipo = $prepAsm.GetType('<Namespace>.DesignData.<Classe>')
# $prepMesas = $prepTipo.GetProperty('Mesas').GetValue($null)

# DataContext por elemento (o code-behind costuma atribuir em elementos, não na janela)
foreach ($prepAlvo in 'BdTotalizadores', 'BdConfiguracao') {
    $prepEl = $t.FindName($prepAlvo); if ($prepEl) { $prepEl.DataContext = $prepCtx }
}
# Listas
foreach ($prepAlvo in 'ListaDeItens', 'GradeItens') {
    $prepEl = $t.FindName($prepAlvo); if ($prepEl) { $prepEl.ItemsSource = $prepItens }
}
# Estado de uso normal: esconda o "Carregando...", mostre painéis que o code-behind liga
$prepEl = $t.FindName('AvisoCarregando'); if ($prepEl) { $prepEl.Visibility = 'Collapsed' }
# $prepEl = $t.FindName('PainelX'); if ($prepEl) { $prepEl.Visibility = 'Visible' }
# Textos coerentes com a lista (ex.: o "atual" deve existir na grade)
# $prepEl = $t.FindName('TbAtual'); if ($prepEl) { $prepEl.Text = '1 - MARIA' }

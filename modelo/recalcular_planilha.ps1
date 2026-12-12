# Abre a planilha gerada pelo R no Excel, calcula todas as formulas, confere erros e salva com o nome final.
# Uso (chamado pelo gerar_planilha_dados_hefa.R):
#   powershell -NoProfile -ExecutionPolicy Bypass -File recalcular_planilha.ps1 -Origem <xlsx temporario> -Destino <xlsx final>
# Nao sobrescreve: se o destino existir, para. Exige Excel instalado (o mesmo que o gdxxrw usa).
param([Parameter(Mandatory = $true)][string]$Origem, [Parameter(Mandatory = $true)][string]$Destino)

$ErrorActionPreference = "Stop"
if (Test-Path -LiteralPath $Destino) { throw "Destino ja existe: $Destino" }
$excel = New-Object -ComObject Excel.Application
$excel.Visible = $false
$excel.DisplayAlerts = $false
try {
    $wb = $excel.Workbooks.Open($Origem)
    $excel.CalculateFull()
    # Confere celulas com erro (#NOME?, #REF!, #DIV/0! ...) em todas as abas.
    # SpecialCells(-4123 = formulas, 16 = erros) falha quando nao ha nenhuma celula com erro.
    $erros = @()
    foreach ($ws in $wb.Worksheets) {
        try { $comErro = $ws.UsedRange.SpecialCells(-4123, 16) } catch { $comErro = $null }
        if ($comErro) {
            foreach ($c in $comErro.Cells) { $erros += "$($ws.Name)!$($c.Address($false, $false)) [$($c.Formula)]" }
        }
    }
    if ($erros.Count -gt 0) { $wb.Close($false); throw ("Formulas com erro:`n" + ($erros -join "`n")) }
    # Cor das abas por grupo: forte na aba-indice (1_, 2_, 3_, 9_), clara nas abas do grupo; azul no guia.
    function Converter-Cor([string]$hex) { $r = [Convert]::ToInt32($hex.Substring(0,2),16); $g = [Convert]::ToInt32($hex.Substring(2,2),16); $b = [Convert]::ToInt32($hex.Substring(4,2),16); $r + 256*$g + 65536*$b }
    $cores = [ordered]@{ '^(leia_me|dicionario|0\.)' = '9DC3E6'; '^1_' = 'FFC000'; '^1\.' = 'FFE699'; '^2_' = '70AD47'; '^2\.' = 'C6E0B4';
                         '^3_' = 'ED7D31'; '^3\.' = 'F8CBAD'; '^9_' = '7F7F7F'; '^9\.' = 'D9D9D9' }
    foreach ($ws in $wb.Worksheets) {
        foreach ($padrao in $cores.Keys) { if ($ws.Name -match $padrao) { $ws.Tab.Color = Converter-Cor $cores[$padrao]; break } }
    }
    $wb.Worksheets.Item(1).Activate()
    $wb.SaveAs($Destino, 51)   # 51 = xlsx
    $wb.Close($false)
    Write-Output "Planilha calculada e salva: $Destino"
}
finally {
    $excel.Quit()
    [void][Runtime.InteropServices.Marshal]::ReleaseComObject($excel)
}

# Roda o M7 com HEFA (v3) numa pasta nova, sem sobrescrever rodadas anteriores.
# Uso (PowerShell, nesta pasta):  .\executar.ps1             (GAMS 54 padrao ou o gams do PATH)
#                                 .\executar.ps1 -Gams "C:\GAMS\54\gams.exe"
#                                 .\executar.ps1 -SoCompilar    (confere a sintaxe, sem resolver)
# Cria ..\resultados\<data UTC>\, copia o codigo e as duas planilhas e roda o GAMS la.
# Exige Excel instalado (o gdxxrw le IO_M7.xlsx e Dados_HEFA). Feche as planilhas antes de rodar.
# Licenca de rede: um GAMS por vez. Nao interromper a rodada (a licenca fica presa por minutos).
param([string]$Gams = "", [switch]$SoCompilar)

$ErrorActionPreference = "Stop"
$aqui = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $Gams) {
    $cmd = Get-Command gams -ErrorAction SilentlyContinue
    $Gams = if (Test-Path "C:\GAMS\54\gams.exe") { "C:\GAMS\54\gams.exe" } elseif ($cmd) { $cmd.Source } else { "" }
}
if (-not $Gams -or -not (Test-Path -LiteralPath $Gams)) { throw "GAMS nao encontrado. Informe -Gams com o caminho do gams.exe." }
if (Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match '^gams' }) {
    throw "Ja existe um GAMS em execucao (licenca de rede: um por vez). Aguarde e rode de novo."
}

$stamp = (Get-Date).ToUniversalTime().ToString("yyyyMMddTHHmmssZ")
$dest = Join-Path (Split-Path -Parent $aqui) ("resultados\" + $stamp + $(if ($SoCompilar) { "_compilacao" } else { "" }))
if (Test-Path -LiteralPath $dest) { throw "Pasta de rodada ja existe: $dest" }
New-Item -ItemType Directory -Path $dest | Out-Null

$arquivos = "M7_HEFA_GAMS.gms", "rodar_hefa.inc", "hefa_resultados.inc", "hefa_relatorio.inc",
            "exportar_relatorio.ps1", "IO_M7.xlsx", "Dados_HEFA_20261210.xlsx"
foreach ($a in $arquivos) { Copy-Item -LiteralPath (Join-Path $aqui $a) -Destination $dest }

$args_gams = @("M7_HEFA_GAMS.gms", "lo=2", "lf=M7_HEFA.log", "o=M7_HEFA.lst", "threads=1")
if ($SoCompilar) { $args_gams += "action=c" }
Write-Output "Rodada em: $dest"
$inicio = Get-Date
Push-Location -LiteralPath $dest
try { & $Gams @args_gams; $rc = $LASTEXITCODE }
finally { Pop-Location }
$min = [Math]::Round(((Get-Date) - $inicio).TotalMinutes, 1)
Write-Output "GAMS terminou com codigo $rc em $min min."
if ($rc -ne 0) { Write-Output "Erro: conferir M7_HEFA.lst (procure ****) e M7_HEFA.log na pasta da rodada." }
Get-ChildItem -LiteralPath $dest | Select-Object Name, Length | Format-Table -AutoSize | Out-String | Write-Output
exit $rc

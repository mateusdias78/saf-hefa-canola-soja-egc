# Converte o relatorio HTML gerado pelo GAMS em .pdf.
# 1a opcao: Microsoft Edge em modo invisivel (headless) - nao abre janela nem aviso.
# Reserva: Word instalado (pode mostrar a janela "Publicando" durante a conversao).
# Uso (chamado pela secao 14 do modelo):
#   powershell -NoProfile -ExecutionPolicy Bypass -File "exportar_relatorio.ps1" "M2_relatorio_resultados.html"
param([Parameter(Mandatory = $true)][string]$Html)

$src = Resolve-Path -LiteralPath $Html -ErrorAction SilentlyContinue
if (-not $src) { Write-Output "Relatorio HTML nao encontrado: $Html"; exit 0 }
$src = $src.Path
$pdf = [IO.Path]::ChangeExtension($src, '.pdf')
$antes = if (Test-Path -LiteralPath $pdf) { (Get-Item -LiteralPath $pdf).LastWriteTimeUtc } else { [datetime]::MinValue }

# 1) Edge headless
$edge = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
          "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
if ($edge) {
    $uri = ([Uri]$src).AbsoluteUri
    Start-Process -FilePath $edge -WindowStyle Hidden -Wait -ArgumentList @(
        "--headless=new", "--disable-gpu", "--no-pdf-header-footer", "--print-to-pdf=`"$pdf`"", $uri)
    if ((Test-Path -LiteralPath $pdf) -and (Get-Item -LiteralPath $pdf).LastWriteTimeUtc -gt $antes) {
        Write-Output "Relatorio gerado (Edge): $pdf"; exit 0
    }
    Write-Output "Edge nao gerou o PDF (talvez o PDF esteja aberto); tentando pelo Word."
}

# 2) Reserva: Word
$word = $null
try {
    $word = New-Object -ComObject Word.Application
    $word.Visible = $false
    $word.DisplayAlerts = 0
    $doc = $word.Documents.Open($src, $false, $true)
    $doc.ActiveWindow.View.Type = 3          # layout de impressao
    $doc.SaveAs2($pdf, 17)                   # 17 = PDF
    $doc.Close(0)
    Write-Output "Relatorio gerado (Word): $pdf"
}
catch {
    Write-Output "Nao foi possivel gerar o PDF (PDF aberto em outro programa?): $($_.Exception.Message)"
    Write-Output "O relatorio continua disponivel em: $src"
}
finally {
    if ($word) { $word.Quit(); [void][Runtime.InteropServices.Marshal]::ReleaseComObject($word) }
}
exit 0

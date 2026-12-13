@echo off
title Instalar tema do Windows Terminal
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s = Get-Content -LiteralPath '%~f0' -Raw; $i = $s.IndexOf('#PS' + 'START'); Invoke-Expression $s.Substring($i)"
echo.
pause
exit /b
#PSSTART
$ErrorActionPreference = 'Stop'
Write-Host ''
Write-Host '  Instalando o tema do Windows Terminal...' -ForegroundColor Cyan
Write-Host ''

# 1. Encontrar o settings.json do Windows Terminal (Loja, Preview ou instalacao avulsa)
$candidates = @(
  "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json",
  "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json",
  "$env:LOCALAPPDATA\Microsoft\Windows Terminal\settings.json"
)
if ($env:WT_THEME_TEST_FILE) { $candidates = @($env:WT_THEME_TEST_FILE) }
$file = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $file) {
  $pkg = $candidates | Where-Object { Test-Path (Split-Path $_) } | Select-Object -First 1
  if (-not $pkg) {
    Write-Host '  Windows Terminal nao encontrado.' -ForegroundColor Red
    Write-Host '  Instale pela Microsoft Store (procure "Windows Terminal") e rode este arquivo de novo.'
    return
  }
  $file = $pkg
  '{ "profiles": { "defaults": {}, "list": [] } }' | Set-Content -LiteralPath $file -Encoding UTF8
}

# 2. Backup
$backup = "$file.backup-" + (Get-Date -Format 'yyyyMMdd-HHmmss')
Copy-Item -LiteralPath $file -Destination $backup
Write-Host "  Backup salvo em: $backup" -ForegroundColor DarkGray

# 3. Escolher a fonte (72 Monospace se existir, senao Cascadia Mono)
Add-Type -AssemblyName System.Drawing
$fonts = (New-Object System.Drawing.Text.InstalledFontCollection).Families.Name
$face = 'Cascadia Mono'
if ($fonts -contains '72 Monospace') { $face = '72 Monospace' }
elseif (-not ($fonts -contains 'Cascadia Mono')) { $face = 'Consolas' }

# 4. Ler o JSON (remove linhas de comentario // que o arquivo pode ter)
$raw = (Get-Content -LiteralPath $file -Raw -Encoding UTF8) -split "`r?`n" | Where-Object { $_ -notmatch '^\s*//' }
$json = ($raw -join "`n") | ConvertFrom-Json

if (-not $json.profiles) { $json | Add-Member profiles ([pscustomobject]@{}) }
if ($json.profiles -is [array]) { $json.profiles = [pscustomobject]@{ defaults = @{}; list = $json.profiles } }

$defaults = [pscustomobject]@{
  font             = [pscustomobject]@{ face = $face; size = 14; cellHeight = '1.3' }
  colorScheme      = 'One Half Dark'
  padding          = '20, 16'
  cursorShape      = 'bar'
  intenseTextStyle = 'bold'
}
if ($json.profiles.PSObject.Properties.Name -contains 'defaults') { $json.profiles.defaults = $defaults }
else { $json.profiles | Add-Member defaults $defaults }

# 5. Salvar
$out = $json | ConvertTo-Json -Depth 32
[IO.File]::WriteAllText($file, $out, (New-Object Text.UTF8Encoding $false))

Write-Host ''
Write-Host "  Pronto! Tema aplicado (fonte: $face)." -ForegroundColor Green
Write-Host '  Abra (ou olhe) o Windows Terminal: a mudanca aparece na hora.'
Write-Host ''
Write-Host '  Para desfazer: renomeie o arquivo de backup acima para settings.json.' -ForegroundColor DarkGray

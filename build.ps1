# ============================================================
#  BUILD  -  VER-IT Installer
# ============================================================
#  Fuegt alle Module + Software-Liste wieder zu EINER Datei
#  zusammen: dist\install-software-single.ps1
#
#  Sinn: Beim Entwickeln sauber getrennte Module, beim Kunden
#  nur eine einzige Datei mitnehmen muessen.
#
#  Aufruf:  .\build.ps1
# ============================================================

$ErrorActionPreference = "Stop"
$root    = Split-Path -Parent $MyInvocation.MyCommand.Definition
$modDir  = Join-Path $root "modules"
$dataFile= Join-Path $root "data\apps.psd1"
$mainFile= Join-Path $root "install-software.ps1"
$distDir = Join-Path $root "dist"
$outFile = Join-Path $distDir "install-software-single.ps1"

function Say { param($m,$c="Gray") Write-Host "  $m" -ForegroundColor $c }

Write-Host ""
Write-Host "  VER-IT Installer - Build" -ForegroundColor Red
Write-Host "  ------------------------" -ForegroundColor DarkGray

# --- Pruefungen ---
foreach ($p in @($modDir,$dataFile,$mainFile)) {
    if (-not (Test-Path $p)) { Say "FEHLER: fehlt -> $p" Red; exit 1 }
}
if (-not (Test-Path $distDir)) { New-Item -ItemType Directory -Path $distDir -Force | Out-Null }

# --- Software-Liste einlesen und als PowerShell-Code ausgeben ---
Say "Lese Software-Liste ..."
$data = Import-PowerShellDataFile -Path $dataFile

function ConvertTo-AppLine {
    param($a)
    $u = if ($a.URL) { $a.URL } else { "" }
    $i = if ($a.ID)  { $a.ID }  else { "" }
    # ohne Komma - das setzt der -join beim Zusammenbauen
    return "    @{ Num=`"$($a.Num)`"; Cat=`"$($a.Cat)`"; Name=`"$($a.Name)`"; ID=`"$i`"; URL=`"$u`" }"
}

$sb = New-Object System.Text.StringBuilder

# --- Kopf ---
[void]$sb.AppendLine("# ============================================================")
[void]$sb.AppendLine("#  VER-IT Software Installer  |  Made by VER-IT")
[void]$sb.AppendLine("# ============================================================")
[void]$sb.AppendLine("#  EINZELDATEI-VERSION - automatisch erzeugt von build.ps1")
[void]$sb.AppendLine("#  Erstellt: $(Get-Date -Format 'dd.MM.yyyy HH:mm')")
[void]$sb.AppendLine("#  Nicht direkt bearbeiten - Aenderungen in modules\ machen!")
[void]$sb.AppendLine("#  Encoding: UTF-8 BOM")
[void]$sb.AppendLine("# ============================================================")
[void]$sb.AppendLine("")
[void]$sb.AppendLine('[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12')
[void]$sb.AppendLine('$ErrorActionPreference = "Continue"')
[void]$sb.AppendLine('$Host.UI.RawUI.WindowTitle = "VER-IT | Software Installer"')
[void]$sb.AppendLine('$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Definition')
[void]$sb.AppendLine("")

# --- Module einbetten ---
$mods = Get-ChildItem -Path $modDir -Filter "*.ps1" | Sort-Object Name
Say "Binde $($mods.Count) Module ein ..."
foreach ($m in $mods) {
    Say "   + $($m.Name)" DarkGray
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine("# >>> $($m.Name) >>>")
    [void]$sb.AppendLine((Get-Content $m.FullName -Raw -Encoding UTF8))
}

# --- Software-Liste einbetten ---
Say "Binde Software-Liste ein ($($data.Apps.Count) Programme) ..."
[void]$sb.AppendLine("")
[void]$sb.AppendLine("# >>> data\apps.psd1 >>>")

# Zeilen sammeln und mit Komma verbinden - kein nachtraegliches Trimmen noetig
$appLines = @()
foreach ($a in $data.Apps) { $appLines += (ConvertTo-AppLine $a) }
[void]$sb.AppendLine('$apps = @(')
[void]$sb.AppendLine(($appLines -join ",`r`n"))
[void]$sb.AppendLine(')')

$catList = ($data.Kategorien | ForEach-Object { '"' + $_ + '"' }) -join ","
[void]$sb.AppendLine('$appCategories = @(' + $catList + ')')

$hwLines = @()
foreach ($h in $data.HerstellerTools) {
    $hwUrl = if ($h.URL) { $h.URL } else { "" }
    $hwLines += "    @{ Num=`"$($h.Num)`"; Name=`"$($h.Name)`"; ID=`"$($h.ID)`"; URL=`"$hwUrl`" }"
}
[void]$sb.AppendLine('$hwTools = @(')
[void]$sb.AppendLine(($hwLines -join ",`r`n"))
[void]$sb.AppendLine(')')

# --- Variablen + Winget-Init + Hauptloop aus der Hauptdatei uebernehmen ---
Say "Uebernehme Startlogik ..."
$mainRaw = Get-Content $mainFile -Raw -Encoding UTF8
$marker  = '# Selections'
$idx = $mainRaw.IndexOf($marker)
if ($idx -lt 0) { Say "FEHLER: Startmarker '# Selections' nicht gefunden." Red; exit 1 }
[void]$sb.AppendLine("")
[void]$sb.AppendLine($mainRaw.Substring($idx))

# --- Schreiben (UTF-8 MIT BOM - Pflicht wegen Umlauten/Blockzeichen) ---
$utf8Bom = New-Object System.Text.UTF8Encoding($true)
[System.IO.File]::WriteAllText($outFile, $sb.ToString(), $utf8Bom)

$lines = (Get-Content $outFile).Count
Write-Host ""
Say "Fertig: $outFile" Green
Say "$lines Zeilen, $([math]::Round((Get-Item $outFile).Length/1KB)) KB" DarkGray
Write-Host ""
Say "Diese eine Datei kann alleine auf einen Kundenrechner." DarkGray
Write-Host ""

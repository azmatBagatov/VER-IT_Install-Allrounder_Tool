# ============================================================
#  VER-IT Software Installer  |  Made by VER-IT
# ============================================================
#  Encoding: UTF-8 BOM
# ============================================================

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$ErrorActionPreference = "Continue"
$Host.UI.RawUI.WindowTitle = "VER-IT | Software Installer"
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Definition

# ============================================================
#  INHALTSVERZEICHNIS  -  wo liegt was?
# ============================================================
#
#  Diese Datei laedt alle Module aus .\modules und startet das
#  Hauptmenue. Der eigentliche Code liegt in den Modulen:
#
#   data\apps.psd1            Software-Liste (hier Programme ergaenzen!)
#
#   modules\01-Helpers        Write-OK/Fail/Info, Logging, Textumbruch
#   modules\02-UI             Banner, Menues, Pfeiltasten, Fortschrittsbalken
#   modules\03-Install        Winget, Direktdownload, Office, Updates
#   modules\04-Geraet         Hostname, Domain, System Info, Health Check
#   modules\05-Netzwerk       Laufwerke, IP/DNS, WLAN, Drucker
#   modules\06-Sicherheit     BitLocker, Bloatware, Datenschutz, Defender
#   modules\07-Reparatur      SFC, DISM, Netzwerk-Reset, Bluescreen
#   modules\08-M365           Outlook, Teams, OneDrive, Aktivierung
#   modules\09-Backup         Profil, Lesezeichen, WLAN, Treiber
#   modules\10-Inventar       HTML-Report, CSV, Lizenzschluessel
#   modules\11-Profile        Auswahl speichern / laden
#   modules\12-Tools-Netzwerk Ping, Port-Scan, Traceroute, SSL, WOL
#   modules\13-Tools-System   Passwort, Hash, Dienste, Autostart, Akku
#   modules\14-Tools-OSINT    Username, WHOIS, Shodan, Web-Suche
#   modules\15-TempMail       Temporaere E-Mail (mail.tm)
#   modules\16-Tools-Menu     Sammelmenue aller Werkzeuge
#   modules\17-Pong           Konsolenspiel
#
#  Einzeldatei-Version bauen:  .\build.ps1
# ============================================================


# ════════════════════════════════════════════════════════════
#  MODULE LADEN
# ════════════════════════════════════════════════════════════
$modDir = Join-Path $scriptDir "modules"
if (-not (Test-Path $modDir)) {
    Write-Host ""
    Write-Host "  FEHLER: Ordner 'modules' nicht gefunden!" -ForegroundColor Red
    Write-Host "  Erwartet: $modDir" -ForegroundColor DarkGray
    Write-Host "  Bitte den kompletten Ordner kopieren, nicht nur diese Datei." -ForegroundColor DarkGray
    Write-Host ""
    Read-Host "  ENTER zum Beenden"
    exit 1
}

$modFiles = Get-ChildItem -Path $modDir -Filter "*.ps1" -ErrorAction SilentlyContinue | Sort-Object Name
if (-not $modFiles -or $modFiles.Count -eq 0) {
    Write-Host "  FEHLER: Keine Module in '$modDir' gefunden!" -ForegroundColor Red
    Read-Host "  ENTER zum Beenden"
    exit 1
}

$loadErrors = @()
foreach ($mf in $modFiles) {
    try {
        . $mf.FullName          # Punkt = Dot-Sourcing, Funktionen landen hier
    } catch {
        $loadErrors += "$($mf.Name): $($_.Exception.Message)"
    }
}
if ($loadErrors.Count -gt 0) {
    Write-Host ""
    Write-Host "  FEHLER beim Laden der Module:" -ForegroundColor Red
    foreach ($e in $loadErrors) { Write-Host "    $e" -ForegroundColor DarkGray }
    Write-Host ""
    Read-Host "  ENTER zum Beenden"
    exit 1
}

# ════════════════════════════════════════════════════════════
#  SOFTWARE-LISTE LADEN
# ════════════════════════════════════════════════════════════
$appsFile = Join-Path $scriptDir "data\apps.psd1"
if (-not (Test-Path $appsFile)) {
    Write-Host "  FEHLER: Software-Liste nicht gefunden: $appsFile" -ForegroundColor Red
    Read-Host "  ENTER zum Beenden"
    exit 1
}
try {
    $appData = Import-PowerShellDataFile -Path $appsFile -ErrorAction Stop
    $apps          = $appData.Apps
    $appCategories = $appData.Kategorien
    $hwTools       = $appData.HerstellerTools
} catch {
    Write-Host "  FEHLER: Software-Liste fehlerhaft ($appsFile)" -ForegroundColor Red
    Write-Host "  $($_.Exception.Message)" -ForegroundColor DarkGray
    Read-Host "  ENTER zum Beenden"
    exit 1
}

# ══════════════════════════════════════════════════════════════
#  DATEN
# ══════════════════════════════════════════════════════════════
# Selections
$selectedApps    = @{}
$selectedHW      = $null
$doHostname      = $false; $newHostname     = ""
$doWinKey        = $false; $newWinKey       = ""
$doReadWinKey    = $false
$doFastBoot      = $false
$doWorkgroup     = $false; $newWorkgroup    = ""
$doDomainJoin    = $false; $domainName = ""; $domainUser = ""; $domainPass = $null; $domainOU = ""
$doTimeSync      = $false
$doNewUser       = $false; $newUserName = ""; $newUserPass = $null; $newUserAdmin = $false
$doDrives        = $false; $driveList       = @()
$doUpdates       = $false
$doBitLocker     = $false; $readWinKeyValue = ""
$sessionLog      = New-Object System.Collections.Generic.List[string]
# Mitlaufendes Logfile (ueberlebt Abstuerze - jede Aktion wird sofort geschrieben)
$script:logFile  = Join-Path $scriptDir ("logs\VER-IT_{0}_{1}.log" -f $env:COMPUTERNAME, (Get-Date -Format "yyyy-MM-dd_HHmmss"))
try {
    $logDir = Split-Path $script:logFile -Parent
    if (-not (Test-Path $logDir)) { New-Item -ItemType Directory -Path $logDir -Force | Out-Null }
    "VER-IT Installer - Log  |  $env:COMPUTERNAME  |  Start $(Get-Date -Format 'dd.MM.yyyy HH:mm:ss')" | Out-File $script:logFile -Encoding UTF8 -Force
    ("=" * 60) | Out-File $script:logFile -Encoding UTF8 -Append
} catch { $script:logFile = $null }
$doOffice        = $false; $officeID = ""; $officeName = ""; $officeChannel = ""
$profileDir      = Join-Path $scriptDir "profiles"

# ══════════════════════════════════════════════════════════════
#  WINGET INIT
# ══════════════════════════════════════════════════════════════
Show-Banner
Write-Host "  Initialisiere winget ..." -ForegroundColor DarkGray
# Winget Quellen aktualisieren mit Timeout-Schutz
$initJob = Start-Job -ScriptBlock {
    try {
        # Nur update, kein reset (reset haengt manchmal)
        winget source update --disable-interactivity 2>&1 | Out-Null
    } catch {}
}
Show-Spinner -Label "Winget-Quellen werden aktualisiert" -Seconds 6
# Job nach 10s abbrechen falls er haengt
$done = Wait-Job $initJob -Timeout 10
if (-not $done) { Stop-Job $initJob }
Remove-Job $initJob -ErrorAction SilentlyContinue
Write-OK "Bereit."
Start-Sleep -Seconds 1
# ══════════════════════════════════════════════════════════════
#  HAUPTMENÜ


# ══════════════════════════════════════════════════════════════
#  HAUPT-LOOP
# ══════════════════════════════════════════════════════════════
# Menü-Items fuer Pfeiltasten-Navigation (nach Kategorien gruppiert)
$mainMenuItems = @(
    @{ Header="EINRICHTUNG" },
    @{ Key="G"; Label="Geraete-Einstellungen  (Hostname, Domain, Windows-Key)" },
    @{ Key="S"; Label="Software installieren  (97 Programme)" },
    @{ Key="R"; Label="Software deinstallieren" },
    @{ Key="U"; Label="Windows Updates" },
    @{ Key="O"; Label="Office 365 installieren" },

    @{ Header="NETZWERK & SICHERHEIT" },
    @{ Key="N"; Label="Netzwerk  (Laufwerke, IP/DNS, WLAN, Drucker)" },
    @{ Key="B"; Label="Sicherheit  (BitLocker, Bloatware, Datenschutz, Defender)" },

    @{ Header="WARTUNG & ANALYSE" },
    @{ Key="H"; Label="System & Status  (Health Check, System Info)" },
    @{ Key="F"; Label="Reparatur & Diagnose  (SFC, DISM, Netzwerk-Reset)" },
    @{ Key="Q"; Label="Microsoft 365  (Outlook, Teams, OneDrive)" },

    @{ Header="BACKUP & DOKUMENTATION" },
    @{ Key="A"; Label="Backup & Migration  (Profil, WLAN, Treiber)" },
    @{ Key="J"; Label="Inventar & Doku  (HTML-Report, CSV, Lizenzen)" },

    @{ Header="EXTRAS" },
    @{ Key="K"; Label="Tools & Helfer  (35 Werkzeuge, OSINT, Netzwerk)" },
    @{ Key="M"; Label="Temporary Mail" },
    @{ Key="P"; Label="Profile speichern / laden" },
    @{ Key="E"; Label="Pong  (kleine Pause gefaellig?)" },

    @{ Header="AUSFUEHREN" },
    @{ Key="I"; Label="INSTALLIEREN  (alle Auswahlen jetzt ausfuehren)" },
    @{ Key="X"; Label="Beenden" }
)


while ($true) {
    $inp = Show-ArrowMenu -Items $mainMenuItems -Title "Hauptmenue"
    switch ($inp.ToUpper()) {
        "G" { Menu-Geraet }
        "S" { Menu-Software }
        "R" { Menu-Uninstall }
        "U" { Menu-Updates }
        "O" { Menu-Office }
        "N" { Menu-NetzwerkHub }
        "B" { Menu-SicherheitHub }
        "H" { Menu-SystemHub }
        "F" { Menu-Reparatur }
        "Q" { Menu-M365 }
        "A" { Menu-Backup }
        "J" { Menu-Inventar }
        "K" { Menu-Tools }
        "M" { Menu-TempMail }
        "P" { Menu-Profile }
        "E" { Start-Pong }
        "I" { Show-Summary; if (Ask-YesNo "Installation jetzt starten?") { Run-Install } }
        "X" { Show-Goodbye; exit }
        default { Write-Warn "Ungueltige Eingabe."; Start-Sleep -Milliseconds 700 }
    }
}

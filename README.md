# VER-IT_Install-Allrounder_Tool

# VER-IT Software Installer

## Starten

Doppelklick auf **install-software.ps1** — fordert automatisch Adminrechte an.
oder in Ordner "gui" "START_GUI.bat" als admin ausführen (NUR SOFTWARE INSTALLATIONEN)

Wichtig: Es muss der **komplette Ordner** kopiert werden, nicht nur die `.ps1`.
Wer nur eine einzelne Datei mitnehmen will: siehe *Einzeldatei bauen* unten.

## Ordnerstruktur

```
install-software.ps1     Startdatei (laedt Module, Hauptmenue)
START_ALS_ADMIN.bat      Starter mit Adminrechten
build.ps1                baut die Einzeldatei-Version

data/apps.psd1           Software-Liste  <- hier Programme ergaenzen
modules/                 der eigentliche Code, nach Themen getrennt
profiles/                gespeicherte Auswahl-Profile
dist/                    Ausgabe von build.ps1
```

## Software hinzufuegen

Nur `data/apps.psd1` bearbeiten, kein Code noetig:

```powershell
@{ Num="98"; Cat="IT & Entwickler"; Name="Mein Tool"; ID="Hersteller.Tool"; URL="" },
```

| Feld | Bedeutung |
|------|-----------|
| Num  | Auswahlnummer im Menue — **muss eindeutig sein** |
| Cat  | Kategorie, muss unter `Kategorien` stehen |
| Name | Anzeigename im Menue |
| ID   | winget-Paket-ID (leer = nur Direktdownload) |
| URL  | Direktdownload als Fallback (leer = nur winget) |

Winget-ID unbekannt? Im Tool: **[K] Tools → [M] Winget-ID suchen**

Neue Kategorie? Zusaetzlich in der Liste `Kategorien` eintragen — die
Reihenfolge dort bestimmt die Reihenfolge im Menue.

## Welches Modul macht was

| Modul | Inhalt |
|-------|--------|
| 01-Helpers | Write-OK/Fail/Info, Logging, Textumbruch |
| 02-UI | Banner, Menues, Pfeiltasten-Navigation, Fortschrittsbalken |
| 03-Install | Winget, Direktdownload, Office, Windows Updates |
| 04-Geraet | Hostname, Domain, System Info, Health Check |
| 05-Netzwerk | Netzlaufwerke, IP/DNS, WLAN, Drucker |
| 06-Sicherheit | BitLocker, Bloatware, Datenschutz, Defender |
| 07-Reparatur | SFC, DISM, Netzwerk-Reset, Bluescreen-Analyse |
| 08-M365 | Outlook, Teams, OneDrive, Aktivierung |
| 09-Backup | Profil, Lesezeichen, WLAN-Profile, Treiber |
| 10-Inventar | HTML-Report, Hardware-CSV, Lizenzschluessel |
| 11-Profile | Auswahl speichern / laden |
| 12-Tools-Netzwerk | Ping, Port-Scan, Traceroute, SSL, Wake-on-LAN |
| 13-Tools-System | Passwort, Hash, Dienste, Autostart, Akku |
| 14-Tools-OSINT | Username-Suche, WHOIS, Shodan, Web-Suche |
| 15-TempMail | Temporaere E-Mail-Adresse |
| 16-Tools-Menu | Sammelmenue aller Werkzeuge |
| 17-Pong | Konsolenspiel |

## Einzeldatei bauen

```powershell
.\build.ps1
```

Erzeugt `dist\install-software-single.ps1` — alle Module und die
Software-Liste in einer Datei. Die laeuft alleine, ohne den Rest des Ordners.

Sinnvoll fuer: schnell auf einen Kundenrechner kopieren, per Mail schicken,
auf einen USB-Stick legen.

**Nicht** die Einzeldatei bearbeiten — Aenderungen gehen beim naechsten Build
verloren. Immer in `modules/` bzw. `data/apps.psd1` arbeiten.

## Wichtig beim Bearbeiten

- **Alle `.ps1` und `.psd1` muessen UTF-8 **mit BOM** sein.** Ohne BOM
  zerlegt es die Umlaute und Blockzeichen, und das Skript startet nicht.
  In VS Code unten rechts: "UTF-8 with BOM".
- Module werden **alphabetisch** geladen (01, 02, 03 ...). Wer ein neues
  Modul anlegt, sollte die Nummerierung beibehalten.
- Funktionen duerfen sich gegenseitig aufrufen, egal aus welchem Modul —
  beim Start ist alles geladen.

## Bekannte Einschraenkungen

- Laeuft nur in einer **echten Konsole**, nicht in der PowerShell ISE
  (Pfeiltasten-Navigation und Pong brauchen `[Console]::ReadKey`).
- Von den Programmen haben nicht alle einen Direktdownload-Fallback.
  Schlaegt winget fehl und es gibt keinen Fallback, wird das im Ergebnis
  als `FEHLGESCHLAGEN` protokolliert.
- Einige Download-Links sind versionsfixiert und koennen mit der Zeit
  ins Leere laufen. Das Skript erkennt das (Groessen- und HTML-Pruefung)
  und meldet es, statt eine Fehlerseite auszufuehren.

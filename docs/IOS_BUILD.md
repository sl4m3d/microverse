# MICROVERSE iOS-Build

Ein signiertes IPA wird auf einem macOS-GitHub-Hosted-Runner erstellt. Windows kann das Projekt lokal exportieren, aber keine Apple-IPA archivieren oder signieren.

## GitHub vorbereiten

1. Repository auf GitHub erstellen.
2. GitHub CLI installieren: https://cli.github.com/
3. Anmeldung ausführen: `gh auth login`
4. Remote prüfen: `git remote -v`
5. Branch pushen: `git push -u origin <branch>`

## Apple-Signierung

Unter Repository **Settings > Secrets and variables > Actions** konfigurieren:

- `APPLE_TEAM_ID`
- `IOS_BUNDLE_ID`
- `IOS_P12_BASE64`
- `IOS_P12_PASSWORD`
- `IOS_PROVISION_PROFILE_BASE64`

Die .p12-Datei und das Provisioning-Profil werden im Workflow aus temporären Base64-Variablen erzeugt, in einen temporären Schlüsselbund importiert und am Ende gelöscht.

## IPA starten

Starten Sie `release\BUILD_IPA.bat`. Das Skript prüft Git, GitHub-Authentifizierung, uncommittete Änderungen und gepushte Commits. Es startet den Workflow `build-ios.yml`, zeigt die Workflow-URL und wartet auf das Ergebnis.

Alternativ kann der Workflow manuell unter GitHub Actions gestartet oder durch einen Tag `v*` ausgelöst werden.

## Ergebnis

- Mit allen Signierungs-Secrets: Artifact `MICROVERSE-iOS-IPA` enthält die `.ipa`.
- Ohne Signierungs-Secrets: Artifact `MICROVERSE-iOS-Xcode` enthält das Xcode-Projekt. Der Build ist als **BUILD INCOMPLETE** gekennzeichnet und erzeugt keine .ipa-Datei.

## Fehlerbehebung

- Fehlendes Git/GitHub CLI: offizielle Installer verwenden.
- Nicht angemeldet: `gh auth login`.
- Uncommittete Änderungen: committen und pushen.
- Lokaler Branch nicht auf GitHub: `git push -u origin <branch>`.
- Signierung fehlgeschlagen: Team-ID, Bundle-ID, Profil und Zertifikat auf Übereinstimmung prüfen.

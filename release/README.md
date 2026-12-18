# MICROVERSE – IPA Build

Starte unter Windows den Launcher:

```bat
release\BUILD_IPA.bat
```

Der Launcher prueft Projekt, Git, GitHub CLI, Anmeldung, Branch-Synchronisierung und lokale Validierung. Uncommittete oder nicht gepushte Änderungen werden nicht automatisch verändert oder übersprungen.

Die macOS-Erstellung läuft in GitHub Actions. Ohne Apple-Zugangsdaten wird ein Xcode-Projekt hochgeladen, kein IPA erfunden.

Siehe [../docs/IOS_BUILD.md](../docs/IOS_BUILD.md) und [../docs/RELEASE_PROCESS.md](../docs/RELEASE_PROCESS.md).

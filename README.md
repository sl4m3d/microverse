# MICROVERSE

MICROVERSE is an offline, touch-first miniature world and ecosystem simulation for iPad. Procedurally create an island, shape terrain, place nature and buildings, welcome Lumis, and grow discoveries.

## Features
- Procedural 331-cell hex island with deterministic seeds
- 3D orthographic camera, mouse and multitouch controls
- Terrain painting and object placement
- Lumis wandering and ecosystem statistics
- Main menu, palette, contextual panel, settings and local saves
- Godot 4.8 mobile renderer

## Requirements
- Windows 10/11 for development
- macOS with Xcode for iOS signing and IPA export
- Git and GitHub
- Apple Developer credentials for an installable signed IPA

## Get started
1. Open `MICROVERSE.code-workspace`.
2. Install the recommended VS Code extensions shown by VS Code, or run `code --install-extension <Marketplace-ID>`.
3. Configure `GODOT4_EXECUTABLE` as an environment variable pointing to the Godot 4.8 Standard executable. VS Code's Godot Tools extension and debugger use this variable. Workspace tasks default to the bundled executable and can be overridden with the `microverse.godotExecutable` setting.
4. Choose **MICROVERSE: Run Game** or **MICROVERSE: Launch Godot Editor** from Terminal > Run Task.
5. To edit scripts externally, open Godot Editor Settings > Text Editor > External, enable **Use External Editor**, select VS Code (`code`), and use arguments `--reuse-window --goto {file}:{line}:{col}`.

## Recommended extensions
- `geequlim.godot-tools`
- `GitHub.copilot`
- `GitHub.copilot-chat`
- `EditorConfig.EditorConfig`
- `eamodio.gitlens`

Godot Tools, EditorConfig and GitLens are installed in the current VS Code profile. Copilot Chat is bundled with this VS Code installation. The Copilot extension could not be installed by the CLI because its Marketplace package attempted to downgrade the bundled Copilot Chat; install `GitHub.copilot` from Extensions in VS Code if needed.

Available VS Code tasks: **MICROVERSE: Launch Godot Editor**, **MICROVERSE: Run Game**, **MICROVERSE: Validate Project**, **MICROVERSE: Run Tests**, **MICROVERSE: Prepare iOS Export**, and **MICROVERSE: Start IPA Build Workflow**.

## Tests
```powershell
tools/godot/Godot_v4.8-stable_win64_console.exe --headless --path . --script tests/run_tests.gd
```

## iOS build
Windows prepares the release; macOS/GitHub Actions performs iOS export. Push changes and run the **MICROVERSE iOS** workflow. Unsigned runs upload the Xcode project. Signing runs upload an IPA.

Required secrets: `APPLE_TEAM_ID`, `IOS_BUNDLE_ID`, `IOS_P12_BASE64`, `IOS_P12_PASSWORD`, and `IOS_PROVISION_PROFILE_BASE64`.

See [docs/IOS_BUILD.md](docs/IOS_BUILD.md).

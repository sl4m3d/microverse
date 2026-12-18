# MICROVERSE Copilot Instructions

## Project
MICROVERSE is an offline, touch-first miniature island ecosystem game for iPad. It uses Godot 4.8 Standard, GDScript, and the Mobile renderer. The exact engine pin is in `VERSION` and `scripts/core/config.gd`. Do not change one without updating the others and the iOS workflow.

## Current architecture
- `scenes/main/main.tscn` is the configured entry scene.
- `scripts/core/main.gd` currently composes the runtime: world, orthographic camera, UI, gestures, simulation tick and autosave.
- `scripts/world/world_generator.gd` produces deterministic axial hex tile dictionaries; `scripts/world/world.gd` creates the tile meshes, placement visuals and Lumis.
- `scripts/save/save_manager.gd` handles versioned JSON world files under `user://`; `settings_manager.gd` handles persisted settings.
- `tests/run_tests.gd` is the headless test entry point.
- `resources/`, `assets/`, and specialized subdirectories under `scripts/` are organizational locations for future systems. A folder does not mean a system has been implemented. Keep documentation truthful about current behavior.
- `export_presets.cfg` and `.github/workflows/build-ios.yml` define the iOS export flow.

## Existing gameplay behavior
- Generated worlds use axial coordinates and a configurable seed; the current radius-10 map has 331 cells.
- Terrain categories, basic placement/removal, a simple tile palette, wandering Lumis and ecosystem counters are implemented.
- Touch/mouse gesture routing is currently centralized in `core/main.gd`.
- Persistence classes support world save/load/list/delete and settings. The current UI does not yet expose every save-slot or progression behavior; do not claim otherwise.
- Keep the game offline. Do not add combat, advertisements or in-app purchases.

## Conventions
- Use typed GDScript when practical and explicit return types for new helpers.
- Keep changes surgical; preserve the current signal boundaries and data shapes unless deliberately migrating callers.
- Prefer Godot native nodes, resources, input, and APIs. Do not add dependencies for simple features.
- Keep independent systems out of one giant script when introducing substantial new behavior; extend the existing structure rather than duplicating world, save or gesture systems.
- Report file, I/O, export and invalid-data failures explicitly. Never silently turn failures into success.
- Keep touch targets readable and usable on landscape iPad layouts.

## VS Code and validation
- Open `MICROVERSE.code-workspace` from the project root.
- Recommended extensions are listed in `.vscode/extensions.json`; Godot Tools provides GDScript support/debug integration.
- Configure the Godot executable with the `godotTools.editorPath.godot4` workspace setting. The default executable is the bundled Windows Godot 4.8 binary; override it for another platform.
- Run **MICROVERSE: Validate Project** and **MICROVERSE: Run Tests** after project changes. Direct headless test entry: `tests/run_tests.gd`.
- Godot editor validation: `Godot --headless --path . --editor --quit`.

## iOS build
The Windows project can export an Xcode project when matching Godot templates are installed. Archive/IPA production requires macOS and Xcode; GitHub Actions uses the pinned Godot version. Trigger the `MICROVERSE iOS` workflow after pushing to a GitHub repository. Signing secrets belong only in GitHub Actions; never add Apple credentials, certificates or provisioning profiles to source.

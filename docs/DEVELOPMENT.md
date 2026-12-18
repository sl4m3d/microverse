# Development

Pinned engine: Godot 4.8 stable Standard.

Open `MICROVERSE.code-workspace` from the project root. Godot Tools, EditorConfig and GitLens are installed; extension recommendations are in `.vscode/extensions.json`. GitHub Copilot is recommended by Marketplace ID; Copilot Chat is already bundled with this VS Code installation.

Set the `GODOT4_EXECUTABLE` environment variable to a Godot 4.8 Standard executable for Godot Tools and debugger launch. Workspace tasks use `microverse.godotExecutable`, whose default is the repository's Windows binary; override it for another platform.

To make VS Code the external script editor, in Godot open Editor Settings > Text Editor > External, enable **Use External Editor**, set the executable to `code`, and use arguments `--reuse-window --goto {file}:{line}:{col}`.

Use the VS Code tasks **MICROVERSE: Launch Godot Editor**, **MICROVERSE: Run Game**, **MICROVERSE: Validate Project**, **MICROVERSE: Run Tests**, **MICROVERSE: Prepare iOS Export**, and **MICROVERSE: Start IPA Build Workflow**.

GDScript should use typed variables and signals for independent systems. Headless checks use `tests/run_tests.gd`.

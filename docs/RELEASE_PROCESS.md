# MICROVERSE Release Process

## Windows: one-click

1. Commit and push all source changes.
2. Start `release\BUILD_IPA.bat`.
3. The launcher stops if Git or GitHub CLI is missing, if authentication is missing, or if source is dirty or unpushed.
4. After successful validation it starts `.github\workflows\build-ios.yml` and monitors the run.

## macOS workflow

The workflow validates Godot, exports the iOS Xcode project, and either signs and archives it or clearly marks the run incomplete.

## Apple credentials

Add repository secrets in GitHub:

- `APPLE_TEAM_ID`
- `IOS_BUNDLE_ID`
- `IOS_P12_BASE64`
- `IOS_P12_PASSWORD`
- `IOS_PROVISION_PROFILE_BASE64`

Do not commit certificates or provisioning profiles.

## Version release

Edit `release/release_config.json`, `VERSION`, `scripts/core/config.gd`, `project.godot`, and `export_presets.cfg` together. Push a tag such as `v1.0.0` to trigger a tag build.

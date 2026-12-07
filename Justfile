export DEVELOPER_DIR := env("DEVELOPER_DIR", "/Applications/Xcode.app/Contents/Developer")

derived := "build/DerivedData"

# Below the newest stable tag, the in-app updater would offer to replace the local build.
latest_stable := `git describe --tags --abbrev=0 --match 'v[0-9]*' --exclude '*-*' 2>/dev/null | sed 's/^v//'`

# Build a Release Tinycast.app signed ad hoc, versioned as the newest stable release tag.
build version=latest_stable:
    @test -n "{{version}}" || { echo "✗ No stable release tag found; pass a version: just build 0.13.0" >&2; exit 1; }
    xcodebuild -project Tinycast.xcodeproj -scheme Tinycast -configuration Release \
        -derivedDataPath {{derived}} \
        CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- OTHER_CODE_SIGN_FLAGS="--timestamp=none" \
        MARKETING_VERSION="{{version}}" \
        build
    @echo "✓ {{derived}}/Build/Products/Release/Tinycast.app ({{version}})"

# Build, then replace /Applications/Tinycast.app and relaunch it.
install version=latest_stable: (build version)
    #!/bin/bash
    set -euo pipefail
    pkill -x Tinycast || true
    for _ in 1 2 3 4 5; do pgrep -x Tinycast >/dev/null || break; sleep 1; done
    rm -rf /Applications/Tinycast.app
    ditto "{{derived}}/Build/Products/Release/Tinycast.app" /Applications/Tinycast.app
    codesign --verify --deep --strict /Applications/Tinycast.app
    open /Applications/Tinycast.app
    echo "✓ Installed /Applications/Tinycast.app"

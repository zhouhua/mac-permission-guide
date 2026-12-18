#!/bin/sh
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
bundle="$tmp/Fixture App.app/Contents"
mkdir -p "$bundle/MacOS"
cat > "$bundle/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleDisplayName</key><string>Atlas Viewer</string>
<key>CFBundleExecutable</key><string>fixture</string>
<key>CFBundleIdentifier</key><string>local.permission-guide.fixture</string>
<key>CFBundlePackageType</key><string>APPL</string>
</dict></plist>
PLIST
xcrun --sdk macosx clang -fobjc-arc -Werror -DMPG_ACCESSIBILITY=1 -DMPG_INPUT_MONITORING=1 -DMPG_FULL_DISK_ACCESS=1 -framework AppKit \
  -framework CoreGraphics -framework Foundation -framework QuartzCore -framework ApplicationServices \
  PanelChecks.m -o "$bundle/MacOS/fixture"
"$bundle/MacOS/fixture"
# A command-line host has no application bundle to drag.
cat > "$tmp/unbundled.m" <<'CHECK'
#import "PermissionGuide.m"
int main(void) {
    @autoreleasepool {
        NSCAssert(!AppURL(), @"command-line fixture must not have a bundle");
        NSCAssert(MPGOpenSettings(MPGScreenRecording) == MPGInvalidHost, @"no prompt fallback");
    }
    return 0;
}
CHECK
xcrun --sdk macosx clang -fobjc-arc -Werror -I../native -framework AppKit -framework CoreGraphics \
  -framework Foundation -framework QuartzCore "$tmp/unbundled.m" -o "$tmp/unbundled"
"$tmp/unbundled"
echo 'Offscreen panel checks passed'

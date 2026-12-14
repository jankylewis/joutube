#!/bin/zsh
# Run the checks, build Joutube.app (release) into .build/app/, sign it.
# --install: also replace /Applications/Joutube.app and launch it.
#
# The Dock icon is your own picture: put a PNG at
#   ~/Library/Application Support/Joutube/icon.png
# and it is turned into the app icon at build time. It is never copied into this repository.
set -euo pipefail

root=${0:A:h:h:h}
cd "$root"
# Build output stays out of git without a top-level .gitignore (the repo root holds 5 entries).
mkdir -p .build && print '*' > .build/.gitignore

swift run -c release JoutubeChecks
swift build -c release --product Joutube
bin="$(swift build -c release --show-bin-path)/Joutube"

app="$root/.build/app/Joutube.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin" "$app/Contents/MacOS/Joutube"

icon_line=""
picture="$HOME/Library/Application Support/Joutube/icon.png"
if [[ -f $picture ]]; then
    set=$(mktemp -d)/AppIcon.iconset
    mkdir -p "$set"
    for size in 16 32 128 256 512; do
        sips -z $size $size "$picture" --out "$set/icon_${size}x${size}.png" >/dev/null
        sips -z $((size * 2)) $((size * 2)) "$picture" --out "$set/icon_${size}x${size}@2x.png" >/dev/null
    done
    iconutil -c icns "$set" -o "$app/Contents/Resources/AppIcon.icns"
    # The same picture, unframed, for the Dock while the app runs (see DockPicture.swift).
    sips -z 512 512 "$picture" --out "$app/Contents/Resources/DockPicture.png" >/dev/null
    icon_line="<key>CFBundleIconFile</key><string>AppIcon</string>"
    echo "icon: $picture"
else
    echo "icon: none (no picture at $picture)"
fi

cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key><string>io.github.jankylewis.joutube</string>
    <key>CFBundleName</key><string>Joutube</string>
    <key>CFBundleDisplayName</key><string>Joutube</string>
    <key>CFBundleExecutable</key><string>Joutube</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>0.1.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSApplicationCategoryType</key><string>public.app-category.entertainment</string>
    <key>NSHighResolutionCapable</key><true/>
    $icon_line
</dict>
</plist>
PLIST

# A stable identity when one exists; override with JOUTUBE_SIGN_IDENTITY="<name>" or "-" (ad-hoc).
identity=${JOUTUBE_SIGN_IDENTITY:-$(security find-identity -v -p codesigning | awk -F'"' 'NR==1 && /"/ {print $2}')}
codesign --force --sign "${identity:--}" "$app"
echo "signed with: ${identity:-ad-hoc}"
echo "built: $app"

if [[ ${1:-} == "--install" ]]; then
    if pgrep -x Joutube >/dev/null; then
        osascript -e 'quit app "Joutube"' || true
        sleep 2
    fi
    ditto "$app" /Applications/Joutube.app
    open -a /Applications/Joutube.app
    echo "installed and launched: /Applications/Joutube.app"
fi

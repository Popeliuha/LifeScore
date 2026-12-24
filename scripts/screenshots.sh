#!/bin/zsh
# Re-shoots every picture made from the app, in one go:
#   sources/screenshots/original/   8 screenshots, 1320×2868 PNG (iPhone 17 Pro Max simulator)
#   sources/screenshots/app-store/  the same as 1206×2622 JPEG, for App Store Connect (6.3" slot)
#   sources/banners/                App Store header banners, drawn from the screenshots
#   sources/readme/                 small JPEGs for README.md
# Uses the demo data (-demo showcase) of a Debug build. Run from the repo root:
#   scripts/screenshots.sh [simulator-udid]
set -e
cd "${0:A:h}/.."

DEVICE=${1:-$(xcrun simctl list devices available | grep -m1 "iPhone 17 Pro Max" | grep -oE '[0-9A-F-]{36}')}
BUNDLE=com.popeliuha.lifescore
WORK=$(mktemp -d)
BUILD=$WORK/build
SHOTS=sources/screenshots/original

xcodegen generate >/dev/null
xcodebuild -project LifeScore.xcodeproj -scheme LifeScore -destination "id=$DEVICE" \
  -derivedDataPath "$BUILD" build -quiet
xcrun simctl boot "$DEVICE" 2>/dev/null || true
xcrun simctl status_bar "$DEVICE" override --time 09:41 --batteryState charging --batteryLevel 100 \
  --cellularBars 4 --wifiBars 3
xcrun simctl uninstall "$DEVICE" $BUNDLE 2>/dev/null || true
xcrun simctl install "$DEVICE" "$BUILD/Build/Products/Debug-iphonesimulator/LifeScore.app"

shot() {
  local name=$1; shift
  xcrun simctl terminate "$DEVICE" $BUNDLE 2>/dev/null || true
  xcrun simctl launch "$DEVICE" $BUNDLE -demo showcase -appLanguage uk "$@" >/dev/null
  sleep 5
  # The simulator may not write into ~/Documents (macOS privacy), so via a temp folder.
  xcrun simctl io "$DEVICE" screenshot "$WORK/$name.png" >/dev/null 2>&1
  cp "$WORK/$name.png" "$SHOTS/$name.png"
  echo "  $name"
}

echo "Screenshots:"
shot 1-profile
shot 2-achievements -screen profile-bottom
shot 3-checklist -screen checklist
shot 4-year -screen stats -statsPeriod year -statsSubject Кроки
shot 5-stats -screen stats -statsSubject "Ін. мова"
shot 6-weight -screen stats
shot 7-habits -screen habits
shot 8-profile-dark -darkMode YES
xcrun simctl terminate "$DEVICE" $BUNDLE 2>/dev/null || true

for f in $SHOTS/*.png; do
  name=${f:t:r}
  sips -z 2622 1206 -s format jpeg -s formatOptions 92 "$f" --out sources/screenshots/app-store/$name.jpg >/dev/null
  sips -Z 1000 -s format jpeg -s formatOptions 82 "$f" --out sources/readme/$name.jpg >/dev/null
done

echo "Banners:"
swift scripts/draw-banner.swift 5244 2950 sources/banners/header-5244x2950.png
swift scripts/draw-banner.swift 3840 2560 sources/banners/header-3840x2560.png
swift scripts/draw-banner.swift 3840 1646 sources/banners/header-3840x1646.png
sips -Z 1600 -s format jpeg -s formatOptions 85 sources/banners/header-3840x1646.png --out sources/readme/banner.jpg >/dev/null
echo "Done."

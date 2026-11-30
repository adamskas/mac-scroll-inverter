#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_NAME="MacScrollInverter"
DISPLAY_NAME="Mac Scroll Inverter"
BUNDLE_ID="dev.skasu.MacScrollInverter"
VERSION="1.0.0"
BUILD_NUMBER="1"
SIGN_IDENTITY="${SIGN_IDENTITY:--}"

UNIVERSAL=false
INSTALL=false
OPEN_APP=false
CREATE_ZIP=false
CREATE_DMG=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --universal)
      UNIVERSAL=true
      shift
      ;;
    --install)
      INSTALL=true
      shift
      ;;
    --open)
      OPEN_APP=true
      shift
      ;;
    --zip)
      CREATE_ZIP=true
      shift
      ;;
    --dmg)
      CREATE_DMG=true
      shift
      ;;
    --version)
      if [[ $# -lt 2 || -z "$2" ]]; then
        echo "Error: --version requires a non-empty version argument." >&2
        exit 1
      fi
      VERSION="${2#v}"
      shift 2
      ;;
    --build-number)
      if [[ $# -lt 2 || -z "$2" ]]; then
        echo "Error: --build-number requires a non-empty build number argument." >&2
        exit 1
      fi
      BUILD_NUMBER="$2"
      shift 2
      ;;
    --sign-identity)
      if [[ $# -lt 2 || -z "$2" ]]; then
        echo "Error: --sign-identity requires a non-empty signing identity argument." >&2
        exit 1
      fi
      SIGN_IDENTITY="$2"
      shift 2
      ;;
    -h|--help)
      cat <<EOF
Usage: ./scripts/build-app.sh [options]

Options:
  --universal           Build a universal binary (arm64 + x86_64)
  --install             Copy the built app to /Applications/${APP_NAME}.app
  --open                Launch the app after building
  --zip                 Create dist/${APP_NAME}-<version>.zip archive
  --dmg                 Create dist/${APP_NAME}-<version>.dmg disk image
  --version <ver>       Set bundle version (default: ${VERSION})
  --build-number <num>  Set CFBundleVersion build number (default: ${BUILD_NUMBER})
  --sign-identity <id>  Code-signing identity (default: "-" for ad-hoc)
  -h, --help            Show this help message
EOF
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "Error: This build script must be run on macOS." >&2
  exit 1
fi

if ! command -v swift >/dev/null 2>&1; then
  echo "Error: Swift toolchain not found. Install Xcode Command Line Tools via: xcode-select --install" >&2
  exit 1
fi

cd "$ROOT_DIR"

BUILD_ARGS=(-c release)
if [[ "$UNIVERSAL" == true ]]; then
  BUILD_ARGS+=(--arch arm64 --arch x86_64)
  echo "Building universal release binary (arm64 + x86_64)..."
else
  echo "Building release binary for $(uname -m)..."
fi

swift build "${BUILD_ARGS[@]}"

BIN_DIR="$(swift build "${BUILD_ARGS[@]}" --show-bin-path)"
BIN_PATH="${BIN_DIR}/${APP_NAME}"

if [[ ! -f "$BIN_PATH" ]]; then
  echo "Error: Expected binary not found at $BIN_PATH" >&2
  exit 1
fi

APP_BUNDLE="${ROOT_DIR}/dist/${APP_NAME}.app"
CONTENTS_DIR="${APP_BUNDLE}/Contents"
MACOS_DIR="${CONTENTS_DIR}/MacOS"
RESOURCES_DIR="${CONTENTS_DIR}/Resources"

rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

cp "$BIN_PATH" "${MACOS_DIR}/${APP_NAME}"
chmod +x "${MACOS_DIR}/${APP_NAME}"

cat > "${CONTENTS_DIR}/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleDisplayName</key>
    <string>${DISPLAY_NAME}</string>
    <key>CFBundleExecutable</key>
    <string>${APP_NAME}</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>${DISPLAY_NAME}</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>${BUILD_NUMBER}</string>
    <key>LSMinimumSystemVersion</key>
    <string>12.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSAccessibilityUsageDescription</key>
    <string>${DISPLAY_NAME} needs Accessibility permission to intercept and reverse mouse scroll wheel events while leaving your MacBook trackpad untouched.</string>
</dict>
</plist>
EOF

echo "Generating AppIcon.icns..."
"${ROOT_DIR}/scripts/generate-icns.sh" "${RESOURCES_DIR}/AppIcon.icns"

if [[ "$SIGN_IDENTITY" == "-" ]]; then
  echo "Ad-hoc code signing ${APP_BUNDLE} with Hardened Runtime..."
  codesign --force --deep --options runtime --sign - "$APP_BUNDLE"
else
  echo "Code signing ${APP_BUNDLE} with identity '${SIGN_IDENTITY}' and Hardened Runtime..."
  codesign --force --deep --options runtime --timestamp --sign "$SIGN_IDENTITY" "$APP_BUNDLE"
fi

echo "Verifying code signature..."
codesign --verify --deep --strict --verbose=2 "$APP_BUNDLE"

if [[ "$CREATE_ZIP" == true ]]; then
  ZIP_PATH="${ROOT_DIR}/dist/${APP_NAME}-${VERSION}.zip"
  rm -f "$ZIP_PATH"
  echo "Creating zip archive: ${ZIP_PATH}..."
  ditto -c -k --sequesterRsrc --keepParent "$APP_BUNDLE" "$ZIP_PATH"
fi

if [[ "$CREATE_DMG" == true ]]; then
  DMG_PATH="${ROOT_DIR}/dist/${APP_NAME}-${VERSION}.dmg"
  DMG_STAGE="$(mktemp -d)"
  trap 'rm -rf "${DMG_STAGE:-}"' EXIT
  cp -R "$APP_BUNDLE" "${DMG_STAGE}/${APP_NAME}.app"
  ln -s /Applications "${DMG_STAGE}/Applications"
  rm -f "$DMG_PATH"
  echo "Creating disk image: ${DMG_PATH}..."
  hdiutil create -volname "$DISPLAY_NAME" -srcfolder "$DMG_STAGE" -ov -format UDZO "$DMG_PATH" >/dev/null
  rm -rf "$DMG_STAGE"
  DMG_STAGE=""
fi

TARGET_APP="$APP_BUNDLE"

if [[ "$INSTALL" == true ]]; then
  INSTALL_PATH="/Applications/${APP_NAME}.app"
  if pgrep -x "$APP_NAME" >/dev/null 2>&1; then
    echo "Stopping running ${DISPLAY_NAME} instance..."
    pkill -x "$APP_NAME" || true
    for _ in 1 2 3 4 5 6 7 8 9 10; do
      if ! pgrep -x "$APP_NAME" >/dev/null 2>&1; then
        break
      fi
      sleep 0.2
    done
  fi
  echo "Installing to ${INSTALL_PATH}..."
  rm -rf "$INSTALL_PATH"
  cp -R "$APP_BUNDLE" "$INSTALL_PATH"
  TARGET_APP="$INSTALL_PATH"
fi

echo ""
echo "Built successfully: ${TARGET_APP}"

if [[ "$OPEN_APP" == true ]]; then
  echo "Launching ${TARGET_APP}..."
  open "$TARGET_APP"
else
  echo "Run it with: open \"${TARGET_APP}\""
fi

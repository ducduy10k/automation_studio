#!/usr/bin/env bash
# Build and bundle Automation Studio for macOS including the headless CLI.
#
# Output:
#   build/macos/Build/Products/Release/automation_studio.app
#   build/macos/Automation Studio.dmg
#
# The resulting .app contains:
#   Contents/MacOS/automation_studio        Flutter GUI executable
#   Contents/MacOS/automation_studio_cli    Headless CLI executable
#   Contents/lib/                           Dart AOT runtime libraries
#   Contents/Resources/tools/               Groovy runner JAR
#
# After installation, create a symlink manually or via installer post-install:
#   ln -s /Applications/automation_studio.app/Contents/MacOS/automation_studio_cli \
#         /usr/local/bin/automation_studio

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

APP_NAME="Automation Studio"
APP_CODESIGN_IDENTITY="${AUTOMATION_STUDIO_CODESIGN_IDENTITY:--}"
FLUTTER_PRODUCTS_DIR="$PROJECT_ROOT/build/macos/Build/Products/Release"
CLI_BUILD_DIR="$PROJECT_ROOT/build/cli"
RUNNER_JAR="$PROJECT_ROOT/tools/groovy-runner/target/groovy-runner-0.1.0.jar"

echo "==> Building Automation Studio for macOS..."
echo "    Project root: $PROJECT_ROOT"

cd "$PROJECT_ROOT"

# ---------------------------------------------------------------------------
# 1. Build Java runner JAR
# ---------------------------------------------------------------------------
echo "==> Building Groovy runner JAR..."
cd "$PROJECT_ROOT/tools/groovy-runner"
mvn clean package -DskipTests -q
cd "$PROJECT_ROOT"

if [[ ! -f "$RUNNER_JAR" ]]; then
  echo "ERROR: Runner JAR not found at $RUNNER_JAR" >&2
  exit 1
fi

# ---------------------------------------------------------------------------
# 2. Build Flutter macOS app
# ---------------------------------------------------------------------------
echo "==> Building Flutter macOS app..."
flutter build macos --release

# Flutter records Xcode's actual product name here. The installer volume's
# display name (APP_NAME) can differ from the generated .app filename.
APP_FILENAME_FILE="$PROJECT_ROOT/macos/Flutter/ephemeral/.app_filename"
if [[ ! -f "$APP_FILENAME_FILE" ]]; then
  echo "ERROR: Flutter app filename metadata not found at $APP_FILENAME_FILE" >&2
  exit 1
fi
BUNDLE_NAME="$(tr -d '\r\n' < "$APP_FILENAME_FILE")"
case "$BUNDLE_NAME" in
  ''|*/*|*\\*|.app|..app)
    echo "ERROR: Invalid Flutter app filename: $BUNDLE_NAME" >&2
    exit 1
    ;;
  *.app) ;;
  *)
    echo "ERROR: Expected a .app product, got: $BUNDLE_NAME" >&2
    exit 1
    ;;
esac
FLUTTER_OUTPUT_DIR="$FLUTTER_PRODUCTS_DIR/$BUNDLE_NAME"

if [[ ! -d "$FLUTTER_OUTPUT_DIR" ]]; then
  echo "ERROR: Flutter build output not found at $FLUTTER_OUTPUT_DIR" >&2
  exit 1
fi

# ---------------------------------------------------------------------------
# 3. Build headless CLI binary
# ---------------------------------------------------------------------------
echo "==> Building headless CLI binary..."
rm -rf "$CLI_BUILD_DIR"
dart build cli -t bin/automation_studio_cli.dart -o build/cli

CLI_BINARY="$CLI_BUILD_DIR/bundle/bin/automation_studio_cli"
CLI_LIBS_DIR="$CLI_BUILD_DIR/bundle/lib"

if [[ ! -f "$CLI_BINARY" ]]; then
  echo "ERROR: CLI binary not found at $CLI_BINARY" >&2
  exit 1
fi

# ---------------------------------------------------------------------------
# 4. Bundle CLI + runner JAR into the .app
# ---------------------------------------------------------------------------
echo "==> Bundling CLI and runner JAR into $BUNDLE_NAME..."

MACOS_DIR="$FLUTTER_OUTPUT_DIR/Contents/MacOS"
LIB_DIR="$FLUTTER_OUTPUT_DIR/Contents/lib"
TOOLS_DIR="$FLUTTER_OUTPUT_DIR/Contents/Resources/tools"

mkdir -p "$MACOS_DIR" "$LIB_DIR" "$TOOLS_DIR"

cp "$CLI_BINARY" "$MACOS_DIR/automation_studio_cli"
chmod +x "$MACOS_DIR/automation_studio_cli"

# Copy all Dart runtime libraries produced by dart build cli.
for lib in "$CLI_LIBS_DIR"/*; do
  if [[ -f "$lib" ]]; then
    cp "$lib" "$LIB_DIR/"
  fi
done

cp "$RUNNER_JAR" "$TOOLS_DIR/groovy-runner-0.1.0.jar"

# ---------------------------------------------------------------------------
# 5. Verify bundle
# ---------------------------------------------------------------------------
echo "==> Signing assembled app bundle..."
# Adding the CLI and JAR changes Flutter's sealed resources. Re-sign the root
# bundle while retaining its existing entitlements and executable flags.
# Local builds use ad-hoc signing; a release identity can be supplied via env.
codesign --force --sign "$APP_CODESIGN_IDENTITY" \
  --preserve-metadata=entitlements,requirements,flags \
  "$FLUTTER_OUTPUT_DIR"

echo "==> Verifying bundle..."
codesign --verify --deep --strict "$FLUTTER_OUTPUT_DIR"
"$MACOS_DIR/automation_studio_cli" --version >/dev/null 2>&1 || {
  echo "ERROR: CLI binary failed to launch inside bundle" >&2
  exit 1
}

# ---------------------------------------------------------------------------
# 6. Build .dmg installer
# ---------------------------------------------------------------------------
echo "==> Building .dmg installer..."

DMG_DIR="$PROJECT_ROOT/build/macos"
DMG_STAGING="$DMG_DIR/dmg_staging"
DMG_PATH="$DMG_DIR/Automation Studio.dmg"

rm -rf "$DMG_STAGING"
mkdir -p "$DMG_STAGING"

cp -R "$FLUTTER_OUTPUT_DIR" "$DMG_STAGING/"
ln -sf /Applications "$DMG_STAGING/Applications"

rm -f "$DMG_PATH"
hdiutil create \
  -srcfolder "$DMG_STAGING" \
  -volname "$APP_NAME" \
  -fs HFS+ \
  -format UDZO \
  -ov \
  -o "$DMG_PATH"

rm -rf "$DMG_STAGING"

echo ""
echo "✅ Build complete!"
echo ""
echo "App bundle: $FLUTTER_OUTPUT_DIR"
echo "Installer:  $DMG_PATH"
echo ""
echo "To install for local testing:"
echo "  open \"$DMG_PATH\""
echo "  drag $BUNDLE_NAME to Applications"
echo ""
echo "Or via command line:"
echo "  rm -rf \"/Applications/$BUNDLE_NAME\""
echo "  cp -R \"$FLUTTER_OUTPUT_DIR\" /Applications/"
echo "  ln -sf \"/Applications/$BUNDLE_NAME/Contents/MacOS/automation_studio_cli\" /usr/local/bin/automation_studio"
echo ""
echo "Then run:"
echo "  automation_studio run <path-to-test-case.json> --profile default"

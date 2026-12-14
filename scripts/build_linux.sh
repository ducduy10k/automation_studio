#!/usr/bin/env bash
# Build and bundle Automation Studio for Linux including the headless CLI.
#
# Output: build/linux_x64_bundle/Automation Studio/
#
# The resulting directory contains:
#   automation_studio          Flutter GUI executable
#   lib/                       Flutter runtime libraries
#   data/                      Flutter assets
#   cli/
#     bin/automation_studio_cli   Headless CLI executable
#     lib/                        Dart AOT runtime libraries for the CLI
#     tools/
#       groovy-runner-0.1.0.jar   Java runner
#
# After installation, create a symlink manually or via package post-install:
#   ln -s /opt/automation-studio/cli/bin/automation_studio_cli /usr/local/bin/automation_studio

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

BUNDLE_DIR="$PROJECT_ROOT/build/linux_x64_bundle/Automation Studio"
FLUTTER_OUTPUT_DIR="$PROJECT_ROOT/build/linux/x64/release/bundle"
CLI_BUILD_DIR="$PROJECT_ROOT/build/cli"
RUNNER_JAR="$PROJECT_ROOT/tools/groovy-runner/target/groovy-runner-0.1.0.jar"

echo "==> Building Automation Studio for Linux..."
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
# 2. Build Flutter Linux app
# ---------------------------------------------------------------------------
echo "==> Building Flutter Linux app..."
flutter build linux --release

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
# 4. Assemble final bundle
# ---------------------------------------------------------------------------
echo "==> Assembling Linux bundle..."
rm -rf "$BUNDLE_DIR"
mkdir -p "$BUNDLE_DIR"

# Copy Flutter bundle contents.
cp -R "$FLUTTER_OUTPUT_DIR"/* "$BUNDLE_DIR/"

# Place CLI binary + runtime libs into a dedicated cli/ subfolder.
# Dart AOT runtime expects its shared libraries at ../lib/ relative to the
# executable, so we preserve the bin/ + lib/ layout produced by dart build cli.
CLI_DIR="$BUNDLE_DIR/cli"
mkdir -p "$CLI_DIR/bin" "$CLI_DIR/lib" "$CLI_DIR/tools"

cp "$CLI_BINARY" "$CLI_DIR/bin/automation_studio_cli"
chmod +x "$CLI_DIR/bin/automation_studio_cli"

for lib in "$CLI_LIBS_DIR"/*; do
  if [[ -f "$lib" ]]; then
    cp "$lib" "$CLI_DIR/lib/"
  fi
done

# Place runner JAR where the CLI can find it relative to its binary:
# cli/bin/automation_studio_cli -> ../tools/groovy-runner-0.1.0.jar
cp "$RUNNER_JAR" "$CLI_DIR/tools/groovy-runner-0.1.0.jar"

# ---------------------------------------------------------------------------
# 5. Verify bundle
# ---------------------------------------------------------------------------
echo "==> Verifying bundle..."
"$CLI_DIR/bin/automation_studio_cli" --version >/dev/null 2>&1 || {
  echo "ERROR: CLI binary failed to launch inside bundle" >&2
  exit 1
}

echo ""
echo "✅ Build complete: $BUNDLE_DIR"
echo ""
echo "To install for local testing:"
echo "  sudo rm -rf /opt/automation-studio"
echo "  sudo mkdir -p /opt/automation-studio"
echo "  sudo cp -R \"$BUNDLE_DIR\"/* /opt/automation-studio/"
echo "  sudo ln -sf /opt/automation-studio/cli/bin/automation_studio_cli /usr/local/bin/automation_studio"
echo ""
echo "Then run:"
echo "  automation_studio run <path-to-test-case.json> --profile default"

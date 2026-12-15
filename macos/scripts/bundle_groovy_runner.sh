#!/usr/bin/env bash
# Called by Xcode before code signing, including flutter run/build macos.
set -euo pipefail

if [[ -z "${TARGET_BUILD_DIR:-}" || -z "${UNLOCALIZED_RESOURCES_FOLDER_PATH:-}" ]]; then
  echo "This is an internal Xcode build step. Run scripts/build_macos.sh to create the macOS installer." >&2
  exit 1
fi

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
RUNNER_JAR="${AUTOMATION_STUDIO_RUNNER_JAR:-$PROJECT_ROOT/tools/groovy-runner/target/groovy-runner-0.1.0.jar}"

if [[ ! -f "$RUNNER_JAR" ]]; then
  echo "error: Groovy runner JAR missing: $RUNNER_JAR. Run: cd \"$PROJECT_ROOT/tools/groovy-runner\" && mvn clean package" >&2
  exit 1
fi

TOOLS_DIR="$TARGET_BUILD_DIR/$UNLOCALIZED_RESOURCES_FOLDER_PATH/tools"
mkdir -p "$TOOLS_DIR"
cp "$RUNNER_JAR" "$TOOLS_DIR/groovy-runner-0.1.0.jar"

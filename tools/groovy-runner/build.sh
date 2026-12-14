#!/usr/bin/env bash
# Build the Groovy runner fat JAR and append a row to BUILD_LOG.md.
# Usage: ./build.sh "Reason for rebuilding"

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

REASON="${1:-Routine rebuild}"
JAR="target/groovy-runner-0.1.0.jar"
LOG="BUILD_LOG.md"

echo "Building Groovy runner..."
mvn package -DskipTests -q

if [[ ! -f "$JAR" ]]; then
  echo "ERROR: $JAR not found after build." >&2
  exit 1
fi

DATE="$(date -u +%Y-%m-%d)"
COMMIT="$(git rev-parse --short HEAD 2>/dev/null || echo 'unknown')"
CHECKSUM="$(sha256sum "$JAR" | awk '{print $1}')"

# List Java source files that differ from the last commit or are uncommitted.
CHANGED_FILES="$(git diff --name-only HEAD -- src/main/java pom.xml 2>/dev/null | sed 's#^src/main/java/##' | paste -sd ', ' -)"
if [[ -z "$CHANGED_FILES" ]]; then
  CHANGED_FILES="(none since last commit)"
fi

# Determine the next row number by finding the highest existing entry number.
MAX_ENTRY="$(grep -oE '^\| [0-9]+ \|' "$LOG" 2>/dev/null | grep -oE '[0-9]+' | sort -n | tail -1)"
if [[ "$MAX_ENTRY" =~ ^[0-9]+$ ]]; then
  ROW_NUM=$((MAX_ENTRY + 1))
else
  ROW_NUM=1
fi

# Insert the new row before the separator line (last line starting with |---).
# We reconstruct the table by appending the new row right after the header separator.
TMP_LOG="$(mktemp)"
awk -v row="$ROW_NUM" -v date="$DATE" -v commit="$COMMIT" -v checksum="$CHECKSUM" -v files="$CHANGED_FILES" -v reason="$REASON" '
  /^\|[[:space:]]*#.*Date/ { print; next }
  /^\|[-]+\|/ {
    print
    printf "| %s | %s | `%s` | `%s` | %s | %s |\n", row, date, commit, checksum, files, reason
    next
  }
  { print }
' "$LOG" > "$TMP_LOG"

mv "$TMP_LOG" "$LOG"

echo "Build complete."
echo "  JAR:    $JAR"
echo "  Date:   $DATE"
echo "  Commit: $COMMIT"
echo "  SHA-256: $CHECKSUM"
echo "  Reason: $REASON"
echo "Entry appended to $LOG."

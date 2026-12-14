#!/usr/bin/env bash
set -euo pipefail

# Runs an Automation Studio Groovy script using the Java runner.
# This script does not require the Flutter UI.
#
# Usage:
#   ./run.sh --script path/to/test.groovy --objects path/to/objects.json --variables path/to/variables.json
#
# Extra JARs placed in the working directory's `libs/` folder are automatically
# added to the classpath so custom libraries (e.g. token utilities) can be used
# from Groovy scripts.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RUNNER_JAR="$SCRIPT_DIR/target/groovy-runner-0.1.0.jar"

if [[ ! -f "$RUNNER_JAR" ]]; then
    echo "Runner JAR not found: $RUNNER_JAR"
    echo "Build it first with: mvn clean package"
    exit 1
fi

LIBS_DIR="${LIBS_DIR:-$(pwd)/libs}"
CLASSPATH="$RUNNER_JAR"
if [[ -d "$LIBS_DIR" ]]; then
    for jar in "$LIBS_DIR"/*.jar; do
        [[ -f "$jar" ]] && CLASSPATH="$CLASSPATH:$jar"
    done
fi

exec java -cp "$CLASSPATH" com.automationstudio.groovy.GroovyRunner "$@"

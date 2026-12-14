# Build and bundle Automation Studio for Windows including the headless CLI.
#
# Output: build\windows_x64_bundle\Automation Studio\
#
# The resulting directory contains:
#   automation_studio.exe      Flutter GUI executable
#   automation_studio_cli.exe  Headless CLI executable
#   *.dll                      Flutter + Dart runtime libraries
#   data\                      Flutter assets
#   tools\
#     groovy-runner-0.1.0.jar  Java runner
#
# Run this script from the project root in PowerShell:
#   .\scripts\build_windows.ps1
#
# After installation, add the installation directory to PATH, or place
# automation_studio_cli.exe in a directory already on PATH.

param(
    [string]$OutputDir = "build\windows_x64_bundle\Automation Studio"
)

$ErrorActionPreference = "Stop"

$ProjectRoot = (Resolve-Path "$PSScriptRoot\..").Path
$FlutterOutputDir = "$ProjectRoot\build\windows\x64\runner\Release"
$CliBuildDir = "$ProjectRoot\build\cli"
$RunnerJar = "$ProjectRoot\tools\groovy-runner\target\groovy-runner-0.1.0.jar"

Write-Host "==> Building Automation Studio for Windows..."
Write-Host "    Project root: $ProjectRoot"

Set-Location "$ProjectRoot"

# ---------------------------------------------------------------------------
# 1. Build Java runner JAR
# ---------------------------------------------------------------------------
Write-Host "==> Building Groovy runner JAR..."
Set-Location "$ProjectRoot\tools\groovy-runner"
& mvn clean package -DskipTests -q
Set-Location "$ProjectRoot"

if (-not (Test-Path "$RunnerJar")) {
    Write-Error "Runner JAR not found at $RunnerJar"
    exit 1
}

# ---------------------------------------------------------------------------
# 2. Build Flutter Windows app
# ---------------------------------------------------------------------------
Write-Host "==> Building Flutter Windows app..."
& flutter build windows --release

if (-not (Test-Path "$FlutterOutputDir")) {
    Write-Error "Flutter build output not found at $FlutterOutputDir"
    exit 1
}

# ---------------------------------------------------------------------------
# 3. Build headless CLI binary
# ---------------------------------------------------------------------------
Write-Host "==> Building headless CLI binary..."
if (Test-Path "$CliBuildDir") {
    Remove-Item -Recurse -Force "$CliBuildDir"
}
& dart build cli -t bin\automation_studio_cli.dart -o build\cli

$CliBinary = "$CliBuildDir\bundle\bin\automation_studio_cli.exe"
$CliLibsDir = "$CliBuildDir\bundle\lib"

if (-not (Test-Path "$CliBinary")) {
    Write-Error "CLI binary not found at $CliBinary"
    exit 1
}

# ---------------------------------------------------------------------------
# 4. Assemble final bundle
# ---------------------------------------------------------------------------
Write-Host "==> Assembling Windows bundle..."
$BundleDir = "$ProjectRoot\$OutputDir"
if (Test-Path "$BundleDir") {
    Remove-Item -Recurse -Force "$BundleDir"
}
New-Item -ItemType Directory -Path "$BundleDir" -Force | Out-Null

# Copy Flutter bundle contents.
Copy-Item -Path "$FlutterOutputDir\*" -Destination "$BundleDir" -Recurse -Force

# Place CLI binary next to the Flutter executable.
Copy-Item "$CliBinary" "$BundleDir\automation_studio_cli.exe" -Force

# Copy all Dart runtime libraries produced by dart build cli.
# On Windows these are .dll files placed next to the executable or in lib/.
if (Test-Path "$CliLibsDir") {
    foreach ($lib in Get-ChildItem "$CliLibsDir" -File) {
        Copy-Item "$lib" "$BundleDir\" -Force
    }
}

# Also copy any .dll files from the CLI bin directory (some builds place them there).
$CliBinDir = "$CliBuildDir\bundle\bin"
if (Test-Path "$CliBinDir") {
    foreach ($dll in Get-ChildItem "$CliBinDir\*.dll" -File -ErrorAction SilentlyContinue) {
        Copy-Item "$dll" "$BundleDir\" -Force
    }
}

# Place runner JAR where the CLI can find it relative to its binary:
# automation_studio_cli.exe -> tools\groovy-runner-0.1.0.jar
$ToolsDir = "$BundleDir\tools"
New-Item -ItemType Directory -Path "$ToolsDir" -Force | Out-Null
Copy-Item "$RunnerJar" "$ToolsDir\groovy-runner-0.1.0.jar" -Force

# ---------------------------------------------------------------------------
# 5. Verify bundle
# ---------------------------------------------------------------------------
Write-Host "==> Verifying bundle..."
& "$BundleDir\automation_studio_cli.exe" --version | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Error "CLI binary failed to launch inside bundle"
    exit 1
}

Write-Host ""
Write-Host "✅ Build complete: $BundleDir"
Write-Host ""
Write-Host "To install: copy the contents of "$BundleDir" to a fixed location"
Write-Host "(e.g. C:\Program Files\Automation Studio) and add that directory to PATH."
Write-Host ""
Write-Host "Then run:"
Write-Host "  automation_studio_cli run <path-to-test-case.json> --profile default"

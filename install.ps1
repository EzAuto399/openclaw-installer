# openclaw-installer — install.ps1
# https://github.com/EzAuto399/openclaw-installer
# Author: Yo-Da Lai (https://yodalai.xyz)
# License: MIT
# Wraps the official OpenClaw installer (https://github.com/openclaw/openclaw, MIT).
# This is an independent third-party tool, not affiliated with OpenClaw maintainers.

$ErrorActionPreference = "Stop"

$MIN_NODE_MAJOR = 22
$MIN_NODE_MINOR = 14
$RECOMMENDED_NODE = 24

function Write-Info    ($m) { Write-Host "ℹ  $m" -ForegroundColor Cyan }
function Write-Success ($m) { Write-Host "✓  $m" -ForegroundColor Green }
function Write-Warn    ($m) { Write-Host "⚠  $m" -ForegroundColor Yellow }
function Write-Fail    ($m) { Write-Host "✗  $m" -ForegroundColor Red; exit 1 }
function Write-Step    ($m) { Write-Host "`n── $m ──" -ForegroundColor White }
function Confirm-Yes ($prompt) {
    $r = Read-Host "$prompt [y/N]"
    return $r -match '^[Yy]'
}

Write-Host @"

  ╔════════════════════════════════════════════════╗
  ║   OpenClaw 🦞 — Install (Windows)              ║
  ║   EzAuto399/openclaw-installer                   ║
  ║                                                ║
  ║   Yo-Da Lai (yodalai.xyz) — independent tool   ║
  ╚════════════════════════════════════════════════╝

  Wraps the official OpenClaw installer with Windows-native
  prerequisite handling (Node.js via winget).

"@

if (-not (Confirm-Yes "Continue?")) { Write-Info "Aborted."; exit 0 }

Write-Step "Checking winget"
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Host @"
✗ winget is not available.

Install 'App Installer' from Microsoft Store, or get it from:
  https://aka.ms/getwinget

Then re-run this script.
"@ -ForegroundColor Red
    exit 1
}
Write-Success "winget available"

Write-Step "Checking Node.js"
function Test-NodeOk {
    if (-not (Get-Command node -ErrorAction SilentlyContinue)) { return $false }
    $v = (node -v) -replace '^v', ''
    $parts = $v -split '\.'
    $major = [int]$parts[0]
    $minor = [int]$parts[1]
    if ($major -gt $MIN_NODE_MAJOR) { return $true }
    if ($major -eq $MIN_NODE_MAJOR -and $minor -ge $MIN_NODE_MINOR) { return $true }
    return $false
}

if (Test-NodeOk) {
    Write-Success "Node.js $(node -v) ✓"
}
else {
    if (Get-Command node -ErrorAction SilentlyContinue) {
        Write-Warn "Node.js $(node -v) is too old (need 22.14+ or 24+)"
    }
    else {
        Write-Warn "Node.js not installed"
    }
    if (Confirm-Yes "Install Node.js $RECOMMENDED_NODE LTS now?") {
        Write-Info "Running: winget install OpenJS.NodeJS.LTS"
        winget install --id OpenJS.NodeJS.LTS --silent --accept-source-agreements --accept-package-agreements
        $env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
        if (-not (Test-NodeOk)) {
            Write-Fail "Node installed but not on PATH. Close this PowerShell, open a new one, re-run."
        }
        Write-Success "Node.js $(node -v) installed"
    }
    else {
        Write-Fail "Cannot continue without Node.js."
    }
}

if (-not (Get-Command npm -ErrorAction SilentlyContinue)) {
    Write-Fail "npm not found."
}
Write-Success "npm $(npm -v) ✓"

Write-Step "Installing OpenClaw"
if (Get-Command openclaw -ErrorAction SilentlyContinue) {
    $current = (openclaw --version 2>$null)
    Write-Warn "OpenClaw already installed (version $current)"
    if (Confirm-Yes "Update to latest?") {
        npm install -g openclaw@latest
        Write-Success "Updated"
    }
    else { Write-Info "Keeping current version" }
}
else {
    Write-Info "Installing openclaw@latest globally..."
    npm install -g openclaw@latest
    $env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
    if (-not (Get-Command openclaw -ErrorAction SilentlyContinue)) {
        Write-Warn "openclaw command not on PATH — close PowerShell and open a new one."
        exit 0
    }
    Write-Success "OpenClaw installed"
}

Write-Step "Onboarding"
Write-Host @"
Next: openclaw onboard --install-daemon

Walks you through:
  - LLM provider selection
  - API key setup
  - Daemon installation
  - Config at C:\Users\<you>\.openclaw\openclaw.json

"@

if (Confirm-Yes "Run onboarding now?") {
    openclaw onboard --install-daemon
    Write-Success "Onboarding complete"
}
else {
    Write-Info "Skipped. Run later: openclaw onboard --install-daemon"
}

Write-Host @"

  ╔════════════════════════════════════════════════╗
  ║   ✓ OpenClaw is ready                          ║
  ╚════════════════════════════════════════════════╝

  Open the dashboard:
    openclaw dashboard       # → http://127.0.0.1:18789/

  Connect a channel:
    openclaw channels list
    openclaw channels add telegram

  Help:
    openclaw --help
    openclaw doctor

  Official OpenClaw repo: https://github.com/openclaw/openclaw

"@

if (Confirm-Yes "Open the dashboard now?") {
    Start-Process "openclaw" -ArgumentList "dashboard"
    Write-Info "Dashboard launching at http://127.0.0.1:18789/"
}

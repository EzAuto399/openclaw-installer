#!/usr/bin/env bash
# openclaw-installer — install.sh
# https://github.com/EzAuto399/openclaw-installer
# Author: Yo-Da Lai (https://yodalai.xyz)
# License: MIT
# Wraps the official OpenClaw installer (https://github.com/openclaw/openclaw, MIT).
# This is an independent third-party tool, not affiliated with OpenClaw maintainers.

set -euo pipefail

MIN_NODE_MAJOR=22
MIN_NODE_MINOR=14
RECOMMENDED_NODE=24

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
BLUE='\033[0;34m'; BOLD='\033[1m'; NC='\033[0m'

info()    { echo -e "${BLUE}ℹ${NC}  $*"; }
success() { echo -e "${GREEN}✓${NC}  $*"; }
warn()    { echo -e "${YELLOW}⚠${NC}  $*"; }
fail()    { echo -e "${RED}✗${NC}  $*"; exit 1; }
step()    { echo -e "\n${BOLD}── $* ──${NC}"; }
confirm() { read -p "$1 [y/N] " -n 1 -r; echo; [[ $REPLY =~ ^[Yy]$ ]]; }

cat <<EOF

  ╔════════════════════════════════════════════════╗
  ║   OpenClaw 🦞 — Install                        ║
  ║   EzAuto399/openclaw-installer                   ║
  ║                                                ║
  ║   Yo-Da Lai (yodalai.xyz) — independent tool   ║
  ╚════════════════════════════════════════════════╝

  Wraps the official OpenClaw installer with cross-platform
  prerequisite handling (Node.js).

  Steps:
    1. Detect platform (macOS / Linux / WSL2)
    2. Install Node.js ${RECOMMENDED_NODE} if missing
    3. npm install -g openclaw@latest
    4. openclaw onboard --install-daemon
    5. openclaw dashboard

EOF

if ! confirm "Continue?"; then info "Aborted."; exit 0; fi
[[ "$EUID" -eq 0 ]] && fail "Don't run as root. Run as your normal user."

step "Detecting platform"
case "$(uname -s)" in
    Darwin*)
        OS="macos"; ARCH="$(uname -m)"; success "macOS ($ARCH)"
        ;;
    Linux*)
        if grep -qiE "(microsoft|wsl)" /proc/version 2>/dev/null; then
            OS="wsl"; success "WSL2"
        else
            OS="linux"; success "Linux"
        fi
        if [ -f /etc/os-release ]; then
            . /etc/os-release
            DISTRO="${ID:-unknown}"; info "Distribution: $DISTRO"
        else DISTRO="unknown"; fi
        ;;
    *)
        cat <<EOF
${RED}✗${NC} Unsupported platform: $(uname -s)
For native Windows, use install.ps1.
EOF
        exit 1
        ;;
esac

step "Checking Node.js"
node_ok() {
    command -v node >/dev/null 2>&1 || return 1
    local v major minor
    v=$(node -v | sed 's/v//')
    major=$(echo "$v" | cut -d. -f1)
    minor=$(echo "$v" | cut -d. -f2)
    [ "$major" -gt "$MIN_NODE_MAJOR" ] && return 0
    [ "$major" -eq "$MIN_NODE_MAJOR" ] && [ "$minor" -ge "$MIN_NODE_MINOR" ] && return 0
    return 1
}

install_node_macos() {
    if ! command -v brew >/dev/null 2>&1; then
        info "Installing Homebrew (will request sudo password)..."
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
        if [[ "${ARCH:-}" == "arm64" ]]; then
            eval "$(/opt/homebrew/bin/brew shellenv)"
        else
            eval "$(/usr/local/bin/brew shellenv)"
        fi
    fi
    info "Installing Node.js via Homebrew..."
    brew install node@${RECOMMENDED_NODE}
    brew link --overwrite node@${RECOMMENDED_NODE} 2>/dev/null || true
}

install_node_debian() {
    info "Installing Node.js ${RECOMMENDED_NODE} via NodeSource..."
    sudo apt-get update -y
    sudo apt-get install -y curl ca-certificates
    curl -fsSL "https://deb.nodesource.com/setup_${RECOMMENDED_NODE}.x" | sudo -E bash -
    sudo apt-get install -y nodejs
}

install_node_fedora() {
    info "Installing Node.js ${RECOMMENDED_NODE} via NodeSource..."
    curl -fsSL "https://rpm.nodesource.com/setup_${RECOMMENDED_NODE}.x" | sudo bash -
    sudo dnf install -y nodejs
}

if node_ok; then
    success "Node.js $(node -v) ✓"
else
    if command -v node >/dev/null 2>&1; then
        warn "Node.js $(node -v) is too old (need 22.14+ or 24+)"
    else
        warn "Node.js not installed"
    fi
    if confirm "Install Node.js ${RECOMMENDED_NODE} now?"; then
        case "$OS" in
            macos) install_node_macos ;;
            linux|wsl)
                case "$DISTRO" in
                    ubuntu|debian) install_node_debian ;;
                    fedora|rhel|centos) install_node_fedora ;;
                    *) fail "Unsupported Linux distro: $DISTRO" ;;
                esac
                ;;
        esac
        node_ok || fail "Node install completed but version still fails check. Open new terminal and try again."
        success "Node.js $(node -v) installed"
    else
        fail "Cannot continue without Node.js."
    fi
fi

command -v npm >/dev/null 2>&1 || fail "npm not found."
success "npm $(npm -v) ✓"

step "Installing OpenClaw"
if command -v openclaw >/dev/null 2>&1; then
    CURRENT=$(openclaw --version 2>/dev/null || echo "unknown")
    warn "OpenClaw already installed (version $CURRENT)"
    if confirm "Update to latest?"; then
        npm install -g openclaw@latest
        success "Updated"
    else
        info "Keeping current version"
    fi
else
    info "Installing openclaw@latest globally..."
    NPM_PREFIX=$(npm config get prefix)
    if [ -w "$NPM_PREFIX" ]; then
        npm install -g openclaw@latest
    else
        warn "Global npm dir not writable — using sudo"
        sudo npm install -g openclaw@latest
    fi
    success "OpenClaw installed"
fi

step "Onboarding"
cat <<EOF
Next: openclaw onboard --install-daemon

Walks you through:
  - LLM provider selection
  - API key setup
  - Daemon installation
  - Config at ~/.openclaw/openclaw.json

EOF

if confirm "Run onboarding now?"; then
    openclaw onboard --install-daemon
    success "Onboarding complete"
else
    info "Skipped. Run later: openclaw onboard --install-daemon"
fi

cat <<EOF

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

EOF

if confirm "Open the dashboard now?"; then
    openclaw dashboard &
    info "Dashboard launching at http://127.0.0.1:18789/"
fi

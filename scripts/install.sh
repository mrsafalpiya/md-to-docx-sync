#!/usr/bin/env bash
# Build md-to-docx-sync as a self-contained single-file binary and install it.
# Works on Linux and macOS (x64 and arm64).
#
# Usage:
#   scripts/install.sh                 # build + install to ~/.local/bin
#   scripts/install.sh --prefix /usr/local   # install to /usr/local/bin (may need sudo)
#   scripts/install.sh --build-only    # build into ./dist/<rid>/ without installing
#   scripts/install.sh --uninstall     # remove the installed binary
#
# Environment overrides: PREFIX, RID (e.g. linux-musl-x64), CONFIGURATION.
set -euo pipefail

APP_NAME="md-to-docx-sync"
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT="$REPO_ROOT/md-to-docx-sync.csproj"
PREFIX="${PREFIX:-$HOME/.local}"
CONFIGURATION="${CONFIGURATION:-Release}"
MODE="install"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --prefix) PREFIX="$2"; shift 2 ;;
    --prefix=*) PREFIX="${1#*=}"; shift ;;
    --build-only) MODE="build"; shift ;;
    --uninstall) MODE="uninstall"; shift ;;
    -h|--help) sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
done

BIN_DIR="$PREFIX/bin"
TARGET="$BIN_DIR/$APP_NAME"

if [[ "$MODE" == "uninstall" ]]; then
  if [[ -e "$TARGET" ]]; then
    rm -f "$TARGET"
    echo "Removed $TARGET"
  else
    echo "$TARGET is not installed."
  fi
  exit 0
fi

# Detect runtime identifier.
if [[ -z "${RID:-}" ]]; then
  case "$(uname -s)" in
    Linux)
      os="linux"
      # Alpine and other musl-based distros need the musl runtime.
      if ldd --version 2>&1 | grep -qi musl; then os="linux-musl"; fi
      ;;
    Darwin) os="osx" ;;
    *) echo "Unsupported OS: $(uname -s). Use scripts/install.ps1 on Windows." >&2; exit 1 ;;
  esac
  case "$(uname -m)" in
    x86_64|amd64) arch="x64" ;;
    arm64|aarch64) arch="arm64" ;;
    *) echo "Unsupported architecture: $(uname -m)" >&2; exit 1 ;;
  esac
  RID="$os-$arch"
fi

# Check for the .NET SDK.
if ! command -v dotnet >/dev/null 2>&1; then
  cat >&2 <<'EOF'
The .NET SDK was not found. Install the .NET 10 SDK first, e.g.:
  mise use -g dotnet@10                 (any OS, via mise)
  sudo dnf install dotnet-sdk-10.0      (Fedora)
  sudo apt install dotnet-sdk-10.0      (Ubuntu)
  brew install --cask dotnet-sdk        (macOS)
  or https://dotnet.microsoft.com/download
EOF
  exit 1
fi
sdk_major="$(dotnet --version 2>/dev/null | cut -d. -f1)"
if [[ -z "$sdk_major" || "$sdk_major" -lt 10 ]]; then
  echo "The .NET 10 SDK or newer is required (found: $(dotnet --version 2>/dev/null || echo none))." >&2
  exit 1
fi

export DOTNET_CLI_TELEMETRY_OPTOUT="${DOTNET_CLI_TELEMETRY_OPTOUT:-1}"
export DOTNET_NOLOGO=1

OUT_DIR="$REPO_ROOT/dist/$RID"
echo "==> Building $APP_NAME ($CONFIGURATION, $RID)"
dotnet publish "$PROJECT" \
  -c "$CONFIGURATION" \
  -r "$RID" \
  --self-contained true \
  -p:PublishSingleFile=true \
  -p:IncludeNativeLibrariesForSelfExtract=true \
  -p:DebugType=None \
  -o "$OUT_DIR"

BUILT="$OUT_DIR/$APP_NAME"
if [[ ! -f "$BUILT" ]]; then
  echo "Build finished but $BUILT was not found." >&2
  exit 1
fi
echo "==> Built $BUILT"

if [[ "$MODE" == "build" ]]; then
  exit 0
fi

echo "==> Installing to $TARGET"
mkdir -p "$BIN_DIR"
install -m 0755 "$BUILT" "$TARGET"

# Clear the quarantine flag on macOS so Gatekeeper doesn't block a local build.
if [[ "$(uname -s)" == "Darwin" ]]; then
  xattr -d com.apple.quarantine "$TARGET" 2>/dev/null || true
fi

echo "==> Installed $APP_NAME to $TARGET"

case ":$PATH:" in
  *":$BIN_DIR:"*) ;;
  *)
    echo
    echo "NOTE: $BIN_DIR is not on your PATH. Add this to your shell profile:"
    echo "  export PATH=\"$BIN_DIR:\$PATH\""
    ;;
esac

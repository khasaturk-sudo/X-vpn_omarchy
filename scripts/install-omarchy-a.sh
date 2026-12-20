#!/usr/bin/env bash
set -euo pipefail

APPIMAGE="${1:-}"
if [[ -z "$APPIMAGE" ]]; then
  echo "Usage: $0 /absolute/or/relative/path/to/XVPN-aarch64.AppImage" >&2
  exit 2
fi
if [[ ! -f "$APPIMAGE" ]]; then
  echo "AppImage not found: $APPIMAGE" >&2
  exit 1
fi

APPIMAGE="$(cd "$(dirname "$APPIMAGE")" && pwd)/$(basename "$APPIMAGE")"
DESCRIPTION="$(file -b "$APPIMAGE")"
if ! grep -Eiq 'aarch64|ARM64' <<<"$DESCRIPTION"; then
  echo "Refusing non-ARM64 AppImage: $DESCRIPTION" >&2
  exit 1
fi

ROOT="${HOME}/.local"
APP_DIR="$ROOT/opt/x-vpn"
BIN="$APP_DIR/XVPN-aarch64.AppImage"
DESKTOP_DIR="$ROOT/share/applications"
ICON_DIR="$ROOT/share/icons/hicolor/256x256/apps"
DESKTOP="$DESKTOP_DIR/x-vpn.desktop"

install -d "$APP_DIR" "$DESKTOP_DIR" "$ICON_DIR"
install -m 0755 "$APPIMAGE" "$BIN"
install -m 0644 "$(dirname "$0")/../icons/256x256.png" "$ICON_DIR/x-vpn.png"

# Desktop Entry quoting: escape backslashes and double quotes in the absolute path.
EXEC_PATH="$(printf '%s' "$BIN" | sed 's/\\/\\\\/g; s/"/\\"/g')"
cat > "$DESKTOP" <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=X VPN
Comment=Desktop VPN client
Exec=env APPIMAGE_EXTRACT_AND_RUN=1 "$EXEC_PATH"
Icon=x-vpn
Terminal=false
Categories=Network;Security;
StartupNotify=true
EOF
chmod 0644 "$DESKTOP"

if command -v desktop-file-validate >/dev/null 2>&1; then
  desktop-file-validate "$DESKTOP"
fi

echo "Installed X VPN for the current user:"
echo "  AppImage: $BIN"
echo "  Launcher: $DESKTOP"
echo "The launcher uses APPIMAGE_EXTRACT_AND_RUN=1, so FUSE is not required."
echo "TUN mode still requests administrator authentication through pkexec."

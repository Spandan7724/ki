#!/usr/bin/env bash
# Build ki, install it to ~/.local/bin and add it to the app launcher.
# Everything else (start at login, the shortcut, blur, providers) is set up from ki's
# own popup: open "ki" from your app launcher after this.
set -euo pipefail
cd "$(dirname "$0")"

cargo build --release

BIN="$HOME/.local/bin/ki"
# Stop a running ki so the new binary takes over.
pkill -x ki 2>/dev/null || true
install -Dm755 target/release/ki "$BIN"

APPS="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
mkdir -p "$APPS"
cat > "$APPS/ki.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=ki
Comment=Ask about selected text
Exec=$BIN
Terminal=false
NoDisplay=false
Categories=Development;Education;
EOF

# If start at login was already on, restart the service with the new binary.
if systemctl --user is-enabled ki.service >/dev/null 2>&1; then
  systemctl --user restart ki.service
fi

echo "Installed $BIN"
echo "Open ki from your app launcher to finish setup."

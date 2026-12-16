#!/bin/bash
# Game Library installer for Mac: Tailscale + Moonlight + a "Game Library" shortcut on the Desktop.
# Run:  curl -fsSL https://raw.githubusercontent.com/CZutavern/game-library-mac/main/Install-Mac.command | bash
set -u
HOST="skylord.tail180b68.ts.net"
APPDIR="$HOME/Applications"
MOON="$APPDIR/Moonlight.app"
mkdir -p "$APPDIR"
say() { printf '\n== %s\n' "$*"; }
ask() { read -r -p "$1" REPLY </dev/tty; }

say "Step 1 of 4: Tailscale (the private link to the game PC)"
TS=""
for p in /Applications/Tailscale.app "$APPDIR/Tailscale.app"; do [ -d "$p" ] && TS="$p"; done
if [ -z "$TS" ]; then
  echo "Tailscale is not installed. Opening the App Store page: click Get / Install."
  open "https://apps.apple.com/app/tailscale/id1475387142"
  ask "When it is installed, press Return here... "
  for p in /Applications/Tailscale.app "$APPDIR/Tailscale.app"; do [ -d "$p" ] && TS="$p"; done
fi
if [ -n "$TS" ]; then open "$TS"; fi
echo "Open Tailscale from the menu bar, then use the invite link Colton sent you and sign in with Google/Apple/etc."
ask "When Tailscale says you are connected, press Return... "

say "Step 2 of 4: checking you can reach the game PC"
OK=0
for i in 1 2 3 4 5 6; do
  if nc -z -G 4 "$HOST" 47989 2>/dev/null; then OK=1; break; fi
  sleep 3
done
if [ "$OK" = 1 ]; then echo "Connected to the game PC."; else
  echo "Could not reach $HOST yet. Make sure Tailscale is ON and the invite was accepted."
  echo "(The game PC may also be asleep: tell Colton. Continuing anyway.)"
fi

say "Step 3 of 4: Moonlight (the game streaming app)"
if [ ! -d "$MOON" ]; then
  URL=$(curl -fsSL https://api.github.com/repos/moonlight-stream/moonlight-qt/releases/latest | grep -o 'https://[^"]*Moonlight-[0-9.]*\.dmg' | head -1)
  if [ -z "$URL" ]; then echo "Could not find the Moonlight download. Get it from https://moonlight-stream.org and rerun."; exit 1; fi
  TMP=$(mktemp -d); echo "Downloading $URL"
  curl -fL "$URL" -o "$TMP/Moonlight.dmg" || { echo "Download failed."; exit 1; }
  hdiutil attach -nobrowse -quiet -mountpoint "$TMP/mnt" "$TMP/Moonlight.dmg" || { echo "Could not open the download."; exit 1; }
  cp -R "$TMP/mnt/Moonlight.app" "$APPDIR/"
  hdiutil detach -quiet "$TMP/mnt"; rm -rf "$TMP"
fi
BIN="$MOON/Contents/MacOS/Moonlight"
[ -x "$BIN" ] || { echo "Moonlight did not install correctly."; exit 1; }
echo "Moonlight is ready."

say "Step 4 of 4: pairing with the game PC"
echo "A 4-digit PIN will appear below. Send that PIN to Colton; he enters it on the PC and pairing finishes by itself."
"$BIN" pair "$HOST"

LAUNCH="$HOME/Desktop/Game Library.command"
cat > "$LAUNCH" <<LAUNCHER
#!/bin/bash
# Opens the Game Library on the game PC. Quit the stream with Ctrl+Option+Shift+Q.
exec "$BIN" stream $HOST "Game Library" --1080 --fps 60 --bitrate 20000 --display-mode borderless --game-optimization --keep-awake --quit-after
LAUNCHER
chmod +x "$LAUNCH"
say "Done. Double-click \"Game Library\" on your Desktop to play (use a game controller)."
ask "Press Return to close... "

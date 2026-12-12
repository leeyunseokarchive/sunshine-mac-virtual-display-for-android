#!/bin/zsh
# Installs the "Virtual Display" app for Sunshine on macOS.
#   ./install.sh        builds the helper, copies the scripts, adds the app to Sunshine
#   ./install.sh -y     same, with the default answers
set -e
REPO=${0:A:h}
SUNSHINE_DIR=~/.config/sunshine
DEST=$SUNSHINE_DIR/virtual-display
APP_NAME="Virtual Display"
YES=0; [ "$1" = -y ] && YES=1
say() { print -r -- "==> $*"; }
fail() { print -r -- "error: $*" >&2; exit 1; }
ask() {   # ask "question" default(y|n)
  local a; [ $YES = 1 ] && { [ $2 = y ]; return; }
  read "a?$1 [$( [ $2 = y ] && echo Y/n || echo y/N )] "; a=${a:-$2}; [[ $a = [yY]* ]]
}

# 1. Check the Mac
[ "$(uname)" = Darwin ] || fail "this is for macOS"
major=$(sw_vers -productVersion | cut -d. -f1)
[ $major -ge 14 ] || say "warning: macOS $(sw_vers -productVersion) is untested (tested on macOS 26)"
xcode-select -p >/dev/null 2>&1 && command -v clang >/dev/null || {
  xcode-select --install 2>/dev/null || true
  fail "the Xcode Command Line Tools are needed to build the helper. Finish their install, then run ./install.sh again."
}
[ -d /Applications/Sunshine.app ] || fail "Sunshine is not in /Applications. Install Sunshine first: https://github.com/SunshineStream/Sunshine/releases"
[ -d $SUNSHINE_DIR ] || fail "$SUNSHINE_DIR not found. Open Sunshine once and finish its setup, then run ./install.sh again."
ver=$(plutil -extract CFBundleShortVersionString raw -o - /Applications/Sunshine.app/Contents/Info.plist 2>/dev/null || echo unknown)
say "Sunshine $ver"
v=$(echo $ver | cut -d. -f1-2)   # year.monthday
if [ $ver != unknown ] && [ "$(printf '%s\n' $v 2026.914 | sort -t. -k1,1n -k2,2n | tail -1)" = 2026.914 ]; then
  say "warning: Sunshine 2026.914 and older did not send a still virtual display (black screen until something moved)."
  say "         Use a newer build (tested: 2026.1210.14002 pre-release)."
fi

# 2. Build the helper and copy the scripts
mkdir -p $DEST
say "building smvd-display"
clang -fobjc-arc -O2 -Wall -framework AppKit -framework CoreGraphics -framework IOKit \
  $REPO/src/smvd-display.m -o $DEST/smvd-display
cp $REPO/scripts/*.sh $DEST/
chmod +x $DEST/smvd-display $DEST/{on,off,wait,scroll_reverser}.sh

# 3. Settings (kept if you install again)
if [ ! -f $DEST/settings.conf ]; then
  sr=off
  [ -d "/Applications/Scroll Reverser.app" ] && ask "Scroll Reverser found. Quit it during sessions so touch scrolling isn't flipped?" y && sr=on
  lock=lock
  ask "Lock the Mac and turn its screens off when a session ends?" y || lock=none
  cat > $DEST/settings.conf <<CONF
# Virtual Display settings. Takes effect from the next session.
GRACE=60                # seconds to wait for a reconnect after the connection drops
END_ACTION=$lock  # after a session: lock (lock + screens off) | sleep | none
SCROLL_REVERSER=$sr  # on: quit Scroll Reverser during a session, so touch scrolling isn't flipped
CONF
fi
say "settings: $DEST/settings.conf"

# 4. Add the app to Sunshine (a backup of apps.json is kept)
APPS=$SUNSHINE_DIR/apps.json
[ -f $APPS ] && cp $APPS $APPS.bak-$(date +%Y%m%d-%H%M%S)
/usr/bin/python3 - "$APPS" "$APP_NAME" "$DEST" <<'PY'
import json, os, sys
path, name, dest = sys.argv[1:]
data = json.load(open(path)) if os.path.exists(path) else {}
data.setdefault("env", {})          # Sunshine fails to read the file without it
apps = [a for a in data.get("apps", []) if a.get("name") != name]
apps.insert(0, {
    "name": name,
    "image-path": "desktop.png",
    "cmd": f"{dest}/wait.sh",
    "auto-detach": "false",
    "wait-all": "true",
    "prep-cmd": [{"do": f"{dest}/on.sh", "undo": f"{dest}/off.sh"}],
})
data["apps"] = apps
json.dump(data, open(path, "w"), indent=2)
PY
say "added \"$APP_NAME\" to $APPS"

# 5. Restart Sunshine so it sees the new app
if ask "Restart Sunshine now? (ends a stream in progress)" y; then
  pkill -x Sunshine || true
  for i in {1..20}; do pgrep -x Sunshine >/dev/null || break; sleep 0.5; done
  open -g -a /Applications/Sunshine.app
  say "Sunshine restarted"
else
  say "restart Sunshine later to see the new app"
fi
say "done. In Artemis or Moonlight, open your Mac and start \"$APP_NAME\"."

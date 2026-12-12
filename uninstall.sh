#!/bin/zsh
# Removes the "Virtual Display" app: ends a session in progress, removes the app from Sunshine,
# deletes ~/.config/sunshine/virtual-display.
SUNSHINE_DIR=~/.config/sunshine
DEST=$SUNSHINE_DIR/virtual-display
APP_NAME="Virtual Display"
if pgrep -f "smvd-display run" >/dev/null; then
  echo "==> ending the session in progress"
  pkill -TERM -f "smvd-display run"
  for i in {1..40}; do pgrep -f "smvd-display run" >/dev/null || break; sleep 0.25; done
fi
[ -x $DEST/smvd-display ] && $DEST/smvd-display restore >/dev/null   # screens back if a session crashed
[ -f $DEST/sr_paused ] && open -g -a "Scroll Reverser"
APPS=$SUNSHINE_DIR/apps.json
if [ -f $APPS ]; then
  cp $APPS $APPS.bak-$(date +%Y%m%d-%H%M%S)
  /usr/bin/python3 - "$APPS" "$APP_NAME" <<'PY'
import json, sys
path, name = sys.argv[1:]
data = json.load(open(path))
data.setdefault("env", {})
data["apps"] = [a for a in data.get("apps", []) if a.get("name") != name]
json.dump(data, open(path, "w"), indent=2)
PY
  echo "==> removed \"$APP_NAME\" from $APPS"
fi
rm -rf $DEST && echo "==> removed $DEST"
echo "==> done. Restart Sunshine to update its app list."

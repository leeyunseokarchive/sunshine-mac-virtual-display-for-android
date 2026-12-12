#!/bin/zsh
# Sunshine app command, alive for the whole session. Quit in the app ends it right away; a dropped
# connection ends it after GRACE seconds, so a quick reconnect gets the same desktop back.
source ${0:A:h}/common.sh
SUNSHINE_LOG=${DIR:h}/sunshine.log
sleep 10; gone=0
while true; do
  if tail -n 500 $SUNSHINE_LOG | grep -E "CLIENT (CONNECTED|DISCONNECTED)" | tail -1 | grep -q DISCONNECTED; then
    gone=$((gone + 2)); [ $gone -ge $GRACE ] && { log "no reconnect for ${GRACE}s, ending session"; exit 0; }
  else gone=0; fi
  sleep 2
done

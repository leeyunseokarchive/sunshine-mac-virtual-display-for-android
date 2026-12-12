#!/bin/zsh
# Sunshine "do" command: a virtual display sized for the phone becomes the only display.
source ${0:A:h}/common.sh
log "ON ${SUNSHINE_CLIENT_NAME} ${SUNSHINE_CLIENT_WIDTH}x${SUNSHINE_CLIENT_HEIGHT}@${SUNSHINE_CLIENT_FPS}"
if helper_running; then
  log "reconnect, virtual display already up"
else
  rm -f $DIR/ready
  nohup $DIR/smvd-display run --width ${SUNSHINE_CLIENT_WIDTH:-1920} --height ${SUNSHINE_CLIENT_HEIGHT:-1080} \
    --hz ${SUNSHINE_CLIENT_FPS:-60} --client "${SUNSHINE_CLIENT_NAME:-client}" &!
  for i in {1..40}; do [ -f $DIR/ready ] && break; sleep 0.25; done
  [ -f $DIR/ready ] || log "virtual display not ready, streaming the normal screens"
fi
[ $SCROLL_REVERSER = on ] && $DIR/scroll_reverser.sh pause
exit 0

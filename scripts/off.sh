#!/bin/zsh
# Sunshine "undo" command (smvd-display also runs it if Sunshine dies): remember the size, lock,
# bring the Mac's screens back, restart Scroll Reverser, turn the screens off.
source ${0:A:h}/common.sh
log "OFF (end action: $END_ACTION)"
$DIR/smvd-display remember
[ $END_ACTION != none ] && $DIR/smvd-display lock   # lock first, so the Mac's screens come back locked
pkill -TERM -a -f "smvd-display run"
for i in {1..40}; do helper_running || break; sleep 0.25; done
helper_running && { log "display helper stuck, killing it"; pkill -9 -a -f "smvd-display run"; sleep 1; }
$DIR/smvd-display restore   # only does something if the helper could not clean up
[ $SCROLL_REVERSER = on ] && $DIR/scroll_reverser.sh resume
case $END_ACTION in
  lock)  sleep 2; pmset displaysleepnow; log "locked, screens off" ;;
  sleep) sleep 2; log "locked, going to sleep"; pmset sleepnow ;;
esac
exit 0

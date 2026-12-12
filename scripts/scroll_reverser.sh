#!/bin/zsh
# pause | resume Scroll Reverser. While streaming it would also flip the phone's touch scrolling.
source ${0:A:h}/common.sh
case $1 in
  pause)  pgrep -x "Scroll Reverser" >/dev/null && { touch $DIR/sr_paused; pkill -x "Scroll Reverser"; log "Scroll Reverser paused"; } ;;
  resume) [ -f $DIR/sr_paused ] && { rm -f $DIR/sr_paused; open -g -a "Scroll Reverser"; log "Scroll Reverser resumed"; } ;;
esac
exit 0

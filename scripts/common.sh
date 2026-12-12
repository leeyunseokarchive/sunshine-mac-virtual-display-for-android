# Shared by the scripts in this folder. Your settings go in settings.conf (next to this file).
DIR=${0:A:h}
GRACE=60                # seconds to wait for a reconnect after the connection drops
END_ACTION=lock         # after a session: lock (lock + screens off) | sleep | none
SCROLL_REVERSER=off     # on: quit Scroll Reverser during a session, so touch scrolling isn't flipped
[ -f $DIR/settings.conf ] && source $DIR/settings.conf
LOG=$DIR/smvd.log
[ -f $LOG ] && [ $(wc -c < $LOG) -gt 1000000 ] && { tail -n 2000 $LOG > $LOG.tmp; mv $LOG.tmp $LOG; }
exec >> $LOG 2>&1
log() { print -r -- "[$(date '+%F %T')] $*"; }
# -a: also match our own ancestors (off.sh can be started by smvd-display itself)
helper_running() { pgrep -a -f "smvd-display run" >/dev/null; }

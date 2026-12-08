#!/system/bin/sh
MODDIR=${0%/*}
[ "$MODDIR" != "$0" ] || MODDIR=.
. "$MODDIR/common.sh"

[ "$(id -u)" = 0 ] || exit 1
if [ -f "$HAS_STATE_DIR/original" ]; then
  has_restore_original || exit 1
fi
rm -f "$HAS_STATE_DIR/original" "$HAS_STATE_DIR/mode"

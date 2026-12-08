#!/system/bin/sh
MODDIR=${0%/*}
[ "$MODDIR" != "$0" ] || MODDIR=.

until [ "$(getprop sys.boot_completed)" = 1 ]; do
  sleep 2
done

exec sh "$MODDIR/control.sh" reapply

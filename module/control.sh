#!/system/bin/sh
MODDIR=${0%/*}
[ "$MODDIR" != "$0" ] || MODDIR=.
. "$MODDIR/common.sh"

usage() {
  printf '%s\n' '用法：control.sh status | toggle | set assistant|xiaoai | reapply | restore'
}

command=${1:-status}
case "$command" in
  help|-h|--help) usage; exit 0 ;;
  set)
    case "${2:-}" in assistant|xiaoai) ;; *) usage; exit 2 ;; esac
    ;;
  status|toggle|reapply|restore) ;;
  *) usage; exit 2 ;;
esac
[ "$(id -u)" = 0 ] || { printf '%s\n' '[失败] 需要 root 权限。' >&2; exit 1; }

if [ "$command" = restore ]; then
  if has_restore_original && touch "$MODDIR/disable"; then
    if has_read_settings; then has_update_description "$(has_current_mode)"; fi
    printf '%s\n' '已恢复首次切换前的设置，并禁用模块。'
    exit 0
  fi
  printf '%s\n' '[失败] 恢复或禁用模块失败。' >&2
  exit 1
fi

has_read_settings || { printf '%s\n' '[失败] 读取电源键设置失败。' >&2; exit 1; }
current=$(has_current_mode)
printf '当前入口：%s\n' "$(has_label "$current")"
if [ "$command" = status ]; then
  printf '保存模式：%s\n' "$(has_label "$(has_saved_mode)")"
  printf 'system[user 0].long_press_power_key = %s\n' "$HAS_SYSTEM_VALUE"
  printf 'global.power_button_long_press = %s\n' "$HAS_GLOBAL_VALUE"
  exit 0
fi

if [ -e "$MODDIR/disable" ] || [ -e "$MODDIR/remove" ]; then
  printf '%s\n' '[失败] 模块已禁用或待移除。' >&2
  exit 1
fi

case "$command" in
  set) next=$2 ;;
  reapply) next=$(has_saved_mode) ;;
  toggle)
    case "$current" in
      assistant) next=xiaoai ;;
      xiaoai) next=assistant ;;
      *) next=$(has_saved_mode) ;;
    esac
    ;;
esac
has_apply "$next"
case "$?" in
  0)
    has_update_description "$next"
    printf '切换成功：%s\n' "$(has_label "$next")"
    if [ "${HAS_FROM_ACTION:-}" = 1 ]; then
      printf '%s\n' '切换已生效，不需要重启。'
    fi
    exit 0
    ;;
  2)
    has_update_description unreadable
    printf '%s\n' '设置已写入，状态读取失败。'
    exit 0
    ;;
esac
if has_read_settings; then has_update_description "$(has_current_mode)"; fi
printf '%s\n' '[失败] 未能应用电源键设置。' >&2
exit 1

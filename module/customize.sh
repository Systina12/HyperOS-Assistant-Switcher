#!/system/bin/sh
[ "$BOOTMODE" = true ] || abort '请在 Magisk / SukiSU 管理器中安装。'

# Upgrades may still have a hook and worker left by an older release.
HAS_STATE_DIR=${HAS_STATE_DIR:-/data/adb/hyperos_assistant_switcher}
HAS_RESTORE_HOOK=${HAS_RESTORE_HOOK:-/data/adb/service.d/hyperos_assistant_switcher_restore.sh}
rm -f "$HAS_STATE_DIR/uninstalling" "$HAS_RESTORE_HOOK" \
  "$HAS_STATE_DIR/restore.sh" "$HAS_STATE_DIR/common.sh" "$HAS_STATE_DIR/guard"

set_perm_recursive "$MODPATH" 0 0 0755 0644
for script in action.sh control.sh service.sh uninstall.sh; do
  set_perm "$MODPATH/$script" 0 0 0755
done

ui_print '安装后点击模块操作按钮切换长按电源键的入口。'

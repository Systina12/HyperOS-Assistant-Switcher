#!/system/bin/sh

HAS_STATE_DIR=${HAS_STATE_DIR:-/data/adb/hyperos_assistant_switcher}

has_settings() {
  table=$1
  verb=$2
  shift 2
  if [ "$table" = system ]; then
    settings --user 0 "$verb" system "$@"
  else
    settings "$verb" global "$@"
  fi
}

has_read_settings() {
  HAS_SYSTEM_VALUE=$(has_settings system get long_press_power_key) &&
    HAS_GLOBAL_VALUE=$(has_settings global get power_button_long_press)
}

has_current_mode() {
  case "$HAS_SYSTEM_VALUE:$HAS_GLOBAL_VALUE" in
    launch_google_search:0) printf '%s' assistant ;;
    null:1) printf '%s' xiaoai ;;
    *) printf '%s' custom ;;
  esac
}

has_saved_mode() {
  case "$(cat "$HAS_STATE_DIR/mode" 2>/dev/null)" in
    xiaoai) printf '%s' xiaoai ;;
    *) printf '%s' assistant ;;
  esac
}

has_label() {
  case "$1" in
    assistant) printf '%s' '系统默认数字助理' ;;
    xiaoai) printf '%s' '超级小爱' ;;
    unreadable) printf '%s' '读取失败' ;;
    *) printf '%s' '自定义设置' ;;
  esac
}

has_store() {
  target=$1
  shift
  if printf '%s\n' "$@" > "$target.tmp.$$" && mv -f "$target.tmp.$$" "$target"; then
    return 0
  fi
  rm -f "$target.tmp.$$"
  return 1
}

has_update_description() (
  umask 022
  label=$(has_label "$1")
  module_prop="$MODDIR/module.prop"
  updated=$(sed "/^description=/ {
    s/ \[当前状态：[^]]*\]$//
    s/$/ [当前状态：$label]/
  }" "$module_prop") || exit 1
  has_store "$module_prop" "$updated"
)

has_setting_present() {
  if [ "$3" != null ]; then
    printf 1
    return
  fi
  values=$(has_settings "$1" list) || return 1
  if printf '%s\n' "$values" | grep -Fxq "$2=null"; then
    printf 1
  else
    printf 0
  fi
}

has_save_original() (
  [ ! -e "$HAS_STATE_DIR/original" ] || exit 0
  system_present=$(has_setting_present system long_press_power_key "$HAS_SYSTEM_VALUE") &&
    global_present=$(has_setting_present global power_button_long_press "$HAS_GLOBAL_VALUE") ||
    exit 1
  [ "$system_present" = 1 ] || HAS_SYSTEM_VALUE=
  [ "$global_present" = 1 ] || HAS_GLOBAL_VALUE=
  has_store "$HAS_STATE_DIR/original" HAS_ORIGINAL_V1 \
    "$system_present" "$HAS_SYSTEM_VALUE" "$global_present" "$HAS_GLOBAL_VALUE"
)

has_write_setting() {
  if [ "$3" = 1 ]; then
    has_settings "$1" put "$2" "$4" >/dev/null
  else
    has_settings "$1" delete "$2" >/dev/null
  fi
}

has_write_pair() {
  has_write_setting system long_press_power_key "$1" "$2" &&
    has_write_setting global power_button_long_press "$3" "$4"
}

has_restore_read_value() {
  if [ "$3" = null ]; then
    has_write_setting "$1" "$2" 0 ''
  else
    has_write_setting "$1" "$2" 1 "$3"
  fi
}

has_save_mode() {
  has_store "$HAS_STATE_DIR/mode" "$1" ||
    printf '%s\n' '提示：开机偏好保存失败。' >&2
}

has_apply() {
  umask 077
  if ! mkdir -p "$HAS_STATE_DIR" || ! has_save_original; then
    printf '%s\n' '提示：本次原值未备份。' >&2
  fi
  if [ "$(has_current_mode)" = "$1" ]; then
    has_save_mode "$1"
    return 0
  fi

  previous_system=$HAS_SYSTEM_VALUE
  previous_global=$HAS_GLOBAL_VALUE
  next_mode=$1
  case "$next_mode" in
    assistant) set -- 1 launch_google_search 1 0 ;;
    xiaoai) set -- 0 '' 1 1 ;;
  esac
  if has_write_pair "$@"; then
    if ! has_read_settings; then
      has_save_mode "$next_mode"
      # Both writes succeeded. The caller can report that readback failed.
      return 2
    fi
    if [ "$(has_current_mode)" = "$next_mode" ]; then
      has_save_mode "$next_mode"
      return 0
    fi
  fi

  has_restore_read_value system long_press_power_key "$previous_system"
  has_restore_read_value global power_button_long_press "$previous_global"
  return 1
}

has_restore_original() {
  {
    IFS= read -r format &&
      IFS= read -r system_present && IFS= read -r system_value &&
      IFS= read -r global_present && IFS= read -r global_value &&
      ! IFS= read -r extra
  } < "$HAS_STATE_DIR/original" || return 1
  [ "$format" = HAS_ORIGINAL_V1 ] || return 1
  case "$system_present:$global_present" in
    0:0|0:1|1:0|1:1) has_write_pair "$system_present" "$system_value" "$global_present" "$global_value" ;;
    *) return 1 ;;
  esac
}

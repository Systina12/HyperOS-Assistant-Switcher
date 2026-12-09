# HyperOS 助理切换

HyperOS Assistant Switcher · Magisk / SukiSU 模块

将 HyperOS 的**长按电源键 AI 入口**切换为 Android 系统默认数字助理。适用于 Magisk / SukiSU 模块管理器，使用标准 `action.sh` 提供一键切换。

## 原理与适用范围

使用以下两项设置，除此之外不修改系统设置：

| 模式 | `system`（用户 0）`long_press_power_key` | `global` `power_button_long_press` |
| --- | --- | --- |
| 系统默认数字助理 | `launch_google_search` | `0` |
| 超级小爱 | 删除此键 | `1` |

此方法在小米13 HyperOS3上测试可用，可正常唤起ChatGPT。
## 一键切换

在系统设置里选好默认数字助理。安装模块并按管理器提示重启后，点击模块的「操作」按钮，在超级小爱与系统默认数字助理之间切换。

```text
HyperOS 助理切换
--------------------------
当前入口：超级小爱
切换成功：系统默认数字助理
```

如果仍然无法唤起对应助理，请检查该应用的后台弹出窗口权限。   
此外，发现若设置->app->默认app->assist&voice input->voice input选项为空也会导致无法唤起数字助理，这项可以随便选一个，实际唤起的ai仍是默认数字助理所选的。

## CLI

在手机终端或 `adb shell` 中执行。

```sh
su
sh /data/adb/modules/hyperos_assistant_switcher/control.sh status
sh /data/adb/modules/hyperos_assistant_switcher/control.sh toggle
sh /data/adb/modules/hyperos_assistant_switcher/control.sh set assistant
sh /data/adb/modules/hyperos_assistant_switcher/control.sh set xiaoai
sh /data/adb/modules/hyperos_assistant_switcher/control.sh reapply
```

## 恢复

手动恢复首次切换前的设置并禁用模块。

```sh
sh /data/adb/modules/hyperos_assistant_switcher/control.sh restore
```

卸载时也会尝试恢复首次切换前的设置。

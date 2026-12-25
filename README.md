# 豆包 / ChatGPT 手柄语音桥：按住说话、自动发送、停止生成与滚动（Windows / XInput）

这是一个本机外部桥接，不修改豆包、ChatGPT 或 DSH 的程序文件。它只在豆包或 ChatGPT 位于前台时读取同一只 XInput 手柄的 A 键，并通过系统语音输入 + UIA 文本稳定检测 + Enter 实现“按住说话、松手转写、稳定后发送”。

## 当前实测边界

- 已验证：
  - 豆包桌面端进程为 `Doubao.exe`，输入区 `doc_editor` / ProseMirror 可通过 UIA `TextPattern` 读取。
  - ChatGPT 桌面端进程为 `ChatGPT.exe`，composer `Edit` 可通过 UIA `ValuePattern` 读取。
  - XInput A 掩码为 `0x1000`；桥接只在前台进程为豆包或 ChatGPT 时动作。
  - PowerShell 7、Windows PowerShell 5.1 语法/逻辑自测通过；隐藏进程冒烟启动 3 秒无报错。
- 尚未由真人完成：对着麦克风说话、实际转写、误发保护和松手发送的端到端验收。自动化环境不能代替真实语音输入。
- 豆包当前工作任务界面没有稳定可访问的内置麦克风按钮；ChatGPT 26.1218.6710.0 的 Codex/ChatGPT Work 界面也未暴露 `Dictate` 控件。因此默认方案不是点击这两个客户端的内置麦克风，而是使用 Windows 自带 `Win+H` 语音输入。
- 本机未安装豆包输入法。若安装并启用“长按右 Alt 语音”，可把 `bridge.config.json` 的 `DictationMode` 改为 `DoubaoImeHoldRightAlt`，桥接会把 A 映射为右 Alt 按住/松开；自动发送仍依赖同一个 UIA 文本稳定判据。

## 使用方法

在 PowerShell 中运行：

```powershell
cd "C:\path\to\doubao-chatgpt-gamepad-voice"
.\start-bridge.ps1
```

或双击：

```text
start-hidden.vbs
```

后台无窗口启动。停止：

```powershell
.\stop-bridge.ps1
```

只检查当前前台输入框和 A 键状态：

```powershell
.\start-bridge.ps1 -Status
```

空跑模式（检测 A 但不发送快捷键或 Enter）：

```powershell
.\start-bridge.ps1 -DryRun
```

## 行为

1. 豆包或 ChatGPT 在前台且存在可读取输入框时，按住 A：
   - 自动把输入框设为键盘焦点（相当于先在输入框里点一下），再开始听写；
   - 默认发送 `Win+H` 打开 Windows 语音输入；
   - 短按会至少保持 `MinHoldMs`，避免权限/面板尚未启动就立刻停止。
2. 松开 A：再次发送 `Win+H` 停止听写。
3. 轮询输入框文本；只有相对录音前草稿出现新增/变化，并且连续约 `StableTextMs` 不再变化，才发送一次 Enter。
4. 以下情况不会发送 Enter：
   - 没有识别出文本；
   - 文本持续变化直到超时；
   - 发送前前台窗口或输入框变化；
   - UIA 最终文本复核失败；
   - `AutoSend=false`。
5. B 键尝试调用“停止生成”按钮；找不到按钮时，ChatGPT 发送一次 Esc，豆包按其当前“双击 Esc 停止生成”设置发送两次 Esc。
6. 十字键仅在豆包/ChatGPT 前台时生效：
   - ChatGPT 上/下/右：通过 UIA ScrollPattern 滚动主对话区域；
   - 豆包上/下：在中间消息列发送滚轮消息，避开右侧摘要/进度/产物栏，长按连续翻页；
   - 豆包右：优先调用 `to-bottom-button` 回底按钮，找不到时发送连续向下滚轮；
   - 左：聚焦输入框。
7. DSH 在前台时桥接完全让路，避免和已安装的 `dsh-gamepad-ptt` 双重触发。XInput 本身通常允许同时轮询，但本桥接仍使用进程白名单避免误触。

日志在 `logs\bridge-yyyyMMdd.log`，只记录事件和文本长度，不写入识别正文。

## 配置

`bridge.config.json` 可调整：

- `AutoSend`：是否稳定后自动 Enter。
- `EnableNavigation`：是否启用十字键滚动/聚焦/回最新。
- `EnableStop`：是否启用 B 键停止生成。
- `DoubaoStopEscapeCount` / `ChatGptStopEscapeCount`：找不到停止按钮时发送 Esc 的次数。
- `DoubaoWheelTicksPerPage` / `DoubaoJumpWheelTicks`：豆包主对话每翻页滚轮刻度数、右键回底时的最大滚轮刻度数。
- `DictationMode`：`WindowsH` 或 `DoubaoImeHoldRightAlt`。
- `StableTextMs`：转写稳定判定时间，默认 750ms。
- `TranscriptionTimeoutMs`：松手后等待转写的最长时间，默认 14 秒。
- `Targets`：允许响应的前台进程。
- `BlockedProcessNames`：强制让路的进程，默认包含 DSH。

## 已知限制

- Enter 发送依赖目标客户端的“Enter 发送”设置。如果客户端设置成 Enter 换行，需要在应用设置里改回 Enter 发送。
- `Win+H` 使用 Windows 语音输入，不等同于豆包/ChatGPT 账号内的语音模型；识别语言、麦克风和隐私策略跟随 Windows。
- 若 Windows 语音输入被系统策略禁用，需要先在 Windows 设置中启用在线语音识别/语音输入。
- ChatGPT 旧资料中的 `Ctrl+Shift+D` 在当前版本未能确认可用，因此没有写成固定快捷键。
- 没有实现开机自启；确认稳定后，可手动把 `start-hidden.vbs` 的快捷方式放入 `shell:startup`。

## 手柄休眠

官方手册说明 Gamebrick Mini 约 5 分钟无操作自动关机，这是手柄固件计时器。公开的 IINE App/微软商店说明主要覆盖按键映射、死区、灯光、宏和连发，未证明 L1161/L1162 提供关闭自动关机的选项；本机也未安装 IINE App，因此未能验证新版本是否隐藏该开关。

Windows 蓝牙设置里的“允许计算机关闭此设备以节约电源”只影响 Windows 蓝牙栈/接收器省电，不能改变手柄自身的 5 分钟关机逻辑。没有可信 Web Bluetooth 配置协议或官方明确选项前，不应写蓝牙 HID 命令或刷固件。


## 开源说明

- 本仓库为同作者公开的 Windows PowerShell 外部桥，MIT 许可；不包含日志、个人路径或第三方客户端二进制。
- 按键/边界如有更新，以代码与 Issues 为准；该工具的语音输入尚未由真人完成麦克风端到端验收，详见上方“当前实测边界”。

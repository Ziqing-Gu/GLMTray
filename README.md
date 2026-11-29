# GLM Tray

## 1. 产品介绍 / About the product

GLM Tray 是 Genelec GLM 的窗口管理工具，可从 Windows 系统托盘或 macOS 菜单栏隐藏和恢复 GLM 窗口。窗口隐藏后，原版 GLM 继续运行，你仍可用 MIDI 控制器调节监听音量或静音。需要两台设备时，可把实体控制器和 Stream Deck 合并到 GLM 的一个 MIDI 输入。

GLM Tray is a utility for hiding and restoring the Genelec GLM window from the Windows system tray or the macOS menu bar. GLM keeps running in the background, so you can still use your MIDI controller to adjust monitor volume or mute your monitors. Optional routing lets a physical controller and Stream Deck share a single GLM MIDI input.

本工具由 Qing Audio 独立提供。Genelec GLM 与监听硬件需另行安装、配置。 / An independent Qing Audio utility, unaffiliated with Genelec. Install and configure Genelec GLM and your monitoring hardware separately.

## 2. 许可证 / License

### ⚠️ 禁止商业使用 / NO COMMERCIAL USE

**Qing Audio 非商业源码共享许可证 1.0 / Qing Audio Non-Commercial Source-Share License 1.0**

**本项目源码公开，但不属于 OSI 认可的开源软件。 / Source is available, but this is not OSI-approved open-source software.**

> **禁止任何商业使用。** 仅允许个人、学习、教育、研究、评估、爱好及其他非商业用途。发布原版、二进制版或修改版时，必须同时免费公开完整对应源代码，保留作者、版权和许可证声明，醒目标明原项目名称、作者、来源链接、修改者、修改日期及修改内容，并使整个修改版继续采用同一许可证。完整条款见 [LICENSE](LICENSE)。
>
> **NO COMMERCIAL USE.** Use is permitted only for personal, educational, research, evaluation, hobby, charitable, and other non-commercial purposes. Any distributed original, binary, or modified version must provide the complete corresponding source without charge, preserve authorship, copyright, and license notices, prominently identify the original project, author, source URL, modifier, date, and changes, and license the entire modified work under the same terms. See [LICENSE](LICENSE).
>
> 许可证政策变更与后续 AI 维护说明见 [LICENSE_POLICY_CHANGE.md](LICENSE_POLICY_CHANGE.md)。 / See [LICENSE_POLICY_CHANGE.md](LICENSE_POLICY_CHANGE.md) for the policy record and future AI maintenance instructions.

## 3. 最新版本下载与说明书 / Latest downloads and guides

**GLM Tray 1.0.7 · 2026-11-29**

macOS 可单独收起主窗口，让 Genelec 的电平小窗按设置显示。Windows 和 Mac 各有独立的测试安装包。 / macOS can now minimize the main window individually so Genelec’s level panel can follow its display settings. Windows and Mac have separate test installers. [中文安装说明](docs/delivery/1.0.7/GLM%20Tray%201.0.7%20%E5%AE%89%E8%A3%85%E8%AF%B4%E6%98%8E%EF%BC%88%E4%B8%AD%E6%96%87%EF%BC%89.txt) · [English installation guide](docs/delivery/1.0.7/GLM%20Tray%201.0.7%20Installation%20Guide%20%28English%29.txt) · [对应源码 / Build source](https://github.com/Ziqing-Gu/GLMTray/tree/0b29acaacb2a942c342e3ee4d218220a3d5452de) · [Mac 测试记录 / Mac verification](https://github.com/Ziqing-Gu/GLMTray/actions/runs/46264018900)

**GLM Tray 1.0.6 · 2026-11-29**

1.0.6 提供 Windows x64 安装包与 macOS Universal PKG，新增多设备 MIDI 输入、按设备修正旋钮步进和保持窗口隐藏。GitHub Releases 的正式安装包版本列在下方。 / The 1.0.6 desktop delivery includes a Windows x64 installer and a Universal macOS PKG. It adds multiple MIDI inputs, per-device encoder pulses and a persistent hide option. The current GitHub Release installer is listed below. [中文安装说明](docs/delivery/1.0.6/GLM%20Tray%201.0.6%20%E5%AE%89%E8%A3%85%E8%AF%B4%E6%98%8E%EF%BC%88%E4%B8%AD%E6%96%87%EF%BC%89.txt) · [English installation guide](docs/delivery/1.0.6/GLM%20Tray%201.0.6%20Installation%20Guide%20%28English%29.txt) · [对应源码 / Build source](https://github.com/Ziqing-Gu/GLMTray/tree/f7a6095cdbc9ae5d0acbf242b5d1e9f62ce87a44) · [Mac 双架构验证 / Native Mac tests](https://github.com/Ziqing-Gu/GLMTray/actions/runs/46169958757)

**GLM Tray 1.0.5 Stable · 2026-11-28**

当前稳定版支持 Windows 10/11 x64 和 macOS 13 及以上。Apple 芯片和 Intel 使用同一个 PKG。 / The current stable version supports Windows 10/11 x64 and macOS 13 or later. Apple silicon and Intel Macs use the same PKG. [稳定版源码 / Stable source](https://github.com/Ziqing-Gu/GLMTray/tree/v1.0.5) · [安装包对应的源码提交 / Installer build commit](https://github.com/Ziqing-Gu/GLMTray/commit/33fb57f8a28daf6c7335b0b3fc9920bd4594218c)

1.0.5 的两份随包说明涵盖安装、旧版迁移、登录启动和排错。 / The 1.0.5 guides cover installation, upgrades, opening at login and troubleshooting. [中文安装说明](docs/delivery/1.0.5/GLM%20Tray%201.0.5%20%E5%AE%89%E8%A3%85%E8%AF%B4%E6%98%8E%EF%BC%88%E4%B8%AD%E6%96%87%EF%BC%89.txt) · [English installation guide](docs/delivery/1.0.5/GLM%20Tray%201.0.5%20Installation%20Guide%20%28English%29.txt)

**GitHub Releases 当前提供的安装包 / Currently published installer · 1.0.4 · Windows x64**. [正式下载页 / Published downloads](https://github.com/Ziqing-Gu/GLMTray/releases/latest)

| 下载 / Download | 用途 / What to choose |
| --- | --- |
| [Windows x64 安装包 / Windows x64 installer](https://github.com/Ziqing-Gu/GLMTray/releases/download/v1.0.4/GLMTray-1.0.4-Windows-x64-Setup.exe) | 在 Windows 10 或 11 上为当前账户安装。安装包未做代码签名。 / Installs for the current user on Windows 10 or 11. The installer is unsigned. |
| [快速上手 TXT / Quick start](https://github.com/Ziqing-Gu/GLMTray/releases/download/v1.0.4/GLMTray-Quick-Start.txt) | 一页读懂用途和日常操作，中英双语。 / A short bilingual guide to everyday use. |
| [中文安装与使用说明](https://github.com/Ziqing-Gu/GLMTray/releases/download/v1.0.4/Install-ZH.md) | 安装、便携运行、托盘操作、登录启动和卸载。 |
| [English installation and user guide](https://github.com/Ziqing-Gu/GLMTray/releases/download/v1.0.4/Install-EN.md) | Installation, portable use, tray controls, sign-in and removal. |

从旧版安装包升级时，直接运行新安装包即可。保留向导预选的文件夹会原位更新；点击浏览改选目录会迁移程序并卸载旧安装。安装器保留已启用的登录任务、设置和指向旧程序的开始菜单、桌面及桌面一级文件夹快捷方式。独立便携副本请在升级前手动退出。1.0.4 公开版仅提供 Windows 安装包。GitHub 的 “Source code (zip/tar.gz)” 是源码快照，Windows 安装请选择上表的 EXE。

Run Setup to upgrade an installed copy. Keep the preselected folder to update in place, or browse to move the program and uninstall the previous copy. Setup carries over an enabled sign-in task, preferences and existing links to the helper in Start, on the desktop and in its immediate subfolders. Exit a separate portable instance before upgrading. The published 1.0.4 release provides a Windows installer only. GitHub's “Source code (zip/tar.gz)” files contain source snapshots. Choose the EXE above for installation.

验证环境为 Windows x64 和 Genelec GLM 5.2.0。若 GLM 与 Cubase 或 Nuendo 在启动时争用设备，请先开 GLM。本次未遍历实体控制器的所有按键，也未验证其他 GLM 版本。 / Testing used Windows x64 and Genelec GLM 5.2.0. If GLM and Cubase or Nuendo compete for a device at startup, open GLM first. Testing did not cover every physical control or other GLM versions.

## 4. 逐版本更新记录 / Version history

### 1.0.7 · 2026-11-29 · 调节监听时保留电平小窗 / Keep the native level panel visible

- macOS 可在用户授予辅助功能权限后单独最小化 GLM 主窗口。原版 Level Panel 可按 GLM 的设置在右下角显示真实电平和静音状态。退出助手会恢复它收起的主窗口。
- On macOS, Accessibility permission allows the helper to minimize the GLM main window individually. GLM can display its native level and mute panel in the chosen corner for its configured duration. Quitting the helper restores a main window that it minimized.
- 只能整应用隐藏时，GLM 自行弹出后会保留约两秒，经助手转发的后续控制会重新计时。修正了 GLM 重启时启动通知偶尔取消自动收起的问题。Windows 继续只隐藏主窗口。本版沿用 1.0.6 的 MIDI 映射和多输入设置。
- When only app-wide hiding is available and GLM reappears, the helper waits about two seconds. Each control forwarded during that interval restarts the wait. A launch-time visibility event no longer cancels automatic hiding after GLM restarts. Windows continues to hide just the main window. Both platforms retain the 1.0.6 MIDI mappings and multi-input setup.

### 1.0.6 · 2026-11-29 · 双控制器与后台窗口 / Two controllers and background windows

- Windows 和 macOS 都可以把实体旋钮和 Stream Deck 的控制消息并到 GLM 的一个输入。合并默认关闭；原来只用单个控制器的用户可以直接升级。
- Windows and macOS can route a physical encoder and Stream Deck to one GLM input. Routing is opt-in. A single controller keeps its existing direct setup after upgrade.
- 给只发通道 1、CC21/22 值 127 的旋钮提供按设备启用的步进补零。助手在已选择的设备重新上线时恢复连接，连接本身不会发送音量或静音。
- Per-device encoder pulses support knobs that send only value 127 on Ch 1 CC21/22. Selected devices reconnect when available without sending a level or mute command on connection.
- 从助手收起窗口后，GLM 自行显示主界面时会被再次收起。使用「显示 GLM」可恢复正常操作。独立的音量浮窗仍由原版 GLM 的 Level Panel 设置控制。
- When GLM reopens its main window after the helper hid it, the helper hides it again. Choose Show GLM to work in the window. Genelec GLM’s Level Panel setting controls its separate meter popup.

### 1.0.5 · 2026-11-28 · Stable · macOS 菜单栏助手 / macOS menu bar helper

- 已交付的 1.0.5 Windows 和 macOS 安装包已确认为稳定版。Windows 可回滚到上一稳定版 1.0.4。1.0.5 是首个 macOS 稳定版。
- The existing 1.0.5 installers for Windows and macOS were designated Stable. Windows users can roll back to the previous stable version, 1.0.4. This is the first stable version of the Mac helper.
- 新增 macOS 13 及以上版本的菜单栏助手和通用 PKG，同时支持 Apple 芯片和 Intel。首次选定原版 GLM 后，可以隐藏、恢复窗口或选择登录启动。自动隐藏会等到 GLM 离开前台；原版程序的 Dock 图标保留。Windows 使用同版本安装包和双语说明，继续支持原位升级及快捷方式迁移。
- Added a menu bar helper and Universal PKG for macOS 13 or later on Apple silicon and Intel. Select the installed Genelec GLM app once to hide or show it and optionally start the helper at login. Automatic hiding waits for GLM to leave the foreground. The original app keeps its Dock icon. Windows ships at the same version with the existing upgrade and shortcut migration behavior.

### 1.0.4 · 2026-11-21 · Stable · 安装与迁移 / Installation and upgrades

- 安装器默认沿用已安装的位置，也可更换目录。换目录时校验新程序，更新已启用的登录任务和现有快捷方式，再通过旧版卸载程序收尾。已运行的助手会恢复，原有设置和用户文件得到保留。新增中英双语快速上手 TXT。
- Setup reuses the existing folder by default and accepts a new destination. A move verifies the new program, updates its active sign-in task and existing shortcuts, then runs the old uninstaller. A previously running helper resumes. Preferences and user files are preserved. A bilingual plain-text quick start is included.
- 17 项窗口检查和 18 项安装迁移检查通过。在 GLM 5.2.0 的实际安装上，两处现有快捷方式均能恢复窗口。助手空闲时，120 个约一秒的采样区间均未测得超过全机 CPU 的 0.05%。
- All 17 window checks and 18 installer checks passed. Both existing shortcuts restored the GLM 5.2.0 window after an in-place upgrade. In one idle run, the helper stayed within 0.05% of whole-machine CPU in all 120 roughly one-second samples.

### 1.0.3 · 2026-11-21 · 登录启动和程序图标 / Sign-in and application icon

- 登录启动改用当前账户的 Windows 计划任务。助手、托盘和安装包共用绿色监听音箱图标。17 项窗口测试通过。在一次真实 GLM 后台测试中，120 个约一秒区间均未测到助手超过全机 CPU 的 0.05%。
- Moved start at sign-in to a per-user Windows scheduled task and added a green monitor icon to the program, tray and installer. All 17 window checks passed. With GLM hidden, a single 120-interval test measured no one-second sample above 0.05% of whole-machine CPU.

### 1.0.2 · 2026-11-20 · 便携运行 / Portable use

- 支持从可写目录运行。可自动查找 GLM，也可在程序旁的 `GLMTray.ini` 指定安装路径；最小化偏好随副本保存，诊断日志默认关闭。移动助手后须从新位置重新启用登录启动。17 项隔离窗口测试通过；实际 GLM 5.2.0 隐藏运行时，120 个约一秒采样区间内，助手自身均未测到超过全机 CPU 的 0.05%。此值来自一次测量。
- Run from a writable folder. The helper discovers GLM or accepts an override in an adjacent `GLMTray.ini`. Minimize preferences travel with the copy, and diagnostic logging is off by default. Re-enable start at sign-in after moving it. All 17 isolated window tests passed. In one run with GLM 5.2.0 hidden, the helper stayed within 0.05% of whole-machine CPU in all 120 roughly one-second samples.

### 1.0.1 · 2026-11-20 设为 Stable / Designated Stable

- 改为原生 Windows 事件驱动。定位到 GLM 后仅监听目标进程，主窗口出现约十秒后隐藏，并等待设置或错误对话框处理完毕。验证了隐藏、恢复、退出助手和 GLM 重启后的重新识别。此版沿用原工作站的路径配置。
- Switched to native Windows events. Once attached, the helper watches the GLM process, hides its main window after about ten seconds and waits for settings or error dialogs to close. Tests covered hiding, restoring, exiting the helper and reconnecting after GLM restarts. This version used workstation-specific paths.

### 1.0.0 · 2026-11-19 · 首个本地版本 / Initial local version

- 首版 C# 助手每秒查询一次 GLM 窗口，支持托盘隐藏、恢复及登录启动。12 项隔离窗口测试通过，并在 GLM 5.2.0 上验证了隐藏和恢复操作。
- The first C# helper checked for GLM windows once per second and supported hiding, restoring and start at sign-in. Twelve isolated window tests passed, and hide/restore was verified with GLM 5.2.0.

## 5. 历史版本下载 / Previous releases

1.0.2 是首次公开发布的版本。 / Public releases begin with 1.0.2. [全部 Release / All releases](https://github.com/Ziqing-Gu/GLMTray/releases)

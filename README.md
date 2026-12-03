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

## 3. 最新版本下载与安装说明 / Latest downloads and installation guides

**GLM Tray 1.0.8 · 2026-12-03**　[最新版下载 / Latest release](https://github.com/Ziqing-Gu/GLMTray/releases/latest)

| 下载 / Download | 适用系统与用法 / System and use |
| --- | --- |
| [Windows x64 安装包 / Windows x64 installer](https://github.com/Ziqing-Gu/GLMTray/releases/download/v1.0.8/GLMTray-1.0.8-Windows-x64-Setup.zip) | Windows 10/11 x64。解压后运行 EXE。 / Extract the ZIP and run the EXE. |
| [Mac 通用安装包 / Universal macOS installer](https://github.com/Ziqing-Gu/GLMTray/releases/download/v1.0.8/GLMTray-1.0.8-macOS-Universal.zip) | macOS 13+，Apple 芯片和 Intel 共用。解压后打开 PKG。 / Extract and open the same PKG on Apple silicon or Intel. |
| [中文安装说明（TXT）](https://github.com/Ziqing-Gu/GLMTray/releases/download/v1.0.8/GLMTray-1.0.8-Install-ZH.txt) | 安装、升级、登录启动、MIDI 合并、电平小窗和卸载。 |
| [English installation guide (TXT)](https://github.com/Ziqing-Gu/GLMTray/releases/download/v1.0.8/GLMTray-1.0.8-Install-EN.txt) | Installation, upgrades, sign-in, MIDI routing, the level panel and removal. |

Windows 首次安装默认使用 <code>D:\Program Files\GLM Tray</code>。已有安装会沿用上次的位置，目录框和浏览按钮都可用。以前直接复制过官方助手时，选中旧 <code>GLMTray.exe</code> 所在的文件夹即可原位升级。更换目录时，安装器会迁移启用的登录任务和匹配的快捷方式。如果电脑没有 D 盘或该目录不可写，请选择其他可写文件夹。

Windows Setup defaults to <code>D:\Program Files\GLM Tray</code> on a first install and remembers the previous folder on upgrades. You can type a path or use Browse in either case. To upgrade an official helper copied by hand, select the folder containing its <code>GLMTray.exe</code>. Moving an installation transfers the active sign-in task and matching shortcuts. If D: is unavailable or read-only, choose another writable folder.

Mac 用户从「应用程序」打开助手，需要时在辅助功能中授予「允许只收起 GLM 主窗口…」，然后从助手显示、隐藏 GLM 一次。Genelec GLM 的「设置 → Level Panel」控制电平小窗的位置和时长。

On Mac, open the helper from Applications. For independent main-window hiding, choose **Allow hiding only the main window…**, grant Accessibility access, then show and hide GLM once. Set the level panel position and duration in Genelec GLM under **Settings → Level Panel**.

Windows EXE 和 Mac PKG 均无发布者签名。Mac 应用使用 ad hoc 签名，未经 Apple 公证。GitHub 的 **Source code (zip/tar.gz)** 是源码。安装助手请下载上表对应平台的 ZIP。

The Windows EXE and Mac PKG are unsigned. The Mac app is ad hoc signed and has not been notarized. GitHub’s **Source code (zip/tar.gz)** contains the source. To install, choose your platform’s ZIP above.

Windows 通过 28 项安装检查、21 项窗口检查和 10 项 MIDI 检查。相同的 Mac PKG 分别在 Apple 芯片和 Intel 上安装，使用独立窗口与虚拟 MIDI 设备验证。实体监听系统需现场验证。 / Windows passed 28 installation, 21 window and 10 MIDI checks. The same PKG was installed on Apple silicon and Intel and exercised with separate windows and virtual MIDI devices. Physical hardware requires a local listening check. [对应构建源码 / Exact build source](https://github.com/Ziqing-Gu/GLMTray/tree/d20ca1df161c0a4ec11663b39c22cfaf346fd46a) · [Apple 芯片验证 / Apple silicon checks](https://github.com/Ziqing-Gu/GLMTray/actions/runs/47117085154/job/144291140694) · [Intel 验证 / Intel checks](https://github.com/Ziqing-Gu/GLMTray/actions/runs/47120988680)

## 4. 逐版本更新记录 / Version history

### 1.0.8 · 2026-12-03 · Windows 安装目录与原位升级 / Windows installation folders and in-place upgrades

- Windows 首次安装默认使用 D:\Program Files\GLM Tray。已有安装优先沿用上次的位置，向导始终允许手动修改。直接复制过官方 GLMTray.exe 的用户也可以在原目录升级。安装器会校验旧文件，保留设置和已有快捷方式，并登记可卸载的新版。
- On Windows, a first install defaults to D:\Program Files\GLM Tray. Upgrades remember the previous folder, and the destination stays editable. Setup also recognizes a manually copied official helper, verifies it and registers the upgrade in place while preserving settings and existing shortcuts.

### 1.0.7 · 2026-11-29 · Stable · 调节监听时保留电平小窗 / Keep the native level panel visible

Windows 和 macOS 的 1.0.7 安装包已列为当前稳定版。上一稳定版为 1.0.5。 / Version 1.0.7 is the current stable release for Windows and macOS. The previous stable version was 1.0.5.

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

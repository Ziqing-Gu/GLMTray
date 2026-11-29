# GLM Tray 1.0.7 · Installation and use

## macOS 13 or later · Apple silicon and Intel

1. Extract the ZIP inside `Mac`, open `GLMTray-1.0.7-macOS-Universal.pkg` and follow Installer. The same file supports both processors. It installs `/Applications/GLM Tray.app`. Quit a running copy of the helper from its menu before upgrading.
2. Open **GLM Tray** from Applications. On first use, select the **Genelec GLM application** you use for monitoring. If you move that app, select it again from the menu. The helper starts Genelec GLM only when you explicitly choose **Open GLM**.
3. Use the speaker in the menu bar to hide or show GLM. Automatic hiding is enabled initially. About ten seconds after attaching to GLM, the helper hides it when another app is frontmost. You can keep using a foreground settings or calibration window. A manually restored window stays visible until you hide it again or restart GLM.
4. Select **Open GLM Tray at login**. macOS may ask for approval under System Settings → General → Login Items. You can also add the installed helper under Open at Login. The helper waits for GLM to start normally.
5. Quitting the helper restores a window it hid. The helper lives in the menu bar. The running Genelec application retains its own Dock icon. GLM continues to handle the existing MIDI mapping, monitor level and mute.

**Keep the level panel visible.** In Genelec GLM → Settings → Level Panel, choose a display duration under Visible and set Position to Right Bottom. In the helper choose **Allow hiding only the main window…**, enable GLM Tray under System Settings → Privacy & Security → Accessibility, then choose **Show GLM** and **Hide GLM** once. When the helper can minimize the main window, GLM displays its own level and mute feedback for the duration you selected. If only app-wide hiding is available and GLM reappears, the helper waits about two seconds before hiding it again. Each control forwarded during that interval restarts the wait. The main window may also be visible briefly.

**First installation and security.** The PKG has no Developer ID Installer signature. The app has an ad hoc signature and has not been notarized by Apple. Gatekeeper may block a downloaded copy. Verify the source and follow your own or your organization's security policy. [Apple guidance on safely opening apps](https://support.apple.com/en-us/102445)

**Hardware check.** At your existing listening level, confirm the controller works with GLM visible, hide GLM, toggle mute and restore it, then show GLM again. If the DAW and GLM compete for a device, start Genelec GLM before Cubase or Nuendo. To uninstall, remove the login item, quit the helper and move GLM Tray from Applications to the Trash.

## Windows 10/11 x64

Extract the ZIP inside `Windows` and run `GLMTray-1.0.7-Windows-x64-Setup.exe`. This unsigned installer installs for the current Windows account. A first install defaults to the user's programs folder. On the destination page, browse to any dedicated folder you can write to. Install and configure Genelec GLM 5 and your monitors separately.

**Upgrade an installed copy.** Setup selects the previous installation directory by default. Keep it to update in place, or browse to a different folder to move. For a move, Setup verifies the new files, transfers the sign-in preference and applicable shortcuts, then runs the old helper's uninstaller. If the installed helper was running, Setup briefly closes it and starts the installed version again. Genelec GLM can stay open. Portable copies run from any writable folder. Exit a separate portable instance yourself before upgrading.

**Existing shortcuts.** Keep using your existing Start menu entry and shortcuts on the desktop or in its immediate subfolders, such as a music production folder. When you move the installation, Setup updates the existing links in place, preserving their names, locations and launch arguments. It does not recreate a removed desktop icon.

**Settings and files.** Settings live in `GLMTray.ini` beside the helper. A move copies your preferences to the destination if it has no INI of its own. User-created files, the original INI and logs remain in the old folder. Set `GLMPath=your-path` under `[GLMTray]` for a custom GLM installation. Absolute paths and paths relative to the helper are supported. Use UTF-16 LE with a BOM for non-ASCII paths. Set `Diagnostics=1` and restart the helper to enable its optional log.

**Tray and monitoring.** The GLM main window hides after about ten seconds. Double-click the green monitor icon to restore it; check the notification area's overflow menu if needed. Resolve GLM settings or error dialogs first. Right-click the icon to toggle start at sign-in. This logon task starts the helper. Keep using GLM's own startup and MIDI settings. If GLM reports a device conflict with Cubase or Nuendo, start GLM before the DAW.

**Uninstall.** Remove GLM Tray in Windows Settings → Apps → Installed apps. Setup removes the installed files and the sign-in task belonging to this copy. For a portable copy, disable its sign-in option and exit the helper first.

## Use an encoder and a Stream Deck together

A single controller can keep using its existing GLM mapping after the upgrade. To combine inputs, set up the receiving port first.

1. **On Mac**, choose **MIDI controllers → Enable MIDI routing**. The helper creates `GLM Tray MIDI`. Start the helper before Genelec GLM when using this port. For a port that also exists when GLM starts first, open Audio MIDI Setup → Window → Show MIDI Studio → IAC Driver. Set Device is online, add a bus and name the port exactly `GLM Tray Bus`. The helper also forwards the selected controls to that bus. [Apple’s IAC instructions](https://support.apple.com/guide/audio-midi-setup/ams1013/mac)
2. **On Windows**, create and save a dedicated port named `GLM Tray MIDI` in an installed virtual MIDI cable that supports legacy MIDI apps. Then enable routing in the tray menu. Systems with Windows MIDI Services loopback support can use that single name or the pair `GLM Tray MIDI (A)` / `GLM Tray MIDI (B)`. The menu reports whether the bus is ready. While the output is unavailable the helper leaves the physical inputs free. [Microsoft’s loopback guide](https://microsoft.github.io/MIDI/tools/midiloopbacksetup/)
3. In Genelec GLM → Settings → MIDI Settings change **MIDI input device** to `GLM Tray MIDI`, the IAC input containing `GLM Tray Bus` on Mac, or `GLM Tray MIDI (B)` on Windows with paired ports. Keep **MIDI output device** pointed at the device that receives display or LED feedback. Sending it back into the same loopback can create a feedback loop.
4. Under **MIDI controllers → Input devices (select multiple)** in the helper, select the physical controller and `Stream Deck MIDI`. At the current listening level, try mute and restore once from each. Windows reports an input in use if another app holds it exclusively. Release it in GLM or the DAW, then choose **Reconnect devices**. A previously selected device with a unique name rejoins when it comes online.
5. **If the knob moves only once or never steps**, check GLM’s MIDI log. If each detent only sends Ch 1 `CC22=127` or `CC21=127`, select only that controller under **Encoder pulses (Ch 1, CC21/22)**. Each 127 gains a matching 0 so the next detent can register. Keep the existing step size, volume-up CC22 and volume-down CC21 in GLM. Absolute CC20 volume, other channels and Stream Deck buttons keep their mappings. To return to direct control, disable routing and reselect the physical input in GLM.
6. **If mute brings the main window forward**, enable **Keep GLM hidden** in the helper and hide GLM from its menu. Choose **Show GLM** when you want to adjust it. Use **Settings → Level Panel** in Genelec GLM to set the duration and position of its separate level and mute display. If Stream Deck buttons work after login but their displays stay blank, check the feedback output in GLM and the receiving port in the Stream Deck plugin. Input routing handles control messages going to GLM.

This independent Qing Audio utility is unaffiliated with Genelec. Use and distribution are governed by the included Qing Audio Non-Commercial Source-Share License 1.0.

# Hushbar

A small native macOS menu bar app to mute and unmute the microphone system-wide. It records no audio, uses no network and needs no special permission.

## Install

Requires macOS 14 or later and the Xcode Command Line Tools (`xcode-select --install`). Full Xcode is not needed. So far it has been run only on macOS 27 with Apple Silicon.

```sh
./scripts/build-app.sh
rm -rf /Applications/Hushbar.app
cp -R build/Hushbar.app /Applications/
open /Applications/Hushbar.app
```

To update, quit Hushbar and run the same commands. The app has an ad-hoc signature, so macOS may forget **Launch at Login** after an update: check it in the menu.

## Use

- **Fn + F5** or a **left click** on the icon mutes and unmutes the microphone.
- A **right click** or **Control-click** opens the menu: current state, options and Quit.
- **Launch at Login** starts Hushbar when you log in.
- **Start Muted** mutes the microphone every time Hushbar starts, at login or by hand. When it is off, Hushbar starts with the microphone active. It does not change the current state.

| Icon | Meaning |
|------|---------|
| Microphone | Active |
| Crossed-out microphone | Muted |
| Warning triangle | No microphone, or it could not be muted. **It may be active.** Open the menu for the reason. |

If you are muted and the input device changes, Hushbar mutes the new one too. Unmuting restores every device it muted. Quitting always leaves the microphone active, because you could not see its state without the icon.

### Function keys

With the default keyboard settings, F5 alone starts Dictation and Fn + F5 sends a standard F5. If **Use F1, F2, etc. keys as standard function keys** is on, the two are swapped: F5 alone toggles the microphone.

While Hushbar is running, other apps do not receive F5. To change the shortcut, edit [`Shortcut.swift`](Sources/Hushbar/Shortcut.swift) and build again.

## Limits

- Hushbar controls only the **default input device**. An app set to use a different microphone is not muted.
- Hushbar shows what the device reports. It cannot detect a device that reports "muted" but keeps sending audio, so test each new microphone once.
- Microphones without a mute control are silenced by setting their input volume to zero. Some have neither control, such as an iPhone used as a microphone: Hushbar shows a warning.
- A new input device can stay active for a moment before it is muted.
- If Hushbar is force-quit or crashes while muted, the microphone stays muted. Open Hushbar again to restore it.

## Uninstall

1. Turn off **Launch at Login** in the menu, then choose **Quit Hushbar**.
2. Remove the app and its settings:

```sh
rm -rf /Applications/Hushbar.app
defaults delete io.github.staypirate.hushbar
```

## Development

- `Sources/HushbarCore`: pure logic, tested without hardware.
- `Sources/Hushbar`: Core Audio, shortcut, login item and menu bar.

Run the automated tests with `./scripts/test.sh`. Checks that need a real keyboard and microphone are in [docs/TESTING.md](docs/TESTING.md).

To follow what the app does:

```sh
log stream --predicate 'subsystem == "io.github.staypirate.hushbar"'
```

## License

[MIT](LICENSE)

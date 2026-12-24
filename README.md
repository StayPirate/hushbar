# Hushbar

A small native macOS menu bar app to mute and unmute the microphone system-wide. It records no audio, uses no network and needs no special permission.

## Install

Requires macOS 14 or later on Apple Silicon, and [Homebrew](https://brew.sh).

```sh
brew tap staypirate/hushbar https://github.com/StayPirate/hushbar
brew install --cask staypirate/hushbar/hushbar
```

Then open Hushbar from the Applications folder. It is not notarized by Apple, so macOS blocks it the first time. To allow it, open **System Settings > Privacy & Security** and click **Open Anyway**.

### Update

```sh
brew update
brew upgrade --cask hushbar
```

The version that is running stays open, so that an update never reactivates a muted microphone. Quit Hushbar and open it again to use the new one.

After an update macOS may ask you to allow Hushbar again, and may forget **Launch at Login**: check it in the menu.

To update in the background, you can use [homebrew-autoupdate](https://github.com/DomT4/homebrew-autoupdate), a separate project:

```sh
brew tap domt4/autoupdate
brew trust --command domt4/autoupdate/autoupdate
brew autoupdate start 24h --upgrade --only=hushbar
```

### Build from source

Requires the Xcode Command Line Tools (`xcode-select --install`). Full Xcode is not needed.

```sh
git clone https://github.com/StayPirate/hushbar.git
cd hushbar
./scripts/build-app.sh
open build/Hushbar.app
```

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

Turn off **Launch at Login** in the menu, then remove the app and its settings:

```sh
brew uninstall --cask --zap hushbar
brew untap staypirate/hushbar
```

## Development

- `Sources/HushbarCore`: pure logic, tested without hardware.
- `Sources/Hushbar`: Core Audio, shortcut, login item and menu bar.

Run the automated tests with `./scripts/test.sh`. Checks that need a real keyboard and microphone are in [docs/TESTING.md](docs/TESTING.md).

Every merge to `main` that changes the app publishes a new [release](https://github.com/StayPirate/hushbar/releases) and updates the Homebrew cask in `Casks`. The last number of the version increases by itself. To change the others, edit `CFBundleShortVersionString` in `Support/Info.plist`. Releases are signed with a self-signed certificate. Its key is a secret of the `release` environment on GitHub, which only jobs on `main` can use.

To follow what the app does:

```sh
log stream --predicate 'subsystem == "io.github.staypirate.hushbar"'
```

## License

[MIT](LICENSE)

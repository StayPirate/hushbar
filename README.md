# Hushbar

A small native macOS menu bar app to mute and unmute the microphone system-wide.

**Status:** early prototype. It toggles the default microphone with Fn + F5 or a click on the icon.

## Build

Requires macOS 14 or later and the Xcode Command Line Tools. Full Xcode is not needed.

```sh
./scripts/build-app.sh
open build/Hushbar.app
```

Run the automated tests with `./scripts/test.sh`. Checks that need a real keyboard and microphone are in [docs/TESTING.md](docs/TESTING.md).

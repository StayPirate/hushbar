# Manual test checklist

These checks need a real keyboard and microphone. Keep **System Settings > Sound > Input** open to watch the input level while you speak.

## Milestone 1: shortcut and real mute

Build and start the app:

```sh
./scripts/build-app.sh
open build/Hushbar.app
```

| # | Do this | Expected result |
|---|---------|-----------------|
| 1 | Start the app | A microphone icon appears in the menu bar. No Dock icon and no permission request. |
| 2 | Right-click the icon, then Control-click it | Both open a menu with the microphone state, `Shortcut: Fn + F5` and Quit. |
| 3 | Left-click the icon, then speak | The icon becomes a crossed-out microphone. The input level does not move. |
| 4 | Left-click the icon again, then speak | The icon returns to a plain microphone. The input level moves. |
| 5 | Press Fn + F5 with another app in front, then speak. Repeat. | Same result as checks 3 and 4. |
| 6 | Hold Fn + F5 for three seconds | The state changes only once. |
| 7 | Press F5 alone | Dictation starts as usual. The icon does not change. |
| 8 | While muted, record a few seconds with Voice Memos or QuickTime Player | The recording is silent. |
| 9 | Mute, then choose Quit from the menu and speak | The icon disappears. The input level moves again. |

Do not test other microphones yet: muting a newly connected one comes in milestone 2.

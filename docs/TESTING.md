# Manual test checklist

These checks need a real keyboard and microphone. Install the app as described in the [README](../README.md), then keep **System Settings > Sound > Input** open to watch the input level while you speak.

## Basics

| # | Do this | Expected result |
|---|---------|-----------------|
| 1 | Start the app | A microphone icon appears in the menu bar. No Dock icon and no permission request. |
| 2 | Left-click the icon and speak, then repeat | First crossed out and no input level, then plain and the level moves. |
| 3 | Press Fn + F5 with another app in front, twice | Same result as check 2. |
| 4 | Hold Fn + F5 for three seconds | The state changes only once. |
| 5 | Press F5 alone | Dictation starts. The icon does not change. |
| 6 | While muted, record a few seconds with Voice Memos | The recording is silent. |

## Menu

| # | Do this | Expected result |
|---|---------|-----------------|
| 7 | Right-click the icon, then Control-click it | Both open the menu with state, shortcut, initial state, Launch at Login and Quit. |
| 8 | Choose **When Hushbar Starts > Start Muted**, quit and start the app | The choice does not change the current state. The app starts muted. |
| 9 | Choose **When Hushbar Starts > Start Active**, quit and start the app | It starts active. |
| 10 | Mute, quit and speak | The input level moves. |
| 11 | Turn on **Launch at Login**, log out and log in | The app starts and the menu item is still on. |
| 12 | Turn off **Launch at Login**, log out and log in | The app does not start. |

## Input devices

Repeat with each microphone you use. Skip what you do not have.

| # | Do this | Expected result |
|---|---------|-----------------|
| 13 | While muted, connect headphones or another microphone and make it the input device | The icon stays crossed out and the new device has no input level. |
| 14 | Unmute, then select the built-in microphone again | Both microphones are active. |
| 15 | While active, change the input device | The icon stays plain and the level moves. |
| 16 | Mute, then select an iPhone as the input device | The icon becomes a warning triangle. |
| 17 | Select the built-in microphone again | The icon is crossed out and there is no input level. |

## Recovery

| # | Do this | Expected result |
|---|---------|-----------------|
| 18 | Mute, run `killall -9 Hushbar`, then start the app with **Start Active** selected | The microphone is active again. |

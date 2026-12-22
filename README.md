<img src="launcher/assets/logo.png" width="72" align="left" alt="">

# scrcpy-flow

**English** · [Русский](README.ru.md)

My Windows fork of [scrcpy](https://github.com/Genymobile/scrcpy) 5.1: your phone screen on the PC, but with a proper launcher, buttons next to the video and less encoding delay

**by youpzdev** - [Telegram](https://t.me/youpzlabnsfw) · [TikTok](https://www.tiktok.com/@youpzdev)

![Launcher](launcher/test/ui/goldens/en/11-ready-dpi150.png)

## Why

scrcpy itself is great, no complaints. But typing a wall of options into a console every time is meh, I just wanted to plug the phone in and play from the PC. Also, frames were stuck in my phone's encoder for way too long, and you really feel that in games

## What changed

**Launcher.** Plug the phone in over USB, press "Start", done. There are two profiles, "Game" and "Quality", with size, frame rate, bitrate, codec, sound and so on. If scrcpy crashes you get the exit code and the last lines of its output instead of a window that just vanished. The UI is in English and Russian, it follows the system language and can be switched in settings

<img src="media/panel.png" height="330" align="right" alt="Button panel">

**Panel next to the video.** A separate strip on the side: back, home, recents, volume, power, screen off, rotate, fullscreen. It doesn't steal focus from the game and doesn't touch the video. In the console it's `--panel`

**Fast encoding.** The game profile asks the phone's encoder to stop saving power and stop holding frames. Measured on a vivo I2405, time a frame spends in the encoder:

| | typical | worst 5% |
|---|---|---|
| stock scrcpy | 37.2 ms | 50.4 ms |
| game profile | 9.9 ms | 16.8 ms |

Don't read too much into it: this is the encoder only, not the whole delay from finger to monitor, and the game profile also limits the long side to 1920. It was one phone, yours will give other numbers. Check it yourself with `--print-latency`

Everything else from scrcpy is still there and the old options work the same

## Install

1. Get `scrcpy-flow-win64-v5.1.1.zip` from [releases](https://github.com/youpzdev/scrcpy-flow/releases/latest) and unpack it anywhere
2. Turn on USB debugging on the phone, it's in the developer options
3. Plug the cable in, run `scrcpy-flow.exe` and allow debugging on the phone screen

adb and everything else is already inside. Windows may complain about an unknown publisher because the file isn't signed

## What's not great yet

- Windows x64 only. The client might build on Linux, I haven't tried
- The profile asks for 144 fps, but my vivo tops out at about 61, looks like a firmware limit. Yours may do better, or may not, who knows)
- One of the fast encoding options is made for Qualcomm chips. If the video doesn't start on another phone, turn off "Fast encoding"

## Build it yourself

You need Git Bash, MSYS2 (UCRT64) with meson, ninja, SDL3, FFmpeg and libusb, the Android SDK and Flutter

```bash
export ANDROID_HOME=D:/Android/Sdk
bash tools/build-server.sh /c/build/server
bash tools/build-client.sh /c/build/client /c/build/server/scrcpy-server
cd launcher && flutter build windows --release
```

`tools/package.sh` makes the release archive. scrcpy sources with my changes are in `project`, the launcher is in `launcher`

## License

Apache 2.0, same as the original. scrcpy is made by [Romain Vimont](https://github.com/rom1v) and Genymobile, they have nothing to do with this fork, so don't bring them bugs from here. The list of changes and third party libraries is in [NOTICE](NOTICE)

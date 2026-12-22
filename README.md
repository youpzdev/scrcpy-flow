<div align="center">

<img src="launcher/assets/logo.png" width="104" alt="">

# scrcpy-flow

My Windows fork of [scrcpy](https://github.com/Genymobile/scrcpy) 5.1: your phone screen on the PC,<br>but with a proper launcher, buttons next to the video and less encoding delay

[![release](https://img.shields.io/github/v/release/youpzdev/scrcpy-flow?style=flat-square&labelColor=1b1f26&color=2f7fe8&label=release)](https://github.com/youpzdev/scrcpy-flow/releases/latest)
[![downloads](https://img.shields.io/github/downloads/youpzdev/scrcpy-flow/total?style=flat-square&labelColor=1b1f26&color=2f7fe8&label=downloads)](https://github.com/youpzdev/scrcpy-flow/releases)
[![Windows x64](https://img.shields.io/badge/Windows-x64-2f7fe8?style=flat-square&labelColor=1b1f26&color=2f7fe8&label=Windows)](https://github.com/youpzdev/scrcpy-flow/releases/latest)
[![Apache 2.0](https://img.shields.io/badge/license-Apache%202.0-2f7fe8?style=flat-square&labelColor=1b1f26&color=2f7fe8&label=license)](LICENSE)

**English** · [Русский](README.ru.md)

[**Download**](https://github.com/youpzdev/scrcpy-flow/releases/latest) · [Features](#features) · [Install](#setup) · [Build](#from-source)

<br>

<img src="media/launcher-en.png" width="820" alt="Launcher window">

</div>

<br>

## <img src="media/icons/why.svg" width="24" align="center" alt=""> Why

scrcpy itself is great, no complaints. But typing a wall of options into a console every time is meh, I just wanted to plug the phone in and play from the PC. Also, frames were stuck in my phone's encoder for way too long, and you really feel that in games

<a id="features"></a>

## <img src="media/icons/launcher.svg" width="24" align="center" alt=""> Launcher

Plug the phone in over USB, press "Start", done. There are two profiles, "Game" and "Quality", with size, frame rate, bitrate, codec, sound and so on

If scrcpy crashes you get the exit code and the last lines of its output instead of a window that just vanished. The UI is in English and Russian, it follows the system language and can be switched in settings

<img src="media/panel.png" height="330" align="right" alt="Button panel">

## <img src="media/icons/panel.svg" width="24" align="center" alt=""> Panel next to the video

A separate strip on the side: back, home, recents, volume, power, screen off, rotate, fullscreen. It doesn't steal focus from the game and doesn't touch the video. In the console it's `--panel`

## <img src="media/icons/speed.svg" width="24" align="center" alt=""> Fast encoding

The game profile asks the phone's encoder to stop saving power and stop holding frames. Time a frame spends in the encoder of a vivo I2405:

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="media/latency-en-dark.svg">
  <img src="media/latency-en-light.svg" width="620" alt="Stock scrcpy: 37.2 ms typical, 50.4 ms in the worst 5%. Game profile: 9.9 ms typical, 16.8 ms in the worst 5%">
</picture>

Don't read too much into it: this is the encoder only, not the whole delay from finger to monitor, and the game profile also limits the long side to 1920. It was one phone, yours will give other numbers. Check it yourself with `--print-latency`

Everything else from scrcpy is still there and the old options work the same

<br clear="right">

<a id="setup"></a>

## <img src="media/icons/install.svg" width="24" align="center" alt=""> Install

1. Get the zip from [releases](https://github.com/youpzdev/scrcpy-flow/releases/latest) and unpack it anywhere
2. Turn on USB debugging on the phone, it's in the developer options
3. Plug the cable in, run `scrcpy-flow.exe` and allow debugging on the phone screen

> [!NOTE]
> adb and everything else is already inside. Windows may complain about an unknown publisher because the file isn't signed

## <img src="media/icons/limits.svg" width="24" align="center" alt=""> What's not great yet

- Windows x64 only. The client might build on Linux, I haven't tried
- The profile asks for 144 fps, but my vivo tops out at about 61, looks like a firmware limit. Yours may do better, or may not, who knows)
- One of the fast encoding options is made for Qualcomm chips. If the video doesn't start on another phone, turn off "Fast encoding"

<a id="from-source"></a>

## <img src="media/icons/build.svg" width="24" align="center" alt=""> Build it yourself

<details>
<summary>What you need and the commands</summary>

<br>

Git Bash, MSYS2 (UCRT64) with meson, ninja, SDL3, FFmpeg and libusb, the Android SDK and Flutter

```bash
export ANDROID_HOME=D:/Android/Sdk
bash tools/build-server.sh /c/build/server
bash tools/build-client.sh /c/build/client /c/build/server/scrcpy-server
cd launcher && flutter build windows --release
```

`tools/package.sh` makes the release archive. scrcpy sources with my changes are in `project`, the launcher is in `launcher`

</details>

## <img src="media/icons/license.svg" width="24" align="center" alt=""> License

Apache 2.0, same as the original. scrcpy is made by [Romain Vimont](https://github.com/rom1v) and Genymobile, they have nothing to do with this fork, so don't bring them bugs from here. The list of changes and third party libraries is in [NOTICE](NOTICE)

<br>

<div align="center">

**by youpzdev**

[![Telegram](https://img.shields.io/badge/Telegram-2f7fe8?style=flat-square&logo=telegram&logoColor=white)](https://t.me/youpzlabnsfw)
[![TikTok](https://img.shields.io/badge/TikTok-1b1f26?style=flat-square&logo=tiktok&logoColor=white)](https://www.tiktok.com/@youpzdev)

</div>

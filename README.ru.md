<div align="center">

<img src="launcher/assets/logo.png" width="104" alt="">

# scrcpy-flow

Мой форк [scrcpy](https://github.com/Genymobile/scrcpy) 5.1 для винды: экран телефона на компе,<br>но с нормальным лаунчером, кнопками сбоку от видео и меньшей задержкой кодирования

[![релиз](https://img.shields.io/github/v/release/youpzdev/scrcpy-flow?style=flat-square&labelColor=1b1f26&color=2f7fe8&label=релиз)](https://github.com/youpzdev/scrcpy-flow/releases/latest)
[![скачиваний](https://img.shields.io/github/downloads/youpzdev/scrcpy-flow/total?style=flat-square&labelColor=1b1f26&color=2f7fe8&label=скачиваний)](https://github.com/youpzdev/scrcpy-flow/releases)
[![Windows x64](https://img.shields.io/badge/Windows-x64-2f7fe8?style=flat-square&labelColor=1b1f26&color=2f7fe8&label=Windows)](https://github.com/youpzdev/scrcpy-flow/releases/latest)
[![Apache 2.0](https://img.shields.io/badge/license-Apache%202.0-2f7fe8?style=flat-square&labelColor=1b1f26&color=2f7fe8&label=лицензия)](LICENSE)

[English](README.md) · **Русский**

[**Скачать**](https://github.com/youpzdev/scrcpy-flow/releases/latest) · [Что умеет](#features) · [Установка](#setup) · [Сборка](#from-source)

<br>

<img src="media/launcher-ru.png" width="820" alt="Окно лаунчера">

</div>

<br>

## <img src="media/icons/why.svg" width="24" align="center" alt=""> Зачем

Сам scrcpy отличный, вопросов нет. Но каждый раз писать в консоль простыню из параметров такое себе, а хотелось просто воткнуть телефон и играть с компа. Плюс на моем телефоне кадр подолгу висел в кодировщике, и в игре это прям чувствуется

<a id="features"></a>

## <img src="media/icons/launcher.svg" width="24" align="center" alt=""> Лаунчер

Воткнул телефон по USB, нажал "Запустить", всё. Есть два профиля, "Игра" и "Качество", в них меняются размер, частота, битрейт, кодек, звук и остальное

Если scrcpy упал, видно код выхода и последние строки вывода, а не просто закрывшееся окно. Интерфейс на русском и английском, язык берется из системы, поменять можно в настройках

<img src="media/panel.png" height="330" align="right" alt="Панель с кнопками">

## <img src="media/icons/panel.svg" width="24" align="center" alt=""> Панель у видео

Отдельная полоска сбоку: назад, домой, недавние, громкость, питание, погасить экран, повернуть, полный экран. Фокус у игры она не забирает и в само видео не лезет. В консоли включается через `--panel`

## <img src="media/icons/speed.svg" width="24" align="center" alt=""> Быстрое кодирование

Профиль "Игра" просит кодировщик телефона не экономить и не копить кадры. Сколько кадр сидит в кодировщике vivo I2405:

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="media/latency-ru-dark.svg">
  <img src="media/latency-ru-light.svg" width="620" alt="scrcpy как есть: обычно 37,2 мс, в худших 5% 50,4 мс. Профиль Игра: обычно 9,9 мс, в худших 5% 16,8 мс">
</picture>

Тут важно не обмануться: это только кодировщик, а не вся задержка от пальца до монитора, плюс "Игра" ужимает длинную сторону до 1920. Телефон был один, на другом цифры будут другие. Померить у себя можно через `--print-latency`

Всё остальное из scrcpy на месте, старые параметры работают как работали

<br clear="right">

<a id="setup"></a>

## <img src="media/icons/install.svg" width="24" align="center" alt=""> Установка

1. Скачай zip со страницы [релизов](https://github.com/youpzdev/scrcpy-flow/releases/latest) и распакуй куда удобно
2. Включи на телефоне отладку по USB, она лежит в настройках для разработчиков
3. Воткни кабель, запусти `scrcpy-flow.exe` и разреши отладку на экране телефона

> [!NOTE]
> adb и всё нужное уже внутри, ставить отдельно ничего не надо. Винда может ругнуться на неизвестного издателя, потому что подписи у файла нет

## <img src="media/icons/limits.svg" width="24" align="center" alt=""> Что пока так себе

- Только Windows x64. Клиент может и соберется под линукс, но я не проверял
- В профиле стоит 144 к/с, но мой vivo отдает максимум около 61, видимо, упирается в прошивку. На твоем может быть больше, а может и нет, кто знает)
- Один из параметров быстрого кодирования рассчитан на чипы Qualcomm. Если на другом телефоне видео не стартует, выключи "Быстрое кодирование"

<a id="from-source"></a>

## <img src="media/icons/build.svg" width="24" align="center" alt=""> Собрать самому

<details>
<summary>Что нужно и какими командами</summary>

<br>

Git Bash, MSYS2 (UCRT64) с meson, ninja, SDL3, FFmpeg и libusb, Android SDK и Flutter

```bash
export ANDROID_HOME=D:/Android/Sdk
bash tools/build-server.sh /c/build/server
bash tools/build-client.sh /c/build/client /c/build/server/scrcpy-server
cd launcher && flutter build windows --release
```

Архив для раздачи собирает `tools/package.sh`. Исходники scrcpy с правками лежат в `project`, лаунчер в `launcher`

</details>

## <img src="media/icons/license.svg" width="24" align="center" alt=""> Лицензия

Apache 2.0, как у оригинала. scrcpy написали [Romain Vimont](https://github.com/rom1v) и Genymobile, к этому форку они отношения не имеют, так что с багами отсюда к ним не ходи. Список измененного и чужих библиотек в [NOTICE](NOTICE)

<br>

<div align="center">

**by youpzdev**

[![Telegram](https://img.shields.io/badge/Telegram-2f7fe8?style=flat-square&logo=telegram&logoColor=white)](https://t.me/youpzlabnsfw)
[![TikTok](https://img.shields.io/badge/TikTok-1b1f26?style=flat-square&logo=tiktok&logoColor=white)](https://www.tiktok.com/@youpzdev)

</div>

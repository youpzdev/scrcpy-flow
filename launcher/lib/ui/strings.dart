abstract final class S {
  static const appTitle = 'scrcpy-flow';
  static const settings = 'Настройки';
  static const profile = 'Профиль';

  static const start = 'Запустить';
  static const starting = 'Запускаю';
  static const stop = 'Остановить';
  static const stopping = 'Останавливаю';
  static const startAgain = 'Запустить снова';

  static const adbMissingTitle = 'adb не найден';
  static const adbMissingHint = 'Укажи путь к adb.exe в настройках.';
  static const openSettings = 'Открыть настройки';
  static const adbFailedTitle = 'adb не отвечает';
  static const adbFailedHint = 'Проверь adb в настройках и подключи телефон заново.';
  static const pendingTitle = 'Ищу телефон';
  static const pendingHint = 'Опрашиваю adb.';
  static const noDevicesTitle = 'Телефон не найден';
  static const noDevicesHint = 'Подключи телефон по USB и включи отладку по USB.';
  static const unauthorizedLabel = 'нет разрешения';
  static const offlineLabel = 'не отвечает';
  static const noPermissionsLabel = 'нет доступа';
  static const unauthorizedTitle = 'Подтверди отладку на телефоне';
  static const unauthorizedHint = 'На экране телефона нажми "Разрешить" в окне отладки по USB.';
  static const offlineTitle = 'Телефон не отвечает';
  static const offlineHint = 'Отключи и подключи кабель, затем проверь отладку по USB.';
  static const noPermissionsTitle = 'Нет доступа к телефону';
  static const noPermissionsHint = 'adb видит устройство, но не может открыть его. Переподключи кабель.';
  static const readyTitle = 'Готов к запуску';
  static const pickTitle = 'Выбери телефон';
  static const chosen = 'Выбран';
  static const pickHint = 'Подключено несколько устройств.';
  static const startingTitle = 'Запускаю';
  static const startingHint = 'Жду первый кадр от scrcpy.';
  static const runningTitle = 'Идёт трансляция';
  static const stoppingTitle = 'Останавливаю';
  static const failedTitle = 'scrcpy завершился с ошибкой';
  static const spawnFailedTitle = 'scrcpy не запустился';
  static const disconnectedTitle = 'Связь с телефоном оборвалась';
  static const disconnectedHint = 'Проверь кабель, затем запусти снова.';
  static const scrcpyMissingHint = 'Укажи путь к scrcpy.exe в настройках.';

  static const maxSize = 'Ограничение стороны, пикселей';
  static const maxFps = 'Частота, к/с';
  static const bitrate = 'Битрейт, Мбит/с';
  static const codec = 'Кодек';
  static const audio = 'Звук';
  static const fastEncoder = 'Быстрое кодирование';
  static const screenOff = 'Выключить экран телефона';
  static const fullscreen = 'Полный экран';
  static const noLimit = 'нет';
  static const resetProfile = 'Вернуть стартовые значения профиля';

  static const scrcpyPath = 'Путь к scrcpy.exe';
  static const adbPath = 'Путь к adb.exe';
  static const extraPath = 'Папка с DLL для scrcpy (добавляется в PATH)';
  static const cancel = 'Отмена';
  static const save = 'Сохранить';
  static const sourceBeside = 'найден рядом с лаунчером';
  static const sourceSettings = 'путь из настроек';
  static const sourceBuild = 'путь из сборки';
  static const fileMissing = 'файла по этому пути нет';
  static const notSet = 'путь не задан';

  static const corruptTitle = 'Файл настроек повреждён';
  static const corruptReset = 'Сбросить файл';
  static const corruptHint = 'Старый файл сохранится рядом с суффиксом .broken, настройки станут стартовыми.';

  static const exitCode = 'Код выхода';
  static const lastOutput = 'Последние строки вывода';
  static const seeOutput = 'Подробности в выводе ниже.';
}

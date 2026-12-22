import 'language.dart';

abstract final class S {
  static Language language = Language.en;

  static String _t(String en, String ru) => language == Language.ru ? ru : en;

  static const appTitle = 'scrcpy-flow';
  static String get settings => _t('Settings', 'Настройки');
  static String get languageLabel => _t('Language', 'Язык');
  static String get profile => _t('Profile', 'Профиль');
  static String get profileGame => _t('Game', 'Игра');
  static String get profileQuality => _t('Quality', 'Качество');

  static String get start => _t('Start', 'Запустить');
  static String get starting => _t('Starting', 'Запускаю');
  static String get stop => _t('Stop', 'Остановить');
  static String get stopping => _t('Stopping', 'Останавливаю');
  static String get startAgain => _t('Start again', 'Запустить снова');

  static String get adbMissingTitle => _t('adb not found', 'adb не найден');
  static String get adbMissingHint => _t('Set the path to adb.exe in settings.', 'Укажи путь к adb.exe в настройках.');
  static String get openSettings => _t('Open settings', 'Открыть настройки');
  static String get adbFailedTitle => _t('adb is not responding', 'adb не отвечает');
  static String get adbFailedHint =>
      _t('Check adb in settings and reconnect the phone.', 'Проверь adb в настройках и подключи телефон заново.');
  static String get pendingTitle => _t('Looking for a phone', 'Ищу телефон');
  static String get pendingHint => _t('Asking adb.', 'Опрашиваю adb.');
  static String get noDevicesTitle => _t('No phone found', 'Телефон не найден');
  static String get noDevicesHint =>
      _t('Connect a phone over USB and turn on USB debugging.', 'Подключи телефон по USB и включи отладку по USB.');
  static String get unauthorizedLabel => _t('not authorized', 'нет разрешения');
  static String get offlineLabel => _t('not responding', 'не отвечает');
  static String get noPermissionsLabel => _t('no access', 'нет доступа');
  static String get unauthorizedTitle => _t('Allow debugging on the phone', 'Подтверди отладку на телефоне');
  static String get unauthorizedHint =>
      _t('Tap "Allow" in the USB debugging prompt.', 'На экране телефона нажми "Разрешить" в окне отладки по USB.');
  static String get offlineTitle => _t('The phone is not responding', 'Телефон не отвечает');
  static String get offlineHint => _t(
    'Unplug the cable, plug it back in and check USB debugging.',
    'Отключи и подключи кабель, затем проверь отладку по USB.',
  );
  static String get noPermissionsTitle => _t('No access to the phone', 'Нет доступа к телефону');
  static String get noPermissionsHint => _t(
    'adb sees the device but cannot open it. Reconnect the cable.',
    'adb видит устройство, но не может открыть его. Переподключи кабель.',
  );
  static String adbState(String state) => _t('State in adb: $state.', 'Состояние в adb: $state.');
  static String get readyTitle => _t('Ready to start', 'Готов к запуску');
  static String get pickTitle => _t('Choose a phone', 'Выбери телефон');
  static String get chosen => _t('Selected', 'Выбран');
  static String get pickHint => _t('Several devices are connected.', 'Подключено несколько устройств.');
  static String get startingTitle => _t('Starting', 'Запускаю');
  static String get startingHint => _t('Waiting for the first frame from scrcpy.', 'Жду первый кадр от scrcpy.');
  static String get runningTitle => _t('Streaming', 'Идёт трансляция');
  static String get stoppingTitle => _t('Stopping', 'Останавливаю');
  static String get failedTitle => _t('scrcpy exited with an error', 'scrcpy завершился с ошибкой');
  static String get spawnFailedTitle => _t('scrcpy did not start', 'scrcpy не запустился');
  static String get disconnectedTitle => _t('The phone got disconnected', 'Связь с телефоном оборвалась');
  static String get disconnectedHint => _t('Check the cable and start again.', 'Проверь кабель, затем запусти снова.');

  static String get maxSize => _t('Max side, pixels', 'Ограничение стороны, пикселей');
  static String get maxFps => _t('Frame rate, fps', 'Частота, к/с');
  static String get bitrate => _t('Bitrate, Mbps', 'Битрейт, Мбит/с');
  static String get codec => _t('Codec', 'Кодек');
  static String get audio => _t('Sound', 'Звук');
  static String get fastEncoder => _t('Fast encoding', 'Быстрое кодирование');
  static String get screenOff => _t('Turn phone screen off', 'Выключить экран телефона');
  static String get fullscreen => _t('Fullscreen', 'Полный экран');
  static String get noLimit => _t('none', 'нет');
  static String get resetProfile => _t('Restore profile defaults', 'Вернуть стартовые значения профиля');

  static String get scrcpyPath => _t('Path to scrcpy.exe', 'Путь к scrcpy.exe');
  static String get adbPath => _t('Path to adb.exe', 'Путь к adb.exe');
  static String get extraPath =>
      _t('Folder with DLLs for scrcpy (added to PATH)', 'Папка с DLL для scrcpy (добавляется в PATH)');
  static String get cancel => _t('Cancel', 'Отмена');
  static String get save => _t('Save', 'Сохранить');
  static String get sourceBeside => _t('found next to the launcher', 'найден рядом с лаунчером');
  static String get sourceSettings => _t('path from settings', 'путь из настроек');
  static String get sourceBuild => _t('path from the build', 'путь из сборки');
  static String get fileMissing => _t('no file at this path', 'файла по этому пути нет');
  static String get notSet => _t('path is not set', 'путь не задан');

  static String get corruptTitle => _t('The settings file is damaged', 'Файл настроек повреждён');
  static String get corruptReset => _t('Reset the file', 'Сбросить файл');
  static String get corruptHint => _t(
    'The old file will stay next to it with a .broken suffix, settings will go back to defaults.',
    'Старый файл сохранится рядом с суффиксом .broken, настройки станут стартовыми.',
  );

  static String get exitCode => _t('Exit code', 'Код выхода');
  static String get lastOutput => _t('Last lines of output', 'Последние строки вывода');
  static String get seeOutput => _t('See the output below.', 'Подробности в выводе ниже.');

  static String toolsNotSet({required bool scrcpy, required bool adb}) {
    String state(bool found) => found ? _t('found', 'найден') : _t('not found', 'не найден');

    return _t(
      'Paths are not set: scrcpy.exe ${state(scrcpy)}, adb.exe ${state(adb)}. Set them in settings.',
      'Не заданы пути: scrcpy.exe ${state(scrcpy)}, adb.exe ${state(adb)}. Укажи их в настройках.',
    );
  }

  static String spawnFailed(String path, String reason, int code) =>
      _t('Could not start $path: $reason (code $code)', 'Не удалось запустить $path: $reason (код $code)');
  static String saveFailed(String path, String reason) =>
      _t('Could not save $path: $reason', 'Не удалось сохранить $path: $reason');

  static String adbNotFound(String? path, String reason) =>
      _t('adb not found (${path ?? notSet}): $reason', 'adb не найден (${path ?? notSet}): $reason');
  static String get adbNowhere =>
      _t('neither next to the launcher nor in settings', 'ни рядом с лаунчером, ни в настройках');
  static String adbTimeout(int ms) => _t(
    'adb devices -l did not answer in $ms ms, the process was stopped',
    'adb devices -l не ответил за $ms мс, процесс остановлен',
  );
  static String adbExit(int code, String stderr) =>
      _t('adb devices -l exited with code $code: $stderr', 'adb devices -l завершился с кодом $code: $stderr');
  static String adbLine(String line, String reason) =>
      _t('Could not parse adb output line "$line": $reason', 'Не разобрана строка вывода adb "$line": $reason');
  static String get adbLineBeforeHeader =>
      _t('line before the device list header', 'строка до заголовка списка устройств');
  static String get adbLineNoState => _t('no state after serial', 'нет состояния после serial');
  static String get adbNoHeader => _t('no device list header', 'нет заголовка списка устройств');

  static String configCorrupt(String path, String reason) =>
      _t('Settings file $path is damaged: $reason', 'Файл настроек $path повреждён: $reason');
  static String configNoField(String key) => _t('field $key is missing', 'нет поля $key');
  static String configField(String key, String expected, Object? value) => _t(
    'field $key: expected $expected, got: $value (${value.runtimeType})',
    'поле $key: ожидалось $expected, получено: $value (${value.runtimeType})',
  );
  static String get positiveNumber => _t('a number above 0', 'число больше 0');
  static String get existingProfile => _t('id of an existing profile', 'id существующего профиля');
}

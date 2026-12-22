import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_launcher/core/config.dart';
import 'package:scrcpy_launcher/core/profile.dart';
import 'package:scrcpy_launcher/services/config_store.dart';

void main() {
  late Directory dir;
  late File file;
  late ConfigStore store;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('launcher_cfg_');
    file = File('${dir.path}/sub/config.json');
    store = ConfigStore(file);
  });

  tearDown(() => dir.deleteSync(recursive: true));

  test('нет файла: стартовые значения, файл не создаётся', () {
    final config = store.load();
    expect(config.selectedProfileId, Profile.gameId);
    expect(file.existsSync(), isFalse);
  });

  test('сохранение и чтение', () async {
    await store.save(
      AppConfig.defaults
          .withProfile(Profile.game.copyWith(maxFps: 120))
          .withSettings(const LauncherSettings(scrcpyPath: 'C:/s.exe')),
    );
    final back = store.load();
    expect(back.profiles.first.maxFps, 120);
    expect(back.settings.scrcpyPath, 'C:/s.exe');
  });

  test('повреждённый файл: ошибка с путём, содержимое не тронуто', () async {
    file.parent.createSync(recursive: true);
    file.writeAsStringSync('{"version": 1, "profiles": [');
    final before = file.readAsBytesSync();
    expect(
      () => store.load(),
      throwsA(
        isA<ConfigCorruptException>()
            .having((e) => e.path, 'path', file.path)
            .having((e) => e.reason, 'reason', isNotEmpty),
      ),
    );
    expect(file.readAsBytesSync(), before);
  });

  test('сброс: старый файл переименован в .broken, новый стартовый', () async {
    file.parent.createSync(recursive: true);
    file.writeAsStringSync('мусор');
    await store.reset();
    expect(File('${file.path}.broken').readAsStringSync(), 'мусор');
    expect(store.load().selectedProfileId, Profile.gameId);
  });
}

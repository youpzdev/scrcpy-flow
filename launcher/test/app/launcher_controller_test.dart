import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_launcher/app/launcher_controller.dart';
import 'package:scrcpy_launcher/core/config.dart';
import 'package:scrcpy_launcher/core/device_scan.dart';
import 'package:scrcpy_launcher/core/language.dart';
import 'package:scrcpy_launcher/core/launch_state.dart';
import 'package:scrcpy_launcher/core/profile.dart';
import 'package:scrcpy_launcher/core/strings.dart';
import 'package:scrcpy_launcher/services/config_store.dart';
import 'package:scrcpy_launcher/ui/home_screen.dart';

import '../support/fake_tools.dart';
import '../support/fixtures.dart';

Future<void> until(bool Function() condition, String what, {Duration timeout = const Duration(seconds: 15)}) async {
  final end = DateTime.now().add(timeout);
  while (!condition()) {
    if (DateTime.now().isAfter(end)) {
      throw TestFailure('не дождались: $what за ${timeout.inSeconds} с');
    }
    await Future<void>.delayed(const Duration(milliseconds: 25));
  }
}

bool alive(int pid) {
  final r = Process.runSync('tasklist', ['/FI', 'PID eq $pid', '/NH']);

  return (r.stdout as String).contains('$pid');
}

void main() {
  late FakeTools tools;
  late Directory box;
  late LauncherController controller;
  final pids = <int>[];
  var disposedInTest = false;

  setUpAll(() => tools = FakeTools.build());
  tearDownAll(() => tools.root.deleteSync(recursive: true));

  setUp(() {
    box = tools.sandbox();
    FakeTools.setMode(box, 'scrcpy', 'run');
    FakeTools.setMode(box, 'adb', 'ok');
    FakeTools.setAdbOutput(box, fixture('adb_one_device.txt'));
    controller = LauncherController(
      store: ConfigStore(File('${box.path}/cfg/config.json')),
      launcherDir: box.path,
      systemLanguage: Language.ru,
      buildExtraPathDir: 'C:/fake-dll-dir',
      pollInterval: const Duration(milliseconds: 100),
      adbTimeout: const Duration(seconds: 5),
    )..init();
  });

  tearDown(() async {
    for (final line in controller.launch.tail) {
      if (line.startsWith('PID: ')) pids.add(int.parse(line.substring(5)));
    }
    if (!disposedInTest) controller.dispose();
    disposedInTest = false;
    for (final pid in pids) {
      Process.killPid(pid);
    }
    pids.clear();
    await Future<void>.delayed(const Duration(milliseconds: 200));
  });

  Future<void> ready() => until(() => controller.home.target != null, 'устройство найдено');

  test('опрос находит одно устройство и выбирает его целью', () async {
    await ready();
    expect(controller.home.target!.serial, 'R58M12ABCDE');
    expect(controller.home.target!.title, 'SM A546B');
  });

  test('unauthorized: цели нет, запуск не стартует процесс', () async {
    FakeTools.setAdbOutput(box, fixture('adb_unauthorized.txt'));
    await until(() {
      final s = controller.scan;
      return s is ScanOk && s.devices.isNotEmpty;
    }, 'устройство unauthorized в списке');
    expect(controller.home.target, isNull);
    controller.start();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(FakeTools.log(box, 'scrcpy'), isEmpty);
    expect(controller.launch.phase, LaunchPhase.stopped);
  });

  test('adb не найден: состояние ScanAdbMissing с путём', () async {
    File('${box.path}/adb.exe').deleteSync();
    await until(() => controller.scan is ScanAdbMissing, 'adb не найден');
    expect((controller.scan as ScanAdbMissing).message, contains('adb'));
  });

  test('ошибка adb с кодом возвращается текстом stderr', () async {
    FakeTools.setMode(box, 'adb', 'fail');
    await until(() => controller.scan is ScanAdbFailed, 'adb упал');
    expect((controller.scan as ScanAdbFailed).message, allOf(contains('кодом 1'), contains('cannot connect')));
  });

  test('опросы не накладываются: старт и конец строго парами', () async {
    FakeTools.setMode(box, 'adb', 'ok', delayMs: 350);
    await Future<void>.delayed(const Duration(milliseconds: 2000));
    final log = FakeTools.log(box, 'adb');
    expect(log.length, greaterThanOrEqualTo(4), reason: 'опросов было мало: $log');
    var open = 0;
    var maxOpen = 0;
    for (final line in log) {
      open += line == 'start' ? 1 : -1;
      if (open > maxOpen) maxOpen = open;
    }
    expect(maxOpen, 1, reason: 'одновременно шло $maxOpen опросов, журнал: $log');
  });

  test('запуск: аргументы, ADB и PATH дошли до процесса, идёт по выводу', () async {
    await ready();
    controller.start();
    expect(controller.launch.phase, LaunchPhase.starting);
    await until(() => controller.launch.phase == LaunchPhase.running, 'идёт');
    final tail = controller.launch.tail;
    expect(
      tail,
      contains(
        'ARGS: -s R58M12ABCDE -m 1920 --max-fps 144 -b 16M --video-codec h264 --video-codec-options=operating-rate=32767,vendor.qti-ext-enc-low-latency.enable=1 --panel',
      ),
    );
    expect(tail, contains('ENV_ADB: ${box.path}\\adb.exe'));
    expect(tail, contains('ENV_PATH_HEAD: C:/fake-dll-dir'));
  });

  test('двойной запуск порождает один процесс', () async {
    await ready();
    controller.start();
    controller.start();
    await until(() => controller.launch.phase == LaunchPhase.running, 'идёт');
    controller.start();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(FakeTools.log(box, 'scrcpy'), ['spawn']);
  });

  test('без строки Texture состояние остаётся "запускается", таймер не нужен', () async {
    FakeTools.setMode(box, 'scrcpy', 'silent');
    await ready();
    controller.start();
    await until(() => controller.launch.tail.any((l) => l.contains('Renderer')), 'вывод пришёл');
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    expect(controller.launch.phase, LaunchPhase.starting);
  });

  test('ошибка: код 1 и хвост вывода, потом можно запустить снова', () async {
    FakeTools.setMode(box, 'scrcpy', 'fail');
    await ready();
    controller.start();
    await until(() => controller.launch.phase == LaunchPhase.failed, 'ошибка');
    expect(controller.launch.exitCode, 1);
    expect(controller.launch.tail, contains('ERROR: Server connection failed'));
    FakeTools.setMode(box, 'scrcpy', 'run');
    controller.start();
    await until(() => controller.launch.phase == LaunchPhase.running, 'идёт после ошибки');
  });

  test('обрыв связи: код 2', () async {
    FakeTools.setMode(box, 'scrcpy', 'disconnect');
    await ready();
    controller.start();
    await until(() => controller.launch.phase == LaunchPhase.disconnected, 'обрыв');
    expect(controller.launch.exitCode, 2);
  });

  test('остановка убивает процесс и даёт "остановлено"', () async {
    await ready();
    controller.start();
    await until(() => controller.launch.phase == LaunchPhase.running, 'идёт');
    final pid = int.parse(controller.launch.tail.firstWhere((l) => l.startsWith('PID: ')).substring(5));
    controller.stop();
    expect(controller.launch.phase, LaunchPhase.stopping);
    await until(() => controller.launch.phase == LaunchPhase.stopped, 'остановлено');
    expect(alive(pid), isFalse);
  });

  test('нет scrcpy.exe: ошибка запуска с путём, без кода выхода', () async {
    File('${box.path}/scrcpy.exe').deleteSync();
    await ready();
    controller.start();
    await until(() => controller.launch.phase == LaunchPhase.failed, 'ошибка запуска');
    expect(controller.launch.exitCode, isNull);
    expect(controller.launch.message, contains('scrcpy.exe'));
  });

  test('закрытие лаунчера не убивает идущую трансляцию', () async {
    await ready();
    controller.start();
    await until(() => controller.launch.phase == LaunchPhase.running, 'идёт');
    final pid = int.parse(controller.launch.tail.firstWhere((l) => l.startsWith('PID: ')).substring(5));
    pids.add(pid);
    disposedInTest = true;
    controller.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 700));
    expect(alive(pid), isTrue, reason: 'процесс $pid умер после dispose контроллера');
  });

  test('изменение профиля сохраняется в файл и попадает в аргументы', () async {
    await ready();
    controller.updateProfile(Profile.game.copyWith(maxFps: 120, audio: false));
    await controller.flushSaves();
    final saved = ConfigStore(File('${box.path}/cfg/config.json')).load();
    expect(saved.profiles.first.maxFps, 120);
    controller.start();
    await until(() => controller.launch.phase == LaunchPhase.running, 'идёт');
    expect(
      controller.launch.tail,
      contains(
        'ARGS: -s R58M12ABCDE -m 1920 --max-fps 120 -b 16M --video-codec h264 --video-codec-options=operating-rate=32767,vendor.qti-ext-enc-low-latency.enable=1 --panel --no-audio',
      ),
    );
  });

  test('несколько устройств: цели нет, пока человек не выбрал', () async {
    FakeTools.setAdbOutput(box, fixture('adb_multi.txt'));
    await until(() {
      final s = controller.scan;
      return s is ScanOk && s.devices.length == 3;
    }, 'три устройства');
    expect(controller.home.target, isNull);
    controller.selectDevice('192.168.1.40:5555');
    expect(controller.home.target!.serial, '192.168.1.40:5555');
    controller.selectDevice('0123456789ABCDEF');
    expect(controller.home.target, isNull, reason: 'unauthorized выбрать нельзя: ${controller.home.target?.serial}');
  });

  test('повреждённый конфиг: контроллер не опрашивает adb и не трогает файл', () async {
    final other = tools.sandbox();
    FakeTools.setMode(other, 'adb', 'ok');
    FakeTools.setAdbOutput(other, fixture('adb_one_device.txt'));
    final file = File('${other.path}/bad/config.json')..createSync(recursive: true);
    file.writeAsStringSync('{oops');
    final bad = LauncherController(
      store: ConfigStore(file),
      systemLanguage: Language.ru,
      launcherDir: other.path,
      pollInterval: const Duration(milliseconds: 100),
    )..init();
    await Future<void>.delayed(const Duration(milliseconds: 500));
    expect(bad.corrupt, isNotNull);
    expect(bad.corrupt!.path, file.path);
    expect(file.readAsStringSync(), '{oops');
    expect(FakeTools.log(other, 'adb'), isEmpty);
    bad.dispose();
  });

  test('полный круг конфигурации после сброса', () async {
    final file = File('${box.path}/bad2/config.json')..createSync(recursive: true);
    file.writeAsStringSync('{oops');
    final bad = LauncherController(
      store: ConfigStore(file),
      launcherDir: box.path,
      systemLanguage: Language.ru,
      pollInterval: const Duration(milliseconds: 100),
    )..init();
    await bad.resetConfig();
    expect(bad.corrupt, isNull);
    expect(bad.config.selectedProfileId, Profile.gameId);
    expect(File('${file.path}.broken').readAsStringSync(), '{oops');
    bad.dispose();
    expect(AppConfig.defaults.profiles.length, 2);
  });

  test('второй телефон не меняет подпись идущей трансляции', () async {
    await ready();
    controller.start();
    await until(() => controller.launch.phase == LaunchPhase.running, 'трансляция идёт');
    FakeTools.setAdbOutput(box, fixture('adb_multi.txt'));
    await until(() {
      final s = controller.scan;
      return s is ScanOk && s.devices.length > 1;
    }, 'второе устройство в списке');
    expect(headlineFor(controller.home).hint, 'SM A546B');
  });

  test('язык: сначала системный, потом выбранный в настройках, и он переживает перезапуск', () async {
    expect(S.language, Language.ru);
    controller.saveSettings(const LauncherSettings(language: Language.en));
    expect(S.language, Language.en);
    await controller.flushSaves();
    S.language = Language.ru;
    controller.init();
    expect(S.language, Language.en);
  });

  test('ошибка adb приходит на выбранном языке', () async {
    controller.saveSettings(const LauncherSettings(language: Language.en));
    FakeTools.setMode(box, 'adb', 'fail');
    await until(() => controller.scan is ScanAdbFailed, 'adb упал');
    expect((controller.scan as ScanAdbFailed).message, contains('exited with code 1'));
  });
}

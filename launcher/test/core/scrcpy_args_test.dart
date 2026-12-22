import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_launcher/core/profile.dart';
import 'package:scrcpy_launcher/core/scrcpy_args.dart';

void main() {
  test('профиль Игра: стартовые значения и serial через -s первым', () {
    expect(buildScrcpyArgs(Profile.game, 'R58M12ABCDE'), [
      '-s',
      'R58M12ABCDE',
      '-m',
      '1920',
      '--max-fps',
      '144',
      '-b',
      '16M',
      '--video-codec',
      'h264',
      '--video-codec-options=operating-rate=32767,vendor.qti-ext-enc-low-latency.enable=1',
      '--panel',
    ]);
  });

  test('профиль Качество: без -m, h265, 24M', () {
    expect(buildScrcpyArgs(Profile.quality, '192.168.1.40:5555'), [
      '-s',
      '192.168.1.40:5555',
      '--max-fps',
      '60',
      '-b',
      '24M',
      '--video-codec',
      'h265',
      '--panel',
    ]);
  });

  test('без быстрого кодирования параметры кодека не передаются', () {
    final args = buildScrcpyArgs(Profile.game.copyWith(fastEncoder: false), 'X');
    expect(args.where((a) => a.startsWith('--video-codec-options')), isEmpty);
  });

  test('флаги звука, экрана и полного экрана', () {
    final args = buildScrcpyArgs(Profile.game.copyWith(audio: false, screenOff: true, fullscreen: true), 'X');
    expect(args, containsAllInOrder(['--no-audio', '-S', '-f']));
    final plain = buildScrcpyArgs(Profile.game, 'X');
    expect(plain, isNot(contains('--no-audio')));
    expect(plain, isNot(contains('-S')));
    expect(plain, isNot(contains('-f')));
  });

  test('ADB в окружении, папка DLL первой в PATH', () {
    final env = buildScrcpyEnvironment(
      adbPath: 'D:/sdk/adb.exe',
      extraPathDir: 'C:/msys64/ucrt64/bin',
      currentPath: 'C:/Windows',
    );
    expect(env['ADB'], 'D:/sdk/adb.exe');
    expect(env['PATH'], 'C:/msys64/ucrt64/bin;C:/Windows');
  });

  test('без папки DLL PATH не трогается', () {
    final env = buildScrcpyEnvironment(adbPath: 'a.exe', extraPathDir: null, currentPath: 'C:/Windows');
    expect(env['PATH'], 'C:/Windows');
  });
}

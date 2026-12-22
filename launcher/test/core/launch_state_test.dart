import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_launcher/core/launch_state.dart';

void main() {
  test('идёт только после строки Texture, а не после других строк', () {
    var s = LaunchState.stopped.requestStart();
    expect(s.phase, LaunchPhase.starting);
    s = s.onLine('INFO: Renderer: direct3d11');
    expect(s.phase, LaunchPhase.starting);
    s = s.onLine('INFO: Texture (D3D11VA): 1080x2400');
    expect(s.phase, LaunchPhase.running);
  });

  test('запуск из starting и running запрещён', () {
    final starting = LaunchState.stopped.requestStart();
    expect(starting.canStart, isFalse);
    expect(() => starting.requestStart(), throwsStateError);
    final running = starting.onLine('INFO: Texture: 1x1');
    expect(running.canStart, isFalse);
  });

  test('код выхода 0 без остановки это остановлено', () {
    final s = LaunchState.stopped.requestStart().onLine('INFO: Texture: 1x1').onExit(0);
    expect(s.phase, LaunchPhase.stopped);
  });

  test('код 2 это обрыв связи', () {
    final s = LaunchState.stopped.requestStart().onLine('INFO: Texture: 1x1').onExit(2);
    expect(s.phase, LaunchPhase.disconnected);
    expect(s.exitCode, 2);
  });

  test('другой код это ошибка с кодом и хвостом вывода', () {
    final s = LaunchState.stopped.requestStart().onLine('ERROR: Server connection failed').onExit(1);
    expect(s.phase, LaunchPhase.failed);
    expect(s.exitCode, 1);
    expect(s.tail, ['ERROR: Server connection failed']);
    expect(s.canStart, isTrue);
  });

  test('после запроса остановки любой код это остановлено', () {
    final s = LaunchState.stopped.requestStart().onLine('INFO: Texture: 1x1').requestStop().onExit(1);
    expect(s.phase, LaunchPhase.stopped);
  });

  test('хвост ограничен $tailLimit строками, остаются последние', () {
    var s = LaunchState.stopped.requestStart();
    for (var i = 0; i < 50; i++) {
      s = s.onLine('line $i');
    }
    expect(s.tail.length, tailLimit);
    expect(s.tail.last, 'line 49');
    expect(s.tail.first, 'line ${50 - tailLimit}');
  });

  test('ошибка запуска процесса без кода выхода', () {
    final s = LaunchState.stopped.requestStart().onSpawnFailed('нет файла');
    expect(s.phase, LaunchPhase.failed);
    expect(s.exitCode, isNull);
    expect(s.message, 'нет файла');
  });
}

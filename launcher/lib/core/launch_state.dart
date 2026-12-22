enum LaunchPhase { stopped, starting, running, stopping, failed, disconnected }

const int scrcpyExitDisconnected = 2;
const int tailLimit = 20;

final RegExp _runningLine = RegExp(r'^INFO: Texture');

class LaunchState {
  const LaunchState._(this.phase, {this.exitCode, this.message, this.tail = const []});

  static const stopped = LaunchState._(LaunchPhase.stopped);

  final LaunchPhase phase;
  final int? exitCode;
  final String? message;
  final List<String> tail;

  bool get canStart => phase == LaunchPhase.stopped || phase == LaunchPhase.failed || phase == LaunchPhase.disconnected;

  bool get canStop => phase == LaunchPhase.starting || phase == LaunchPhase.running;

  bool get isBusy => phase == LaunchPhase.starting || phase == LaunchPhase.running || phase == LaunchPhase.stopping;

  LaunchState requestStart() {
    if (!canStart) throw StateError('запуск из состояния $phase невозможен');

    return const LaunchState._(LaunchPhase.starting);
  }

  LaunchState requestStop() {
    if (!canStop) throw StateError('остановка из состояния $phase невозможна');

    return LaunchState._(LaunchPhase.stopping, tail: tail);
  }

  LaunchState onLine(String line) {
    if (!isBusy) return this;
    final next = [...tail, line];
    final trimmed = next.length > tailLimit ? next.sublist(next.length - tailLimit) : next;
    final becomesRunning = phase == LaunchPhase.starting && _runningLine.hasMatch(line);

    return LaunchState._(becomesRunning ? LaunchPhase.running : phase, tail: trimmed);
  }

  LaunchState onSpawnFailed(String message) {
    return LaunchState._(LaunchPhase.failed, message: message);
  }

  LaunchState onExit(int code) {
    if (phase == LaunchPhase.stopping || code == 0) {
      return LaunchState._(LaunchPhase.stopped, exitCode: code, tail: tail);
    }
    if (code == scrcpyExitDisconnected) return LaunchState._(LaunchPhase.disconnected, exitCode: code, tail: tail);

    return LaunchState._(LaunchPhase.failed, exitCode: code, tail: tail);
  }
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';

class ScrcpyProcess {
  ScrcpyProcess._(this._process, this.lines);

  final Process _process;
  final Stream<String> lines;

  int get pid => _process.pid;
  Future<int> get exitCode => _process.exitCode;

  bool kill() => _process.kill();

  static Future<ScrcpyProcess> start({
    required String executable,
    required List<String> args,
    required Map<String, String> environment,
  }) async {
    final process = await Process.start(executable, args, environment: environment);
    final controller = StreamController<String>();
    var open = 2;
    void done() {
      open -= 1;
      if (open == 0) controller.close();
    }

    for (final stream in [process.stdout, process.stderr]) {
      stream
          .transform(const Utf8Decoder(allowMalformed: true))
          .transform(const LineSplitter())
          .listen(controller.add, onError: controller.addError, onDone: done);
    }

    return ScrcpyProcess._(process, controller.stream);
  }
}

import 'dart:async';
import 'dart:io';

Future<void> say(String text) async {
  stdout.writeln(text);
  await stdout.flush();
}

Future<void> main(List<String> args) async {
  final exe = File(Platform.resolvedExecutable);
  final name = exe.uri.pathSegments.last.replaceAll('.exe', '');
  final dir = exe.parent.path;
  final modeLines = File('$dir/$name.mode').readAsLinesSync();
  final mode = modeLines.first;
  final delayMs = modeLines.length > 1 ? int.parse(modeLines[1]) : 0;
  final log = File('$dir/$name.log');

  if (name == 'adb') {
    log.writeAsStringSync('start\n', mode: FileMode.append, flush: true);
    if (delayMs > 0) await Future<void>.delayed(Duration(milliseconds: delayMs));
    if (mode == 'fail') {
      stderr.writeln('error: cannot connect to daemon');
      log.writeAsStringSync('end\n', mode: FileMode.append, flush: true);
      exit(1);
    }
    stdout.write(File('$dir/adb_out.txt').readAsStringSync());
    await stdout.flush();
    log.writeAsStringSync('end\n', mode: FileMode.append, flush: true);
    exit(0);
  }

  log.writeAsStringSync('spawn\n', mode: FileMode.append, flush: true);
  await say('scrcpy 5.1 fake');
  await say('PID: $pid');
  await say('ARGS: ${args.join(' ')}');
  await say('ENV_ADB: ${Platform.environment['ADB']}');
  final path = Platform.environment['PATH'] ?? '';
  await say('ENV_PATH_HEAD: ${path.split(';').first}');
  await say('INFO: Renderer: direct3d11');
  switch (mode) {
    case 'run':
      await say('INFO: Texture: 1080x2400');
    case 'silent':
      break;
    case 'fail':
      await say('ERROR: Server connection failed');
      exit(1);
    case 'disconnect':
      await say('INFO: Texture: 1080x2400');
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await say('WARN: Device disconnected');
      exit(2);
    case 'exit0':
      await say('INFO: Texture: 1080x2400');
      exit(0);
    default:
      throw StateError('неизвестный режим $mode');
  }
  Timer.periodic(const Duration(seconds: 1), (_) {});
  await Completer<void>().future;
}

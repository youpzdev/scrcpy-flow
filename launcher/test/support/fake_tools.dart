import 'dart:io';

class FakeTools {
  FakeTools._(this.root, this._exe);

  final Directory root;
  final File _exe;

  static FakeTools? _built;

  static File _findDart() {
    var dir = File(Platform.resolvedExecutable).parent;
    for (var i = 0; i < 8; i++) {
      final candidate = File('${dir.path}/dart-sdk/bin/dart.exe');
      if (candidate.existsSync()) return candidate;
      final nested = File('${dir.path}/cache/dart-sdk/bin/dart.exe');
      if (nested.existsSync()) return nested;
      dir = dir.parent;
    }
    final flutterRoot = Platform.environment['FLUTTER_ROOT'];
    if (flutterRoot != null) {
      final candidate = File('$flutterRoot/bin/cache/dart-sdk/bin/dart.exe');
      if (candidate.existsSync()) return candidate;
    }
    throw StateError('dart.exe не найден от ${Platform.resolvedExecutable}');
  }

  static FakeTools build() {
    final cached = _built;
    if (cached != null) return cached;
    final root = Directory.systemTemp.createTempSync('launcher_fake_');
    final out = File('${root.path}/fake_tool.exe');
    final result = Process.runSync(_findDart().path, [
      'compile',
      'exe',
      File('test/fixtures/fake_tool.dart').absolute.path,
      '-o',
      out.path,
    ]);
    if (result.exitCode != 0) {
      throw StateError(
        'сборка подделки упала с кодом ${result.exitCode}: '
        '${result.stdout}${result.stderr}',
      );
    }

    return _built = FakeTools._(root, out);
  }

  Directory sandbox() {
    final dir = root.createTempSync('case_');
    _exe.copySync('${dir.path}/scrcpy.exe');
    _exe.copySync('${dir.path}/adb.exe');

    return dir;
  }

  static void setMode(Directory dir, String tool, String mode, {int delayMs = 0}) {
    File('${dir.path}/$tool.mode').writeAsStringSync('$mode\n$delayMs\n');
  }

  static void setAdbOutput(Directory dir, String text) {
    File('${dir.path}/adb_out.txt').writeAsStringSync(text);
  }

  static List<String> log(Directory dir, String tool) {
    final file = File('${dir.path}/$tool.log');

    return file.existsSync() ? file.readAsLinesSync() : const [];
  }
}

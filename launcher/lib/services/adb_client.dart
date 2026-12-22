import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../core/device.dart';
import '../core/strings.dart';

class AdbMissingException implements Exception {
  const AdbMissingException(this.path, this.reason);

  final String? path;
  final String reason;

  @override
  String toString() => S.adbNotFound(path, reason);
}

class AdbFailedException implements Exception {
  const AdbFailedException(this.reason);

  final String reason;

  @override
  String toString() => reason;
}

class AdbClient {
  AdbClient({required this.path, this.timeout = const Duration(seconds: 10)});

  final String? path;
  final Duration timeout;

  Future<List<Device>> listDevices() async {
    final exe = path;
    if (exe == null) throw AdbMissingException(null, S.adbNowhere);
    final Process process;
    try {
      process = await Process.start(exe, ['devices', '-l']);
    } on ProcessException catch (e) {
      throw AdbMissingException(exe, e.message);
    }
    final out = process.stdout.transform(utf8.decoder).join();
    final err = process.stderr.transform(utf8.decoder).join();
    final int code;
    try {
      code = await process.exitCode.timeout(timeout);
    } on TimeoutException {
      process.kill();
      throw AdbFailedException(S.adbTimeout(timeout.inMilliseconds));
    }
    final stdoutText = await out;
    final stderrText = await err;
    if (code != 0) {
      throw AdbFailedException(S.adbExit(code, stderrText.trim()));
    }

    return parseAdbDevices(stdoutText);
  }
}

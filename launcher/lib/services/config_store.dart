import 'dart:convert';
import 'dart:io';

import '../core/config.dart';
import '../core/strings.dart';

class ConfigCorruptException implements Exception {
  const ConfigCorruptException(this.path, this.reason);

  final String path;
  final String reason;

  @override
  String toString() => S.configCorrupt(path, reason);
}

class ConfigStore {
  ConfigStore(this.file);

  factory ConfigStore.inAppData() {
    final appData = Platform.environment['APPDATA'];
    if (appData == null || appData.isEmpty) throw StateError('переменная APPDATA не задана, негде хранить настройки');

    return ConfigStore(File('$appData\\scrcpy-launcher\\config.json'));
  }

  final File file;

  AppConfig load() {
    if (!file.existsSync()) return AppConfig.defaults;
    final text = file.readAsStringSync();
    try {
      return AppConfig.fromJson(jsonDecode(text));
    } on FormatException catch (e) {
      throw ConfigCorruptException(file.path, e.message);
    }
  }

  Future<void> save(AppConfig config) async {
    await file.parent.create(recursive: true);
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(const JsonEncoder.withIndent('  ').convert(config.toJson()));
    await tmp.rename(file.path);
  }

  Future<void> reset() async {
    if (file.existsSync()) {
      await file.rename('${file.path}.broken');
    }
    await save(AppConfig.defaults);
  }
}

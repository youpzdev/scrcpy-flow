import 'dart:io';

import 'package:flutter/widgets.dart';

import 'app/launcher_app.dart';
import 'app/launcher_controller.dart';
import 'core/language.dart';
import 'services/config_store.dart';
import 'ui/glass.dart';
import 'ui/logo.dart';

const _scrcpyPath = String.fromEnvironment('SCRCPY_PATH');
const _adbPath = String.fromEnvironment('ADB_PATH');
const _extraPath = String.fromEnvironment('SCRCPY_EXTRA_PATH');

String? _orNull(String value) => value.isEmpty ? null : value;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = LauncherController(
    store: ConfigStore.inAppData(),
    systemLanguage: Language.fromLocale(Platform.localeName),
    launcherDir: File(Platform.resolvedExecutable).parent.path,
    buildScrcpyPath: _orNull(_scrcpyPath),
    buildAdbPath: _orNull(_adbPath),
    buildExtraPathDir: _orNull(_extraPath),
  )..init();
  final glass = await loadGlassProgram();
  await loadLogo();
  runApp(
    GlassScope(
      program: glass,
      child: LauncherApp(controller: controller),
    ),
  );
}

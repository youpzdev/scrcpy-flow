import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../core/config.dart';
import '../core/device.dart';
import '../core/device_scan.dart';
import '../core/language.dart';
import '../core/launch_state.dart';
import '../core/profile.dart';
import '../core/scrcpy_args.dart';
import '../core/strings.dart';
import '../services/adb_client.dart';
import '../services/config_store.dart';
import '../services/scrcpy_process.dart';
import '../services/tool_paths.dart';
import 'home_data.dart';

class LauncherController extends ChangeNotifier implements HomeActions {
  LauncherController({
    required this.store,
    required this.launcherDir,
    required this.systemLanguage,
    this.buildScrcpyPath,
    this.buildAdbPath,
    this.buildExtraPathDir,
    this.pollInterval = const Duration(seconds: 2),
    this.adbTimeout = const Duration(seconds: 10),
  });

  final ConfigStore store;
  final String launcherDir;
  final Language systemLanguage;
  final String? buildScrcpyPath;
  final String? buildAdbPath;
  final String? buildExtraPathDir;
  final Duration pollInterval;
  final Duration adbTimeout;

  AppConfig _config = AppConfig.defaults;
  ConfigCorruptException? _corrupt;
  DeviceScan _scan = const ScanPending();
  String? _chosenSerial;
  Device? _launched;
  LaunchState _launch = LaunchState.stopped;
  ScrcpyProcess? _process;
  String? _notice;
  Timer? _timer;
  bool _polling = false;
  bool _disposed = false;
  Future<void> _saveChain = Future.value();

  ConfigCorruptException? get corrupt => _corrupt;
  LaunchState get launch => _launch;
  DeviceScan get scan => _scan;
  AppConfig get config => _config;

  ToolLocation? get _scrcpyTool => resolveTool(
    fileName: 'scrcpy.exe',
    launcherDir: launcherDir,
    settingsPath: _config.settings.scrcpyPath,
    buildPath: buildScrcpyPath,
  );

  ToolLocation? get _adbTool => resolveTool(
    fileName: 'adb.exe',
    launcherDir: launcherDir,
    settingsPath: _config.settings.adbPath,
    buildPath: buildAdbPath,
  );

  HomeData get home {
    final scan = _scan;

    return HomeData(
      scan: scan,
      target: scan is ScanOk ? pickTarget(scan, _chosenSerial) : null,
      launched: _launched,
      launch: _launch,
      profiles: _config.profiles,
      selectedProfileId: _config.selectedProfileId,
      settings: _config.settings,
      notice: _notice,
    );
  }

  void init() {
    S.language = systemLanguage;
    try {
      _config = store.load();
      _corrupt = null;
      _applyLanguage();
    } on ConfigCorruptException catch (e) {
      _corrupt = e;
      notifyListeners();

      return;
    }
    _startPolling();
    notifyListeners();
  }

  void _applyLanguage() => S.language = _config.settings.language ?? systemLanguage;

  Future<void> resetConfig() async {
    await store.reset();
    init();
  }

  void _startPolling() {
    _timer?.cancel();
    _timer = Timer.periodic(pollInterval, (_) => _poll());
    _poll();
  }

  // дергать adb по таймеру не нравится, переделать по-человечески
  Future<void> _poll() async {
    if (_polling || _disposed) return;
    _polling = true;
    DeviceScan next;
    try {
      final devices = await AdbClient(path: _adbTool?.path, timeout: adbTimeout).listDevices();
      next = ScanOk(devices);
    } on AdbMissingException catch (e) {
      next = ScanAdbMissing(e.toString());
    } on AdbFailedException catch (e) {
      next = ScanAdbFailed(e.toString());
    } on AdbParseException catch (e) {
      next = ScanAdbFailed(e.toString());
    } finally {
      _polling = false;
    }
    if (_disposed || next == _scan) return;
    _scan = next;
    notifyListeners();
  }

  @override
  ToolLocation? resolveToolFor(String fileName, String? settingsPath) {
    return resolveTool(
      fileName: fileName,
      launcherDir: launcherDir,
      settingsPath: settingsPath,
      buildPath: fileName == 'scrcpy.exe' ? buildScrcpyPath : buildAdbPath,
    );
  }

  @override
  void selectDevice(String serial) {
    _chosenSerial = serial;
    notifyListeners();
  }

  @override
  void start() {
    if (!_launch.canStart) return;
    final target = home.target;
    if (target == null) return;
    _launch = _launch.requestStart();
    _launched = target;
    notifyListeners();
    unawaited(_spawn(target));
  }

  Future<void> _spawn(Device target) async {
    final scrcpy = _scrcpyTool;
    final adb = _adbTool;
    if (scrcpy == null || adb == null) {
      _launch = _launch.onSpawnFailed(S.toolsNotSet(scrcpy: scrcpy != null, adb: adb != null));
      notifyListeners();

      return;
    }
    final args = buildScrcpyArgs(_config.selectedProfile, target.serial);
    final env = buildScrcpyEnvironment(
      adbPath: adb.path,
      extraPathDir: _config.settings.extraPathDir ?? buildExtraPathDir,
      currentPath: Platform.environment['PATH'],
    );
    final ScrcpyProcess process;
    try {
      process = await ScrcpyProcess.start(executable: scrcpy.path, args: args, environment: env);
    } on ProcessException catch (e) {
      _launch = _launch.onSpawnFailed(S.spawnFailed(scrcpy.path, e.message, e.errorCode));
      notifyListeners();

      return;
    }
    _process = process;
    final sub = process.lines.listen((line) {
      _launch = _launch.onLine(line);
      notifyListeners();
    });
    final code = await process.exitCode;
    try {
      await sub.asFuture<void>().timeout(const Duration(milliseconds: 500));
    } on TimeoutException {
      await sub.cancel();
    }
    _process = null;
    _launch = _launch.onExit(code);
    if (!_disposed) notifyListeners();
  }

  @override
  void stop() {
    if (!_launch.canStop) return;
    final process = _process;
    if (process == null) return;
    _launch = _launch.requestStop();
    notifyListeners();
    process.kill();
  }

  @override
  void selectProfile(String id) {
    _config = _config.withSelected(id);
    _persist();
  }

  @override
  void updateProfile(Profile profile) {
    _config = _config.withProfile(profile);
    _persist();
  }

  @override
  void resetProfile() {
    final id = _config.selectedProfileId;
    updateProfile(Profile.defaults.firstWhere((p) => p.id == id));
  }

  @override
  void saveSettings(LauncherSettings settings) {
    _config = _config.withSettings(settings);
    _applyLanguage();
    _persist();
    _poll();
  }

  void _persist() {
    _notice = null;
    notifyListeners();
    final snapshot = _config;
    _saveChain = _saveChain.then((_) async {
      try {
        await store.save(snapshot);
      } on FileSystemException catch (e) {
        _notice = S.saveFailed(store.file.path, e.message);
        if (!_disposed) notifyListeners();
      }
    });
  }

  Future<void> flushSaves() => _saveChain;

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}

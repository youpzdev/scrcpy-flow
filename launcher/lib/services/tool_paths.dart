import 'dart:io';

enum ToolSource { besideLauncher, settings, build }

class ToolLocation {
  const ToolLocation(this.path, this.source, this.exists);

  final String path;
  final ToolSource source;
  final bool exists;
}

ToolLocation? resolveTool({
  required String fileName,
  required String launcherDir,
  required String? settingsPath,
  required String? buildPath,
}) {
  final beside = File('$launcherDir\\$fileName');
  if (beside.existsSync()) return ToolLocation(beside.path, ToolSource.besideLauncher, true);
  if (settingsPath != null && settingsPath.isNotEmpty) {
    return ToolLocation(settingsPath, ToolSource.settings, File(settingsPath).existsSync());
  }
  if (buildPath != null && buildPath.isNotEmpty) {
    return ToolLocation(buildPath, ToolSource.build, File(buildPath).existsSync());
  }

  return null;
}

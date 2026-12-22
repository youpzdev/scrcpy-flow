import '../core/config.dart';
import '../core/device.dart';
import '../core/device_scan.dart';
import '../core/launch_state.dart';
import '../core/profile.dart';
import '../services/tool_paths.dart';

class HomeData {
  const HomeData({
    required this.scan,
    required this.target,
    required this.launch,
    required this.profiles,
    required this.selectedProfileId,
    required this.settings,
    this.launched,
    this.notice,
  });

  final DeviceScan scan;
  final Device? target;
  final Device? launched;
  final LaunchState launch;
  final List<Profile> profiles;
  final String selectedProfileId;
  final LauncherSettings settings;
  final String? notice;

  Profile get profile => profiles.firstWhere((p) => p.id == selectedProfileId);
}

abstract interface class HomeActions {
  void start();
  void stop();
  void selectDevice(String serial);
  void selectProfile(String id);
  void updateProfile(Profile profile);
  void resetProfile();
  void saveSettings(LauncherSettings settings);
  ToolLocation? resolveToolFor(String fileName, String? settingsPath);
}

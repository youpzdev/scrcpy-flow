import 'profile.dart';

class LauncherSettings {
  const LauncherSettings({this.scrcpyPath, this.adbPath, this.extraPathDir});

  static const empty = LauncherSettings();

  final String? scrcpyPath;
  final String? adbPath;
  final String? extraPathDir;

  Map<String, Object?> toJson() => {'scrcpyPath': scrcpyPath, 'adbPath': adbPath, 'extraPathDir': extraPathDir};

  factory LauncherSettings.fromJson(Object? json) {
    if (json is! Map<String, Object?>) throw FormatException('settings должен быть объектом, получено: $json');
    String? text(String key) {
      final value = json[key];
      if (value == null) return null;
      if (value is String) return value.isEmpty ? null : value;
      throw FormatException('поле settings.$key: ожидалась строка, получено: $value');
    }

    return LauncherSettings(
      scrcpyPath: text('scrcpyPath'),
      adbPath: text('adbPath'),
      extraPathDir: text('extraPathDir'),
    );
  }
}

class AppConfig {
  const AppConfig({required this.profiles, required this.selectedProfileId, required this.settings});

  static const version = 1;

  static const defaults = AppConfig(
    profiles: Profile.defaults,
    selectedProfileId: Profile.gameId,
    settings: LauncherSettings.empty,
  );

  final List<Profile> profiles;
  final String selectedProfileId;
  final LauncherSettings settings;

  Profile get selectedProfile => profiles.firstWhere((p) => p.id == selectedProfileId);

  AppConfig withProfile(Profile profile) {
    return AppConfig(
      profiles: [for (final p in profiles) p.id == profile.id ? profile : p],
      selectedProfileId: selectedProfileId,
      settings: settings,
    );
  }

  AppConfig withSelected(String id) {
    if (!profiles.any((p) => p.id == id)) throw ArgumentError('нет профиля с id $id');

    return AppConfig(profiles: profiles, selectedProfileId: id, settings: settings);
  }

  AppConfig withSettings(LauncherSettings value) {
    return AppConfig(profiles: profiles, selectedProfileId: selectedProfileId, settings: value);
  }

  Map<String, Object?> toJson() => {
    'version': version,
    'selectedProfileId': selectedProfileId,
    'profiles': [for (final p in profiles) p.toJson()],
    'settings': settings.toJson(),
  };

  factory AppConfig.fromJson(Object? json) {
    if (json is! Map<String, Object?>) throw FormatException('корень файла должен быть объектом, получено: $json');
    if (json['version'] != version) {
      throw FormatException('поле version: ожидалось $version, получено: ${json['version']}');
    }
    final rawProfiles = json['profiles'];
    if (rawProfiles is! List) throw FormatException('поле profiles должно быть списком, получено: $rawProfiles');
    final profiles = <Profile>[];
    for (var i = 0; i < rawProfiles.length; i++) {
      try {
        profiles.add(Profile.fromJson(rawProfiles[i]));
      } on FormatException catch (e) {
        throw FormatException('profiles[$i]: ${e.message}');
      }
    }
    for (final required in Profile.defaults) {
      if (!profiles.any((p) => p.id == required.id)) {
        throw FormatException('в profiles нет профиля ${required.id}');
      }
    }
    final selected = json['selectedProfileId'];
    if (selected is! String || !profiles.any((p) => p.id == selected)) {
      throw FormatException('поле selectedProfileId: нет такого профиля: $selected');
    }

    return AppConfig(
      profiles: profiles,
      selectedProfileId: selected,
      settings: LauncherSettings.fromJson(json['settings']),
    );
  }
}

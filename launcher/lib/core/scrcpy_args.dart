import 'profile.dart';

// 32767 это потолок, без него vivo жует кадр по 36 мс, пиздец
const fastEncoderOptions = 'operating-rate=32767,vendor.qti-ext-enc-low-latency.enable=1';

List<String> buildScrcpyArgs(Profile profile, String serial) {
  return [
    '-s',
    serial,
    if (profile.maxSize != null) ...['-m', '${profile.maxSize}'],
    '--max-fps',
    '${profile.maxFps}',
    '-b',
    '${profile.bitrateMbps}M',
    '--video-codec',
    profile.codec.name,
    if (profile.fastEncoder) '--video-codec-options=$fastEncoderOptions',
    '--panel',
    if (!profile.audio) '--no-audio',
    if (profile.screenOff) '-S',
    if (profile.fullscreen) '-f',
  ];
}

Map<String, String> buildScrcpyEnvironment({
  required String adbPath,
  required String? extraPathDir,
  required String? currentPath,
}) {
  final parts = [
    if (extraPathDir != null && extraPathDir.isNotEmpty) extraPathDir,
    if (currentPath != null && currentPath.isNotEmpty) currentPath,
  ];

  return {'ADB': adbPath, if (parts.isNotEmpty) 'PATH': parts.join(';')};
}

enum VideoCodec { h264, h265 }

class Profile {
  const Profile({
    required this.id,
    required this.name,
    required this.maxSize,
    required this.maxFps,
    required this.bitrateMbps,
    required this.codec,
    required this.fastEncoder,
    required this.audio,
    required this.screenOff,
    required this.fullscreen,
  });

  static const gameId = 'game';
  static const qualityId = 'quality';

  static const game = Profile(
    id: gameId,
    name: 'Игра',
    maxSize: 1920,
    maxFps: 144,
    bitrateMbps: 16,
    codec: VideoCodec.h264,
    fastEncoder: true,
    audio: true,
    screenOff: false,
    fullscreen: false,
  );

  static const quality = Profile(
    id: qualityId,
    name: 'Качество',
    maxSize: null,
    maxFps: 60,
    bitrateMbps: 24,
    codec: VideoCodec.h265,
    fastEncoder: false,
    audio: true,
    screenOff: false,
    fullscreen: false,
  );

  static const defaults = [game, quality];

  final String id;
  final String name;
  final int? maxSize;
  final int maxFps;
  final int bitrateMbps;
  final VideoCodec codec;
  final bool fastEncoder;
  final bool audio;
  final bool screenOff;
  final bool fullscreen;

  Profile copyWith({
    int? maxSize,
    bool clearMaxSize = false,
    int? maxFps,
    int? bitrateMbps,
    VideoCodec? codec,
    bool? fastEncoder,
    bool? audio,
    bool? screenOff,
    bool? fullscreen,
  }) {
    return Profile(
      id: id,
      name: name,
      maxSize: clearMaxSize ? null : (maxSize ?? this.maxSize),
      maxFps: maxFps ?? this.maxFps,
      bitrateMbps: bitrateMbps ?? this.bitrateMbps,
      codec: codec ?? this.codec,
      fastEncoder: fastEncoder ?? this.fastEncoder,
      audio: audio ?? this.audio,
      screenOff: screenOff ?? this.screenOff,
      fullscreen: fullscreen ?? this.fullscreen,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'maxSize': maxSize,
    'maxFps': maxFps,
    'bitrateMbps': bitrateMbps,
    'codec': codec.name,
    'fastEncoder': fastEncoder,
    'audio': audio,
    'screenOff': screenOff,
    'fullscreen': fullscreen,
  };

  factory Profile.fromJson(Object? json) {
    if (json is! Map<String, Object?>) throw FormatException('профиль должен быть объектом, получено: $json');
    final maxSize = _field<int?>(json, 'maxSize', allowNull: true);
    final maxFps = _field<int>(json, 'maxFps');
    final bitrate = _field<int>(json, 'bitrateMbps');
    if (maxSize != null && maxSize <= 0) throw FormatException('поле maxSize должно быть больше 0, получено: $maxSize');
    if (maxFps <= 0) throw FormatException('поле maxFps должно быть больше 0, получено: $maxFps');
    if (bitrate <= 0) throw FormatException('поле bitrateMbps должно быть больше 0, получено: $bitrate');
    final codecName = _field<String>(json, 'codec');
    final codec = VideoCodec.values.where((c) => c.name == codecName);
    if (codec.isEmpty) throw FormatException('поле codec: неизвестный кодек "$codecName", допустимы h264 и h265');

    return Profile(
      id: _field<String>(json, 'id'),
      name: _field<String>(json, 'name'),
      maxSize: maxSize,
      maxFps: maxFps,
      bitrateMbps: bitrate,
      codec: codec.first,
      fastEncoder: _field<bool>(json, 'fastEncoder'),
      audio: _field<bool>(json, 'audio'),
      screenOff: _field<bool>(json, 'screenOff'),
      fullscreen: _field<bool>(json, 'fullscreen'),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Profile &&
      other.id == id &&
      other.name == name &&
      other.maxSize == maxSize &&
      other.maxFps == maxFps &&
      other.bitrateMbps == bitrateMbps &&
      other.codec == codec &&
      other.fastEncoder == fastEncoder &&
      other.audio == audio &&
      other.screenOff == screenOff &&
      other.fullscreen == fullscreen;

  @override
  int get hashCode =>
      Object.hash(id, name, maxSize, maxFps, bitrateMbps, codec, fastEncoder, audio, screenOff, fullscreen);
}

T _field<T>(Map<String, Object?> json, String key, {bool allowNull = false}) {
  if (!json.containsKey(key)) throw FormatException('нет поля $key');
  final value = json[key];
  if (value is T) return value;
  if (allowNull && value == null) return null as T;
  throw FormatException('поле $key: ожидался тип $T, получено: $value (${value.runtimeType})');
}

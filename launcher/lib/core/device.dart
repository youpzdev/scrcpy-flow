enum DeviceState { device, unauthorized, offline, noPermissions, other }

class Device {
  const Device({
    required this.serial,
    required this.state,
    required this.rawState,
    this.model,
    this.product,
    this.transportId,
  });

  final String serial;
  final DeviceState state;
  final String rawState;
  final String? model;
  final String? product;
  final String? transportId;

  bool get isReady => state == DeviceState.device;

  String get title => model == null ? serial : model!.replaceAll('_', ' ');

  String get titleWithSerial => model == null ? serial : '$title  $serial';

  @override
  bool operator ==(Object other) =>
      other is Device &&
      other.serial == serial &&
      other.state == state &&
      other.rawState == rawState &&
      other.model == model &&
      other.product == product &&
      other.transportId == transportId;

  @override
  int get hashCode => Object.hash(serial, state, rawState, model, product, transportId);
}

class AdbParseException implements Exception {
  const AdbParseException(this.line, this.reason);

  final String line;
  final String reason;

  @override
  String toString() => 'Не разобрана строка вывода adb "$line": $reason';
}

final RegExp _deviceLine = RegExp(r'^(\S+)\s+(.+)$');
final RegExp _property = RegExp(r'^([A-Za-z_]+):(\S+)$');

List<Device> parseAdbDevices(String output) {
  final devices = <Device>[];
  var headerSeen = false;
  for (final raw in output.split('\n')) {
    final line = raw.trim();
    if (line.isEmpty || line.startsWith('* ')) continue;
    if (line == 'List of devices attached') {
      headerSeen = true;
      continue;
    }
    if (!headerSeen) throw AdbParseException(line, 'строка до заголовка списка устройств');
    final match = _deviceLine.firstMatch(line);
    if (match == null) throw AdbParseException(line, 'нет состояния после serial');
    final serial = match.group(1)!;
    final rest = match.group(2)!;
    if (rest.startsWith('no permissions')) {
      devices.add(Device(serial: serial, state: DeviceState.noPermissions, rawState: 'no permissions'));
      continue;
    }
    final tokens = rest.split(RegExp(r'\s+'));
    final rawState = tokens.first;
    final props = <String, String>{};
    for (final token in tokens.skip(1)) {
      final prop = _property.firstMatch(token);
      if (prop != null) props[prop.group(1)!] = prop.group(2)!;
    }
    devices.add(
      Device(
        serial: serial,
        state: switch (rawState) {
          'device' => DeviceState.device,
          'unauthorized' => DeviceState.unauthorized,
          'offline' => DeviceState.offline,
          _ => DeviceState.other,
        },
        rawState: rawState,
        model: props['model'],
        product: props['product'],
        transportId: props['transport_id'],
      ),
    );
  }
  if (!headerSeen) throw AdbParseException(output.trim(), 'нет заголовка списка устройств');

  return devices;
}

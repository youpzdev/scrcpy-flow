import 'device.dart';

sealed class DeviceScan {
  const DeviceScan();
}

class ScanPending extends DeviceScan {
  const ScanPending();

  @override
  bool operator ==(Object other) => other is ScanPending;

  @override
  int get hashCode => 0;
}

class ScanAdbMissing extends DeviceScan {
  const ScanAdbMissing(this.message);

  final String message;

  @override
  bool operator ==(Object other) => other is ScanAdbMissing && other.message == message;

  @override
  int get hashCode => message.hashCode;
}

class ScanAdbFailed extends DeviceScan {
  const ScanAdbFailed(this.message);

  final String message;

  @override
  bool operator ==(Object other) => other is ScanAdbFailed && other.message == message;

  @override
  int get hashCode => message.hashCode;
}

class ScanOk extends DeviceScan {
  const ScanOk(this.devices);

  final List<Device> devices;

  List<Device> get ready => [
    for (final d in devices)
      if (d.isReady) d,
  ];

  @override
  bool operator ==(Object other) {
    if (other is! ScanOk || other.devices.length != devices.length) return false;
    for (var i = 0; i < devices.length; i++) {
      if (devices[i] != other.devices[i]) return false;
    }

    return true;
  }

  @override
  int get hashCode => Object.hashAll(devices);
}

Device? pickTarget(ScanOk scan, String? chosenSerial) {
  final ready = scan.ready;
  for (final d in ready) {
    if (d.serial == chosenSerial) return d;
  }

  return ready.length == 1 ? ready.first : null;
}

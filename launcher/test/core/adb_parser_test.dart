import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_launcher/core/device.dart';

import '../support/fixtures.dart';

void main() {
  test('одно устройство: serial, состояние, модель без подчёркиваний', () {
    final devices = parseAdbDevices(fixture('adb_one_device.txt'));
    expect(devices.length, 1);
    expect(devices.single.serial, 'R58M12ABCDE');
    expect(devices.single.state, DeviceState.device);
    expect(devices.single.model, 'SM_A546B');
    expect(devices.single.title, 'SM A546B');
    expect(devices.single.transportId, '3');
  });

  test('unauthorized разбирается как unauthorized, а не как готовое', () {
    final devices = parseAdbDevices(fixture('adb_unauthorized.txt'));
    expect(devices.single.state, DeviceState.unauthorized);
    expect(devices.single.isReady, isFalse);
    expect(devices.single.title, '0123456789ABCDEF');
  });

  test('offline', () {
    final devices = parseAdbDevices(fixture('adb_offline.txt'));
    expect(devices.single.state, DeviceState.offline);
    expect(devices.single.isReady, isFalse);
  });

  test('несколько устройств, готовых два из трёх', () {
    final devices = parseAdbDevices(fixture('adb_multi.txt'));
    expect(devices.length, 3);
    expect(devices.where((d) => d.isReady).length, 2);
    expect(devices[1].serial, '192.168.1.40:5555');
    expect(devices[1].title, 'Pixel 8 Pro');
    expect(devices[2].state, DeviceState.unauthorized);
  });

  test('пустой список', () {
    expect(parseAdbDevices(fixture('adb_empty.txt')), isEmpty);
  });

  test('строки запуска демона пропускаются', () {
    final devices = parseAdbDevices(fixture('adb_daemon_start.txt'));
    expect(devices.length, 1);
    expect(devices.single.serial, 'R58M12ABCDE');
  });

  test('no permissions', () {
    final devices = parseAdbDevices(fixture('adb_no_permissions.txt'));
    expect(devices.single.state, DeviceState.noPermissions);
    expect(devices.single.isReady, isFalse);
  });

  test('переводы строк CRLF', () {
    final devices = parseAdbDevices(fixture('adb_crlf.txt'));
    expect(devices.length, 1);
    expect(devices.single.model, 'SM_A546B');
  });

  test('строка без состояния падает с текстом строки', () {
    expect(
      () => parseAdbDevices(fixture('adb_garbage_line.txt')),
      throwsA(isA<AdbParseException>().having((e) => e.line, 'line', 'R58M12ABCDE')),
    );
  });

  test('вывод без заголовка падает', () {
    expect(() => parseAdbDevices(fixture('adb_no_header.txt')), throwsA(isA<AdbParseException>()));
  });
}

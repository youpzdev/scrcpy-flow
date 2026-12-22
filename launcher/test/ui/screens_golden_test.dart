import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_launcher/app/home_data.dart';
import 'package:scrcpy_launcher/core/config.dart';
import 'package:scrcpy_launcher/core/device.dart';
import 'package:scrcpy_launcher/core/device_scan.dart';
import 'package:scrcpy_launcher/core/language.dart';
import 'package:scrcpy_launcher/core/launch_state.dart';
import 'package:scrcpy_launcher/core/profile.dart';
import 'package:scrcpy_launcher/core/strings.dart';
import 'package:scrcpy_launcher/services/tool_paths.dart';
import 'package:scrcpy_launcher/ui/corrupt_screen.dart';
import 'package:scrcpy_launcher/services/config_store.dart';
import 'package:scrcpy_launcher/ui/glass.dart';
import 'package:scrcpy_launcher/ui/home_screen.dart';
import 'package:scrcpy_launcher/ui/logo.dart';
import 'package:scrcpy_launcher/ui/theme.dart';
import 'package:scrcpy_launcher/ui/tokens.dart';
import 'package:scrcpy_launcher/ui/widgets.dart';

import '../support/fixtures.dart';

class NoActions implements HomeActions {
  @override
  void resetProfile() {}
  @override
  ToolLocation? resolveToolFor(String fileName, String? settingsPath) => null;
  @override
  void saveSettings(LauncherSettings settings) {}
  @override
  void selectDevice(String serial) {}
  @override
  void selectProfile(String id) {}
  @override
  void start() {}
  @override
  void stop() {}
  @override
  void updateProfile(Profile profile) {}
}

Future<void> loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final path in files) {
    final file = File(path);
    if (!file.existsSync()) throw StateError('шрифт $path не найден, снимок без него нельзя считать честным');
    final bytes = file.readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(Uint8List.fromList(bytes))));
  }
  await loader.load();
}

HomeData data({
  required String adbFixture,
  LaunchState launch = LaunchState.stopped,
  String? chosen,
  Profile? profile,
}) {
  final scan = ScanOk(parseAdbDevices(fixture(adbFixture)));
  final ready = scan.ready;
  Device? target;
  for (final d in ready) {
    if (d.serial == chosen) target = d;
  }
  target ??= ready.length == 1 ? ready.first : null;

  return HomeData(
    scan: scan,
    target: target,
    launched: launch.isBusy ? target : null,
    launch: launch,
    profiles: [for (final p in Profile.defaults) p.id == (profile ?? Profile.game).id ? (profile ?? Profile.game) : p],
    selectedProfileId: (profile ?? Profile.game).id,
    settings: LauncherSettings.empty,
  );
}

class Case {
  Case(this.name, this.data);
  final String name;
  final HomeData data;
}

Iterable<String> russian(WidgetTester tester) => [
  for (final w in tester.widgetList<Text>(find.byType(Text))) w.data ?? '',
  for (final w in tester.widgetList<SelectableText>(find.byType(SelectableText))) w.data ?? '',
].where((text) => text != Language.ru.title && text.contains(RegExp('[А-Яа-яЁё]')));

late ui.FragmentProgram glass;

void main() {
  setUpAll(() async {
    glass = (await loadGlassProgram())!;
    await loadLogo();
    await loadFont('Segoe UI', ['C:/Windows/Fonts/segoeui.ttf', 'C:/Windows/Fonts/seguisb.ttf']);
    await loadFont('Cascadia Mono', ['C:/Windows/Fonts/CascadiaMono.ttf']);
    final icons = FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  group('ru', () => screens(Language.ru, 'goldens'));
  group('en', () => screens(Language.en, 'goldens/en'));

  test('токены: масштаб текста не меняет число ступеней кегля', () {
    final sizes = {Tk.display.fontSize, Tk.title.fontSize, Tk.body.fontSize, Tk.label.fontSize, Tk.mono.fontSize};
    expect(sizes.length, 4, reason: 'кеглей: $sizes');
  });
}

void screens(Language language, String goldens) {
  setUp(() => S.language = language);

  final running = LaunchState.stopped
      .requestStart()
      .onLine('INFO: Renderer: direct3d11')
      .onLine('INFO: Texture (D3D11VA): 1080x2400');
  final failed = LaunchState.stopped
      .requestStart()
      .onLine('INFO: scrcpy 5.1 <https://github.com/Genymobile/scrcpy>')
      .onLine('INFO: ADB device found:')
      .onLine('--> (usb)  R58M12ABCDE            device  SM_A546B')
      .onLine('ERROR: Server connection failed')
      .onLine(
        'ERROR: Server connection failed after 3 retries, check that USB debugging is enabled and the device is authorized by the computer',
      )
      .onExit(1);

  final cases = [
    Case(
      '01-no-devices',
      HomeData(
        scan: const ScanOk([]),
        target: null,
        launch: LaunchState.stopped,
        profiles: Profile.defaults,
        selectedProfileId: Profile.gameId,
        settings: LauncherSettings.empty,
      ),
    ),
    Case('02-unauthorized', data(adbFixture: 'adb_unauthorized.txt')),
    Case('03-ready', data(adbFixture: 'adb_one_device.txt')),
    Case('04-running', data(adbFixture: 'adb_one_device.txt', launch: running)),
    Case('05-error', data(adbFixture: 'adb_one_device.txt', launch: failed, profile: Profile.quality)),
    Case('06-multiple', data(adbFixture: 'adb_multi.txt', chosen: '192.168.1.40:5555')),
  ];

  final sizes = [
    (900.0, 600.0, 1.0, '900x600'),
    (640.0, 480.0, 1.0, '640x480'),
    (640.0, 480.0, 1.5, '640x480-text1.5'),
  ];

  for (final c in cases) {
    for (final (w, h, scale, label) in sizes) {
      testWidgets('${c.name} $label', (tester) async {
        tester.view.physicalSize = Size(w, h);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          GlassScope(
            program: glass,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: buildTheme(),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: HomeScreen(data: c.data, actions: NoActions()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (language == Language.en) expect(russian(tester), isEmpty);
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('$goldens/${c.name}-$label.png'));
      });
    }
  }

  Future<void> showHome(WidgetTester tester, HomeData data) async {
    tester.view.physicalSize = const Size(900, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GlassScope(
        program: glass,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          home: HomeScreen(data: data, actions: NoActions()),
        ),
      ),
    );
  }

  testWidgets('смена языка обновляет весь открытый экран', (tester) async {
    await showHome(tester, data(adbFixture: 'adb_one_device.txt'));
    S.language = language == Language.ru ? Language.en : Language.ru;
    await showHome(tester, data(adbFixture: 'adb_one_device.txt'));
    await tester.pumpAndSettle();
    expect(russian(tester), S.language == Language.en ? isEmpty : hasLength(greaterThan(10)));
  });

  testWidgets('логотип виден с первого кадра', (tester) async {
    await showHome(tester, data(adbFixture: 'adb_one_device.txt'));
    final raw = tester.widget<RawImage>(find.descendant(of: find.byType(Logo), matching: find.byType(RawImage)));
    expect(raw.image?.width, 128);
  });

  testWidgets('запускается 900x600', (tester) async {
    await showHome(tester, data(adbFixture: 'adb_one_device.txt', launch: LaunchState.stopped.requestStart()));
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
    if (language == Language.en) expect(russian(tester), isEmpty);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('$goldens/08-starting-900x600.png'));
  });

  testWidgets('диалог настроек открывается, закрывается и открывается снова', (tester) async {
    await showHome(tester, data(adbFixture: 'adb_one_device.txt'));
    await tester.tap(find.text(S.settings));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text(S.save), findsNothing);
    await tester.tap(find.text(S.settings));
    await tester.pumpAndSettle();
    expect(find.text(S.save), findsOneWidget);
    expect(tester.takeException(), isNull);
    if (language == Language.en) expect(russian(tester), isEmpty);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('$goldens/09-settings-900x600.png'));
  });

  testWidgets('повторное сохранение при закрытии не снимает главный экран', (tester) async {
    await showHome(tester, data(adbFixture: 'adb_one_device.txt'));
    await tester.tap(find.text(S.settings));
    await tester.pumpAndSettle();
    final save = tester.widget<AppButton>(find.widgetWithText(AppButton, S.save));
    save.onPressed!();
    await tester.pump(const Duration(milliseconds: 50));
    save.onPressed!();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('масштаб Windows 150%', (tester) async {
    await showHome(tester, data(adbFixture: 'adb_one_device.txt'));
    tester.view.physicalSize = const Size(1350, 900);
    tester.view.devicePixelRatio = 1.5;
    await tester.pumpAndSettle();
    if (language == Language.en) expect(russian(tester), isEmpty);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('$goldens/11-ready-dpi150.png'));
  });

  testWidgets('нажатая кнопка и капля в пути 900x600', (tester) async {
    await showHome(tester, data(adbFixture: 'adb_one_device.txt'));
    final press = await tester.startGesture(tester.getCenter(find.text(S.start)) - const Offset(90, 0));
    await showHome(tester, data(adbFixture: 'adb_one_device.txt', profile: Profile.quality));
    await tester.pump(const Duration(milliseconds: 70));
    if (language == Language.en) expect(russian(tester), isEmpty);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('$goldens/10-motion-900x600.png'));
    await press.cancel();
    await tester.pumpAndSettle();
  });

  testWidgets('повреждённый конфиг 640x480', (tester) async {
    tester.view.physicalSize = const Size(640, 480);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GlassScope(
        program: glass,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          home: CorruptScreen(
            error: ConfigCorruptException(
              r'C:\Users\user\AppData\Roaming\scrcpy-launcher\config.json',
              S.configField('maxFps', 'int', 'abc'),
            ),
            onReset: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (language == Language.en) expect(russian(tester), isEmpty);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('$goldens/07-corrupt-640x480.png'));
  });
}

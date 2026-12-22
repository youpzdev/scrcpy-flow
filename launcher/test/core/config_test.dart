import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_launcher/core/config.dart';
import 'package:scrcpy_launcher/core/language.dart';
import 'package:scrcpy_launcher/core/profile.dart';

void main() {
  test('стартовые профили: значения из задачи', () {
    expect(Profile.game.maxSize, 1920);
    expect(Profile.game.maxFps, 144);
    expect(Profile.game.bitrateMbps, 16);
    expect(Profile.game.codec, VideoCodec.h264);
    expect(Profile.quality.maxSize, isNull);
    expect(Profile.quality.maxFps, 60);
    expect(Profile.quality.bitrateMbps, 24);
    expect(Profile.quality.codec, VideoCodec.h265);
  });

  test('круг JSON сохраняет все поля, включая null у maxSize', () {
    final changed = AppConfig.defaults
        .withProfile(Profile.quality.copyWith(maxFps: 90, audio: false))
        .withSelected(Profile.qualityId)
        .withSettings(const LauncherSettings(adbPath: 'D:/adb.exe'));
    final back = AppConfig.fromJson(jsonDecode(jsonEncode(changed.toJson())));
    expect(back.selectedProfileId, Profile.qualityId);
    expect(back.selectedProfile.maxFps, 90);
    expect(back.selectedProfile.audio, isFalse);
    expect(back.selectedProfile.maxSize, isNull);
    expect(back.settings.adbPath, 'D:/adb.exe');
    expect(back.settings.scrcpyPath, isNull);
  });

  Map<String, Object?> valid() => jsonDecode(jsonEncode(AppConfig.defaults.toJson())) as Map<String, Object?>;

  test('битый кодек называет поле', () {
    final json = valid();
    ((json['profiles'] as List)[0] as Map)['codec'] = 'av1';
    expect(
      () => AppConfig.fromJson(json),
      throwsA(isA<FormatException>().having((e) => e.message, 'message', contains('codec'))),
    );
  });

  test('отрицательная частота называет поле и значение', () {
    final json = valid();
    ((json['profiles'] as List)[1] as Map)['maxFps'] = -5;
    expect(
      () => AppConfig.fromJson(json),
      throwsA(isA<FormatException>().having((e) => e.message, 'message', allOf(contains('maxFps'), contains('-5')))),
    );
  });

  test('нет обязательного профиля', () {
    final json = valid();
    (json['profiles'] as List).removeLast();
    expect(() => AppConfig.fromJson(json), throwsFormatException);
  });

  test('чужая версия', () {
    final json = valid()..['version'] = 7;
    expect(() => AppConfig.fromJson(json), throwsFormatException);
  });

  test('язык: файл 5.1.0 без поля читается, выбранный сохраняется, чужой назван в ошибке', () {
    final old = valid();
    (old['settings'] as Map).remove('language');
    expect(AppConfig.fromJson(old).settings.language, isNull);
    final json = AppConfig.defaults.withSettings(const LauncherSettings(language: Language.ru)).toJson();
    expect(AppConfig.fromJson(jsonDecode(jsonEncode(json))).settings.language, Language.ru);
    (old['settings'] as Map)['language'] = 'de';
    expect(
      () => AppConfig.fromJson(old),
      throwsA(isA<FormatException>().having((e) => e.message, 'message', allOf(contains('language'), contains('de')))),
    );
  });

  test('язык по локали системы', () {
    expect(Language.fromLocale('ru-RU'), Language.ru);
    expect(Language.fromLocale('en-US'), Language.en);
    expect(Language.fromLocale('de_DE'), Language.en);
  });
}

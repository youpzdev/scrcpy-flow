import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_launcher/ui/home_screen.dart';
import 'package:scrcpy_launcher/ui/segments.dart';
import 'package:scrcpy_launcher/ui/theme.dart';
import 'package:scrcpy_launcher/ui/tokens.dart';
import 'package:scrcpy_launcher/ui/widgets.dart';

Future<void> show(WidgetTester tester, Widget child, {bool still = false}) => tester.pumpWidget(
  MaterialApp(
    theme: buildTheme(),
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: still),
      child: Scaffold(body: Center(child: child)),
    ),
  ),
);

double paintedWidth(WidgetTester tester, String label) {
  final box = tester.renderObject<RenderBox>(find.text(label));
  final left = box.localToGlobal(Offset.zero);
  final right = box.localToGlobal(Offset(box.size.width, 0));

  return right.dx - left.dx;
}

double luminance(Color c) => c.computeLuminance();

double contrast(Color a, Color b) {
  final x = luminance(a);
  final y = luminance(b);

  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

void main() {
  testWidgets('нажатие растит капсулу, соседи стоят, размер возвращается', (tester) async {
    await show(
      tester,
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(label: 'Первая', onPressed: () {}),
          AppButton(label: 'Вторая', onPressed: () {}),
        ],
      ),
    );
    final rest = paintedWidth(tester, 'Первая');
    final neighbour = tester.getTopLeft(find.text('Вторая'));
    final gesture = await tester.startGesture(tester.getCenter(find.text('Первая')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(paintedWidth(tester, 'Первая'), greaterThan(rest * 1.03));
    expect(tester.getTopLeft(find.text('Вторая')), neighbour);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(paintedWidth(tester, 'Первая'), closeTo(rest, 0.01));
  });

  testWidgets('отпускание за краем кнопки не запускает действие', (tester) async {
    var taps = 0;
    await show(tester, AppButton(label: 'Пуск', onPressed: () => taps++));
    final center = tester.getCenter(find.text('Пуск'));
    final gesture = await tester.startGesture(center);
    await tester.pump(const Duration(milliseconds: 200));
    await gesture.moveBy(const Offset(0, 120));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(taps, 0);
    await tester.tap(find.text('Пуск'));
    expect(taps, 1);
    await tester.pumpAndSettle();
  });

  testWidgets('пробел и Enter срабатывают ровно по разу', (tester) async {
    var taps = 0;
    await show(tester, AppButton(label: 'Пуск', onPressed: () => taps++));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    expect(taps, 2);
    await tester.pumpAndSettle();
  });

  testWidgets('пробел растит кнопку пружиной, без скачка на первом кадре', (tester) async {
    await show(tester, AppButton(label: 'Пуск', onPressed: () {}));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    final rest = paintedWidth(tester, 'Пуск');
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    final widths = [rest];
    for (var i = 0; i < 125; i++) {
      widths.add(paintedWidth(tester, 'Пуск'));
      await tester.pump(const Duration(milliseconds: 8));
    }
    final peak = widths.reduce(math.max);
    var jump = 0.0;
    for (var i = 1; i < widths.length; i++) {
      jump = math.max(jump, (widths[i] - widths[i - 1]).abs());
    }
    final growth = peak - rest;
    expect(growth, greaterThan(rest * 0.05), reason: 'рост $growth');
    expect(jump / growth, lessThan(0.25), reason: 'скачок $jump из роста $growth за один кадр 8 мс');
    await tester.pumpAndSettle();
    expect(paintedWidth(tester, 'Пуск'), closeTo(rest, 0.01));
  });

  testWidgets('кнопка тянется за указателем, но не дальше предела', (tester) async {
    await show(
      tester,
      SizedBox(
        width: 400,
        child: AppButton(label: 'Пуск', expand: true, onPressed: () {}),
      ),
    );
    final text = tester.renderObject<RenderBox>(find.text('Пуск'));
    Offset center() => text.localToGlobal(text.size.center(Offset.zero));
    final rest = center();
    final gesture = await tester.startGesture(rest);
    await gesture.moveBy(const Offset(180, 0));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final shift = center().dx - rest.dx;
    expect(shift, inInclusiveRange(7.0, 8.0), reason: 'сдвиг $shift');
    await gesture.up();
    await tester.pumpAndSettle();
    expect(center().dx, closeTo(rest.dx, 0.01));
  });

  testWidgets('частый Enter не раздувает кнопку больше одного нажатия', (tester) async {
    await show(tester, AppButton(label: 'Сброс', onPressed: () {}));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    final rest = paintedWidth(tester, 'Сброс');
    Future<double> peak(int presses) async {
      var widest = rest;
      for (var i = 0; i < presses; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        for (var ms = 0; ms < 100; ms += 10) {
          await tester.pump(const Duration(milliseconds: 10));
          widest = math.max(widest, paintedWidth(tester, 'Сброс'));
        }
      }
      await tester.pumpAndSettle();

      return widest - rest;
    }

    final one = await peak(1);
    final many = await peak(10);
    expect(many, lessThan(one * 1.25), reason: 'один раз $one, десять подряд $many');
  });

  testWidgets('кнопка, включённая под зажатым указателем, не двигается', (tester) async {
    await show(tester, const AppButton(label: 'Пуск', onPressed: null));
    final rest = tester.getCenter(find.text('Пуск'));
    final gesture = await tester.startGesture(rest);
    await show(tester, AppButton(label: 'Пуск', onPressed: () {}));
    await gesture.moveBy(const Offset(4, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final text = tester.renderObject<RenderBox>(find.text('Пуск'));
    final now = text.localToGlobal(text.size.center(Offset.zero));
    expect((now - rest).distance, lessThan(0.01), reason: 'сдвиг ${now - rest}');
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('выключенная кнопка и режим без анимации не двигаются', (tester) async {
    for (final (onPressed, still) in [(null, false), (() {}, true)]) {
      await show(
        tester,
        AppButton(label: 'Пуск', onPressed: onPressed),
        still: still,
      );
      await tester.pumpAndSettle();
      final rest = paintedWidth(tester, 'Пуск');
      final gesture = await tester.startGesture(tester.getCenter(find.text('Пуск')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(paintedWidth(tester, 'Пуск'), closeTo(rest, 0.01), reason: 'still=$still');
      await gesture.up();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('занятая кнопка не меняет ширину', (tester) async {
    await show(tester, AppButton(label: 'Запускаю', onPressed: () {}));
    final rest = tester.getSize(find.byType(AppButton)).width;
    await show(tester, const AppButton(label: 'Запускаю', onPressed: null, busy: true));
    expect(tester.getSize(find.byType(AppButton)).width, rest);
  });

  testWidgets('капля догоняет выбор после серии быстрых переключений', (tester) async {
    var selected = 0;
    late StateSetter update;
    await show(
      tester,
      StatefulBuilder(
        builder: (context, setState) {
          update = setState;
          return Segments<int>(
            values: const [0, 1],
            selected: selected,
            labelOf: (v) => v == 0 ? 'Игра' : 'Качество',
            onSelected: (v) => setState(() => selected = v),
          );
        },
      ),
    );
    Rect drop() => tester.getRect(
      find
          .descendant(
            of: find.byType(Segments<int>),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is DecoratedBox &&
                  w.decoration is ShapeDecoration &&
                  (w.decoration as ShapeDecoration).color == Tk.glassThumb,
            ),
          )
          .first,
    );
    final start = drop();
    for (final ms in [16, 50, 120, 200, 290]) {
      update(() => selected = 1 - selected);
      await tester.pump();
      await tester.pump(Duration(milliseconds: ms));
      expect(drop().width, lessThan(start.width * 1.25));
    }
    await tester.pumpAndSettle();
    expect(selected, 1);
    expect(drop().width, closeTo(start.width, 0.01));
    expect(drop().left, closeTo(start.left + start.width, 0.01));
  });

  testWidgets('строка переключателя нажимается по подписи', (tester) async {
    var value = false;
    await show(
      tester,
      SizedBox(
        width: 400,
        child: SwitchRow(label: 'Звук', value: value, onChanged: (v) => value = v),
      ),
    );
    await tester.tap(find.text('Звук'));
    expect(value, isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('поле показывает значение, сброшенное снаружи', (tester) async {
    Widget field(int value) => NumberField(value: value, label: 'Частота', onChanged: (_) {});
    await show(tester, field(144));
    await tester.enterText(find.byType(TextField), '90');
    await show(tester, field(90));
    await show(tester, field(144));
    expect(find.text('144'), findsOneWidget);
    expect(find.text('90'), findsNothing);
  });

  testWidgets('ошибочный ввод не стирается, пока значение не изменилось', (tester) async {
    Widget field() => NumberField(value: 144, label: 'Частота', onChanged: (_) {});
    await show(tester, field());
    await tester.enterText(find.byType(TextField), '0');
    await show(tester, field());
    expect(find.text('0'), findsOneWidget);
  });

  testWidgets('сдвиг курсора внутри широкой кнопки не отменяет нажатие', (tester) async {
    var taps = 0;
    await show(tester, AppButton(label: 'Пуск', expand: true, onPressed: () => taps++));
    final gesture = await tester.startGesture(tester.getCenter(find.text('Пуск')), kind: PointerDeviceKind.mouse);
    await tester.pump(const Duration(milliseconds: 200));
    await gesture.moveBy(const Offset(60, 0));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('удержание клавиши срабатывает один раз', (tester) async {
    var taps = 0;
    await show(tester, AppButton(label: 'Пуск', onPressed: () => taps++));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    for (final key in [LogicalKeyboardKey.space, LogicalKeyboardKey.enter]) {
      taps = 0;
      await tester.sendKeyDownEvent(key);
      await tester.sendKeyRepeatEvent(key);
      await tester.sendKeyRepeatEvent(key);
      await tester.sendKeyUpEvent(key);
      expect(taps, 1, reason: key.debugName);
    }
    await tester.pumpAndSettle();
  });

  testWidgets('программа чтения с экрана: подпись одна, нажатие одно', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await show(tester, AppButton(label: 'Пуск', onPressed: () => taps++));
    final labels = find.semantics
        .byPredicate((node) => node.label.contains('Пуск'))
        .evaluate()
        .map((node) => node.label);
    expect(labels, ['Пуск']);
    tester.semantics.tap(find.semantics.byLabel('Пуск'));
    await tester.pumpAndSettle();
    expect(taps, 1);
    handle.dispose();
  });

  testWidgets('фокус остаётся на кнопке, пока она занята', (tester) async {
    Future<void> button({required bool busy}) =>
        show(tester, AppButton(label: 'Пуск', busy: busy, onPressed: busy ? null : () {}));
    await button(busy: false);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    final focused = FocusManager.instance.primaryFocus;
    await button(busy: true);
    await tester.pump();
    await button(busy: false);
    await tester.pump();
    expect(FocusManager.instance.primaryFocus, same(focused));
    await tester.pumpAndSettle();
  });

  test('контраст текста на самом светлом месте фона и стекла', () {
    final scene = Tk.sceneHigh;
    final glass = Color.alphaBlend(Tk.glassFill, scene);
    final field = Color.alphaBlend(Tk.well, glass);
    final dialog = Color.alphaBlend(Tk.dialogFill, Color.alphaBlend(Tk.scrim, Tk.accent));
    final pairs = {
      'заголовок на фоне': (Tk.text1, scene),
      'пояснение на фоне': (Tk.text2, scene),
      'строка на стекле': (Tk.text2, glass),
      'ссылка на стекле': (Tk.accentText, glass),
      'подсказка в поле': (Tk.text3, field),
      'строка в диалоге': (Tk.text2, dialog),
      'статус в диалоге': (Tk.text3, dialog),
      'кнопка запуска': (Tk.onAccent, Tk.accent),
    };
    final weak = [
      for (final e in pairs.entries)
        if (contrast(e.value.$1, e.value.$2) < 4.5) '${e.key}: ${contrast(e.value.$1, e.value.$2).toStringAsFixed(2)}',
    ];
    expect(weak, isEmpty, reason: 'нужно не меньше 4.5');
  });
}

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import 'glass.dart';
import 'pressable.dart';
import 'tokens.dart';

class Segments<T> extends StatefulWidget {
  const Segments({
    super.key,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
  });

  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onSelected;

  @override
  State<Segments<T>> createState() => _SegmentsState<T>();
}

class _SegmentsState<T> extends State<Segments<T>> with SingleTickerProviderStateMixin {
  static const _inset = 3.0;
  static const _style = Tk.button;

  late final _drop = AnimationController.unbounded(vsync: this, value: _index.toDouble());

  int get _index => widget.values.indexOf(widget.selected);

  @override
  void didUpdateWidget(Segments<T> old) {
    super.didUpdateWidget(old);
    if (old.values.indexOf(old.selected) == _index) return;
    final target = _index.toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      _drop.value = target;

      return;
    }
    _drop.animateWith(SpringSimulation(Tk.dropSpring, _drop.value, target, _drop.velocity, snapToEnd: true));
  }

  @override
  void dispose() {
    _drop.dispose();
    super.dispose();
  }

  double _cellWidth(BuildContext context) {
    var widest = 0.0;
    for (final value in widget.values) {
      final painter = TextPainter(
        text: TextSpan(text: widget.labelOf(value), style: DefaultTextStyle.of(context).style.merge(_style)),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      widest = math.max(widest, painter.width);
      painter.dispose();
    }

    return widest.ceilToDouble() + 2 * Tk.space3;
  }

  Widget _labels(double cell, Color color) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final value in widget.values)
        SizedBox(
          width: cell,
          child: Center(
            child: Text(widget.labelOf(value), maxLines: 1, style: _style.copyWith(color: color)),
          ),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final cell = _cellWidth(context);
    final height = math.max(
      Tk.controlHeight,
      MediaQuery.textScalerOf(context).scale(_style.fontSize!) * 1.2 + 2 * Tk.space2,
    );
    final size = Size(cell * widget.values.length, height - 2 * _inset);

    return Container(
      padding: const EdgeInsets.all(_inset),
      decoration: const ShapeDecoration(color: Tk.well, shape: StadiumBorder()),
      child: SizedBox.fromSize(
        size: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            ExcludeSemantics(
              child: AnimatedBuilder(animation: _drop, builder: (context, _) => _dropLayer(cell, size)),
            ),
            Row(
              children: [
                for (final value in widget.values)
                  SizedBox(
                    width: cell,
                    height: size.height,
                    child: Pressable(
                      onTap: () => widget.onSelected(value),
                      semanticLabel: widget.labelOf(value),
                      selected: value == widget.selected,
                      light: Tk.lightRadius,
                      builder: (context, state) => const SizedBox.expand(),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _dropLayer(double cell, Size size) {
    final speed = _tanh(_drop.velocity.abs() / 9);
    final width = cell * (1 + 0.21 * speed);
    final tall = size.height * (1 - 0.12 * speed);
    final rect = Rect.fromCenter(
      center: Offset((_drop.value + 0.5) * cell, size.height / 2),
      width: width,
      height: tall,
    );
    final shape = RRect.fromRectAndRadius(rect, Radius.circular(tall / 2));

    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipPath(
          clipper: _DropClipper(shape, outside: true),
          child: SizedBox.fromSize(size: size, child: _labels(cell, Tk.text2)),
        ),
        Positioned.fromRect(
          rect: rect,
          child: CustomPaint(
            foregroundPainter: GlassRim(radius: tall / 2),
            child: const DecoratedBox(
              decoration: ShapeDecoration(color: Tk.glassThumb, shape: StadiumBorder()),
            ),
          ),
        ),
        ClipPath(
          clipper: _DropClipper(shape, outside: false),
          child: Transform.scale(
            scale: 1 + Tk.dropZoom * speed,
            origin: rect.center - size.center(Offset.zero),
            child: SizedBox.fromSize(size: size, child: _labels(cell, Tk.text1)),
          ),
        ),
      ],
    );
  }

  static double _tanh(double x) {
    final e = math.exp(2 * math.min(x, 20));

    return (e - 1) / (e + 1);
  }
}

class _DropClipper extends CustomClipper<Path> {
  const _DropClipper(this.shape, {required this.outside});

  final RRect shape;
  final bool outside;

  @override
  Path getClip(Size size) {
    final drop = Path()..addRRect(shape);
    if (!outside) return drop;

    return Path()
      ..fillType = PathFillType.evenOdd
      ..addRect((Offset.zero & size).inflate(size.width))
      ..addRRect(shape);
  }

  @override
  bool shouldReclip(_DropClipper old) => old.shape != shape || old.outside != outside;
}

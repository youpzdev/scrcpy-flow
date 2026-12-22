import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'tokens.dart';

class GlassRim extends CustomPainter {
  const GlassRim({required this.radius, this.tint, this.strength = 1});

  final double radius;
  final Color? tint;
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(Tk.borderWidth / 2);
    final shape = RRect.fromRectAndRadius(rect, Radius.circular(radius.clamp(0, rect.shortestSide / 2).toDouble()));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = Tk.borderWidth;
    final tint = this.tint;
    if (tint != null) {
      paint.color = tint;
    } else {
      paint.shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [_scaled(Tk.rimNear), _scaled(Tk.rimSide), _scaled(Tk.rimSide), _scaled(Tk.rimFar)],
        stops: const [0, 0.35, 0.7, 1],
      ).createShader(rect);
    }
    canvas.drawRRect(shape, paint);
  }

  Color _scaled(Color c) => c.withValues(alpha: c.a * strength);

  @override
  bool shouldRepaint(GlassRim old) => old.radius != radius || old.tint != tint || old.strength != strength;
}

Future<ui.FragmentProgram?> loadGlassProgram() async {
  try {
    return await ui.FragmentProgram.fromAsset('shaders/glass.frag');
  } on Object catch (error, stack) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'launcher glass',
        context: ErrorDescription('при загрузке shaders/glass.frag, стекло рисуется без преломления'),
      ),
    );

    return null;
  }
}

class GlassScope extends InheritedWidget {
  const GlassScope({super.key, required this.program, required super.child});

  final ui.FragmentProgram? program;

  static ui.FragmentProgram? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GlassScope>()?.program;

  @override
  bool updateShouldNotify(GlassScope old) => old.program != program;
}

Offset sceneCenter(Size window) => window.width >= Tk.wideBreakpoint
    ? Offset(Tk.space4 + (window.width - 2 * Tk.space4 - 2 * Tk.space3) / 4, window.height * 0.5 + Tk.space4)
    : Offset(window.width * 0.5, window.height * 0.2);

void _setUniforms(
  ui.FragmentShader shader, {
  required Size size,
  required Offset origin,
  required Size window,
  required double radius,
  required double bezel,
  required double depth,
  required double fill,
}) {
  final center = sceneCenter(window);
  // порядок как в glass.frag, перепутаешь и пизда картинке
  final values = [
    size.width,
    size.height,
    origin.dx,
    origin.dy,
    window.width,
    window.height,
    center.dx,
    center.dy,
    radius,
    bezel,
    depth,
    fill,
    Tk.sceneDeep.r,
    Tk.sceneDeep.g,
    Tk.sceneDeep.b,
    Tk.sceneHigh.r,
    Tk.sceneHigh.g,
    Tk.sceneHigh.b,
  ];
  for (var i = 0; i < values.length; i++) {
    shader.setFloat(i, values[i]);
  }
}

class SceneBackground extends StatelessWidget {
  const SceneBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final program = GlassScope.of(context);
    if (program == null) return ColoredBox(color: Tk.bg, child: child);

    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: CustomPaint(painter: _ScenePainter(program))),
        child,
      ],
    );
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.program);

  final ui.FragmentProgram program;
  late final ui.FragmentShader _shader = program.fragmentShader();

  @override
  void paint(Canvas canvas, Size size) {
    _setUniforms(_shader, size: size, origin: Offset.zero, window: size, radius: 0, bezel: 0, depth: 0, fill: 0);
    canvas.drawRect(Offset.zero & size, Paint()..shader = _shader);
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.program != program;
}

class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.radius = Tk.radiusPanel,
    this.fill = Tk.glassFill,
    this.tint,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color fill;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final program = GlassScope.of(context);
    final content = Padding(padding: padding, child: child);
    if (program == null) {
      return CustomPaint(
        foregroundPainter: GlassRim(radius: radius, tint: tint),
        child: DecoratedBox(
          decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(radius)),
          child: content,
        ),
      );
    }

    return CustomPaint(
      foregroundPainter: tint == null ? null : GlassRim(radius: radius, tint: tint),
      child: _RefractiveSurface(
        program: program,
        window: MediaQuery.sizeOf(context),
        radius: radius,
        fill: fill.a,
        child: content,
      ),
    );
  }
}

class _RefractiveSurface extends SingleChildRenderObjectWidget {
  const _RefractiveSurface({
    required this.program,
    required this.window,
    required this.radius,
    required this.fill,
    required super.child,
  });

  final ui.FragmentProgram program;
  final Size window;
  final double radius;
  final double fill;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderRefraction(program, window, radius, fill);

  @override
  void updateRenderObject(BuildContext context, _RenderRefraction object) {
    object.update(program, window, radius, fill);
  }
}

class _RenderRefraction extends RenderProxyBox {
  _RenderRefraction(this._program, this._window, this._radius, this._fill) : _shader = _program.fragmentShader();

  ui.FragmentProgram _program;
  ui.FragmentShader _shader;
  Size _window;
  double _radius;
  double _fill;

  void update(ui.FragmentProgram program, Size window, double radius, double fill) {
    if (program != _program) {
      _program = program;
      _shader.dispose();
      _shader = program.fragmentShader();
    } else if (window == _window && radius == _radius && fill == _fill) {
      return;
    }
    _window = window;
    _radius = radius;
    _fill = fill;
    markNeedsPaint();
  }

  @override
  void dispose() {
    _shader.dispose();
    super.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final half = size.shortestSide / 2;
    final bezel = math.min(Tk.glassBezel, half);
    _setUniforms(
      _shader,
      size: size,
      origin: localToGlobal(Offset.zero),
      window: _window,
      radius: math.min(_radius, half),
      bezel: bezel,
      depth: Tk.glassDepth * bezel / Tk.glassBezel,
      fill: _fill,
    );
    context.canvas
      ..save()
      ..translate(offset.dx, offset.dy)
      ..drawRect(Offset.zero & size, Paint()..shader = _shader)
      ..restore();
    super.paint(context, offset);
  }
}

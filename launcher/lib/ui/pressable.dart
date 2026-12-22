import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';

class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.onTap,
    required this.builder,
    this.semanticLabel,
    this.radius = Tk.controlHeight,
    this.grow = 0,
    this.light = 0,
    this.toggled,
    this.selected,
    this.busy = false,
  });

  final VoidCallback? onTap;
  final Widget Function(BuildContext context, PressState state) builder;
  final String? semanticLabel;
  final double radius;
  final double grow;
  final double light;
  final bool? toggled;
  final bool? selected;
  final bool busy;

  @override
  State<Pressable> createState() => _PressableState();
}

class PressState {
  const PressState({required this.hovered, required this.press});

  final bool hovered;
  final Animation<double> press;
}

class _PressableState extends State<Pressable> with SingleTickerProviderStateMixin {
  late final _press = AnimationController.unbounded(vsync: this);
  final _finger = ValueNotifier(Offset.zero);
  Offset _origin = Offset.zero;
  bool _hovered = false;
  bool _focused = false;
  bool _down = false;
  bool _held = false;

  static const _keys = <ShortcutActivator, Intent>{
    SingleActivator(LogicalKeyboardKey.space, includeRepeats: false): ActivateIntent(),
    SingleActivator(LogicalKeyboardKey.enter, includeRepeats: false): ActivateIntent(),
    SingleActivator(LogicalKeyboardKey.numpadEnter, includeRepeats: false): ActivateIntent(),
    // глушит автоповтор, иначе зажатый пробел долбит кнопку как ебанутый
    SingleActivator(LogicalKeyboardKey.space): DoNothingIntent(),
    SingleActivator(LogicalKeyboardKey.enter): DoNothingIntent(),
    SingleActivator(LogicalKeyboardKey.numpadEnter): DoNothingIntent(),
  };

  bool get _enabled => widget.onTap != null;

  bool get _focusable => _enabled || widget.busy;

  @override
  void didUpdateWidget(Pressable old) {
    super.didUpdateWidget(old);
    if (!_enabled) {
      _hovered = _hovered && widget.busy;
      _focused = _focused && widget.busy;
      _held = false;
      _setDown(false);
    }
  }

  @override
  void dispose() {
    _press.dispose();
    _finger.dispose();
    super.dispose();
  }

  void _setDown(bool down) {
    if (_down == down) return;
    _down = down;
    _press.animateWith(
      SpringSimulation(
        down ? Tk.pressSpring : Tk.releaseSpring,
        _press.value,
        down ? 1 : 0,
        _press.velocity,
        snapToEnd: true,
      ),
    );
  }

  bool _inside(Offset p) => (Offset.zero & context.size!).contains(p);

  void _pointerDown(PointerDownEvent e) {
    if (!_enabled || (e.buttons & kPrimaryButton) == 0) return;
    _held = true;
    _origin = e.localPosition;
    _finger.value = e.localPosition;
    _setDown(true);
  }

  void _pointerMove(PointerMoveEvent e) {
    if (!_enabled || !_held) return;
    _finger.value = e.localPosition;
    _setDown(_inside(e.localPosition));
  }

  void _pointerEnd(PointerEvent _) {
    _held = false;
    _setDown(false);
  }

  void _activate() {
    if (_held) {
      widget.onTap!();

      return;
    }
    final size = context.size!;
    _origin = size.center(Offset.zero);
    _finger.value = _origin;
    _down = false;
    _press.animateWith(
      SpringSimulation(
        Tk.releaseSpring,
        _press.value,
        0,
        Tk.keyImpulse * (1 - _press.value).clamp(0.0, 1.0),
        snapToEnd: true,
      ),
    );
    widget.onTap!();
  }

  Matrix4 _transform(Size size, bool still) {
    if (widget.grow == 0 || still || size.isEmpty) return Matrix4.identity();
    final press = _press.value;
    final scale = 1 + math.min(0.25, 2 * widget.grow / size.width) * press;
    final delta = _finger.value - _origin;
    final distance = delta.distance;
    final shift = distance == 0
        ? Offset.zero
        : delta / distance * (math.min(widget.grow, Tk.leanMax) * _tanh(distance / 90)) * press;
    final long = 1 + 1.2 * (shift.dx.abs() - shift.dy.abs()) / size.width;
    final center = size.center(Offset.zero);

    return Matrix4.identity()
      ..translateByDouble(center.dx + shift.dx, center.dy + shift.dy, 0, 1)
      ..scaleByDouble(scale * long, scale / long, 1, 1)
      ..translateByDouble(-center.dx, -center.dy, 0, 1);
  }

  static double _tanh(double x) {
    final e = math.exp(2 * x);

    return (e - 1) / (e + 1);
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final content = widget.builder(context, PressState(hovered: _hovered && _enabled, press: _press));

    return Semantics(
      button: widget.toggled == null,
      toggled: widget.toggled,
      selected: widget.selected,
      enabled: _enabled,
      label: widget.semanticLabel,
      onTap: widget.onTap,
      child: FocusableActionDetector(
        enabled: _focusable,
        shortcuts: _keys,
        mouseCursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onShowHoverHighlight: (v) => setState(() => _hovered = v),
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              if (_enabled) _activate();
              return null;
            },
          ),
        },
        child: Listener(
          onPointerDown: _pointerDown,
          onPointerMove: _pointerMove,
          onPointerUp: _pointerEnd,
          onPointerCancel: _pointerEnd,
          child: RawGestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            gestures: {
              if (_enabled)
                TapGestureRecognizer: GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                  () => TapGestureRecognizer(debugOwner: this, postAcceptSlopTolerance: null),
                  (tap) => tap.onTapUp = (details) {
                    if (_inside(details.localPosition)) widget.onTap!();
                  },
                ),
            },
            child: AnimatedBuilder(
              animation: Listenable.merge([_press, _finger]),
              builder: (context, child) => _GrowBox(transformFor: (size) => _transform(size, still), child: child!),
              child: CustomPaint(
                foregroundPainter: _PressOverlay(
                  press: _press,
                  finger: _finger,
                  radius: widget.radius,
                  light: widget.light,
                  focused: _focused,
                ),
                child: ExcludeSemantics(excluding: widget.semanticLabel != null, child: content),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GrowBox extends SingleChildRenderObjectWidget {
  const _GrowBox({required this.transformFor, required super.child});

  final Matrix4 Function(Size size) transformFor;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderGrow(transformFor);

  @override
  void updateRenderObject(BuildContext context, _RenderGrow object) {
    object.transformFor = transformFor;
  }
}

class _RenderGrow extends RenderProxyBox {
  _RenderGrow(this._transformFor);

  Matrix4 Function(Size size) _transformFor;

  set transformFor(Matrix4 Function(Size size) value) {
    _transformFor = value;
    markNeedsPaint();
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.multiply(_transformFor(size));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final transform = _transformFor(size);
    if (transform.isIdentity()) {
      layer = null;
      super.paint(context, offset);

      return;
    }
    layer = context.pushTransform(needsCompositing, offset, transform, super.paint, oldLayer: layer as TransformLayer?);
  }
}

class _PressOverlay extends CustomPainter {
  _PressOverlay({
    required this.press,
    required this.finger,
    required this.radius,
    required this.light,
    required this.focused,
  }) : super(repaint: Listenable.merge([press, finger]));

  final Animation<double> press;
  final ValueNotifier<Offset> finger;
  final double radius;
  final double light;
  final bool focused;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final corner = math.min(radius, size.shortestSide / 2);
    final shape = RRect.fromRectAndRadius(rect, Radius.circular(corner));
    final power = press.value.clamp(0.0, 1.0);
    if (light > 0 && power > 0) {
      canvas
        ..save()
        ..clipRRect(shape)
        ..drawRect(
          rect,
          Paint()
            ..shader = RadialGradient(
              colors: [
                for (final a in const [0.24, 0.14, 0.04, 0.0]) Colors.white.withValues(alpha: a * power),
              ],
              stops: const [0, 0.4, 0.75, 1],
            ).createShader(Rect.fromCircle(center: finger.value, radius: light)),
        )
        ..restore();
    }
    if (focused) {
      const out = Tk.focusGap + Tk.focusWidth / 2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.inflate(out), Radius.circular(corner + out)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = Tk.focusWidth
          ..color = Tk.accent.withValues(alpha: 0.5),
      );
    }
  }

  @override
  bool shouldRepaint(_PressOverlay old) => old.radius != radius || old.light != light || old.focused != focused;
}

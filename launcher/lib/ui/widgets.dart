import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'glass.dart';
import 'pressable.dart';
import 'tokens.dart';

enum ButtonKind { primary, secondary, plain }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = ButtonKind.secondary,
    this.height = Tk.controlHeight,
    this.expand = false,
    this.busy = false,
    this.textStyle = Tk.button,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final ButtonKind kind;
  final double height;
  final bool expand;
  final bool busy;
  final TextStyle textStyle;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final kind = this.kind == ButtonKind.primary && !enabled ? ButtonKind.secondary : this.kind;
    final color = switch (kind) {
      ButtonKind.primary => Tk.onAccent,
      ButtonKind.secondary => Tk.text1,
      ButtonKind.plain => Tk.accentText,
    };

    return AnimatedOpacity(
      opacity: enabled || busy ? 1 : Tk.disabledOpacity,
      duration: Tk.fast,
      child: Pressable(
        onTap: onPressed,
        semanticLabel: label,
        radius: double.infinity,
        grow: expand ? Tk.growLarge : Tk.growSmall,
        light: kind == ButtonKind.primary ? Tk.lightRadiusFilled : Tk.lightRadius,
        busy: busy,
        builder: (context, state) {
          final fill = switch (kind) {
            ButtonKind.primary => state.hovered ? Color.alphaBlend(Tk.glassFillHover, Tk.accent) : Tk.accent,
            ButtonKind.secondary => state.hovered ? Tk.glassThumb : Tk.glassFillStrong,
            ButtonKind.plain => state.hovered ? Tk.glassFillHover : Colors.transparent,
          };
          final text = Text(
            label,
            textAlign: TextAlign.center,
            style: textStyle.copyWith(color: color),
          );
          final content = icon == null
              ? text
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, color: color, size: MediaQuery.textScalerOf(context).scale(textStyle.fontSize! * 1.4)),
                    const SizedBox(width: Tk.space1),
                    Flexible(child: text),
                  ],
                );
          return CustomPaint(
            foregroundPainter: switch (kind) {
              ButtonKind.primary => const _FilledLight(),
              ButtonKind.secondary => const _ButtonRim(),
              ButtonKind.plain => null,
            },
            child: AnimatedContainer(
              duration: Tk.fast,
              curve: Tk.curve,
              constraints: BoxConstraints(minHeight: height),
              width: expand ? double.infinity : null,
              padding: EdgeInsets.symmetric(
                horizontal: kind == ButtonKind.plain ? Tk.space3 - Tk.space1 : Tk.space3,
                vertical: Tk.space2,
              ),
              decoration: ShapeDecoration(
                color: fill,
                shape: const StadiumBorder(),
                shadows: [
                  if (kind == ButtonKind.primary)
                    const BoxShadow(color: Tk.filledShadow, offset: Offset(0, 1), blurRadius: 8),
                ],
              ),
              child: Center(
                widthFactor: expand ? null : 1,
                heightFactor: 1,
                child: busy
                    ? Stack(
                        alignment: Alignment.center,
                        children: [
                          Visibility.maintain(visible: false, child: content),
                          SizedBox.square(
                            dimension: textStyle.fontSize,
                            child: CircularProgressIndicator(strokeWidth: 2, strokeCap: StrokeCap.round, color: color),
                          ),
                        ],
                      )
                    : content,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FilledLight extends CustomPainter {
  const _FilledLight();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(rect, Radius.circular(size.shortestSide / 2));
    final around = RRect.fromRectAndRadius(rect.inflate(Tk.sheenWidth * 2), Radius.zero);
    void inset(double dy, Color color) => canvas.drawDRRect(around, shape.shift(Offset(0, dy)), Paint()..color = color);
    canvas
      ..save()
      ..clipRRect(shape);
    inset(Tk.hairline + Tk.sheenWidth, Tk.filledSheen);
    inset(Tk.hairline, Tk.filledTop);
    inset(-Tk.hairline, Tk.filledBottom);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FilledLight old) => false;
}

class _ButtonRim extends CustomPainter {
  const _ButtonRim();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(Tk.borderWidth / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(rect.shortestSide / 2)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = Tk.borderWidth
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Tk.rimNear, Tk.rimSide, Tk.rimFar],
          stops: [0, 0.5, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_ButtonRim old) => false;
}

class StatusDot extends StatelessWidget {
  const StatusDot(this.color, {super.key});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: Tk.base,
      curve: Tk.curve,
      width: Tk.dotSize,
      height: Tk.dotSize,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class SwitchKnob extends StatelessWidget {
  const SwitchKnob({super.key, required this.value, required this.press});

  static const _width = 42.0;
  static const _height = 24.0;
  static const _inset = 3.0;
  static const _stretch = 5.0;

  final bool value;
  final Animation<double> press;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: const _ButtonRim(),
      child: AnimatedContainer(
        duration: Tk.base,
        curve: Tk.curve,
        width: _width,
        height: _height,
        padding: const EdgeInsets.all(_inset),
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        decoration: ShapeDecoration(color: value ? Tk.accent : Tk.well, shape: const StadiumBorder()),
        child: AnimatedBuilder(
          animation: press,
          builder: (context, _) => Container(
            width: _height - 2 * _inset + _stretch * press.value.clamp(0.0, 1.0),
            height: _height - 2 * _inset,
            decoration: const ShapeDecoration(color: Tk.knob, shape: StadiumBorder()),
          ),
        ),
      ),
    );
  }
}

class NumberField extends StatefulWidget {
  const NumberField({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.allowEmpty = false,
    this.hint,
  });

  final int? value;
  final ValueChanged<int?> onChanged;
  final String label;
  final bool allowEmpty;
  final String? hint;

  @override
  State<NumberField> createState() => _NumberFieldState();
}

class _NumberFieldState extends State<NumberField> {
  late final TextEditingController _controller = TextEditingController(text: widget.value?.toString() ?? '');
  bool _invalid = false;

  @override
  void didUpdateWidget(NumberField old) {
    super.didUpdateWidget(old);
    if (widget.value == old.value || int.tryParse(_controller.text) == widget.value) return;
    _controller.text = widget.value?.toString() ?? '';
    _invalid = false;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _changed(String text) {
    final parsed = int.tryParse(text);
    final valid = text.isEmpty ? widget.allowEmpty : (parsed != null && parsed > 0);
    setState(() => _invalid = !valid);
    if (valid) widget.onChanged(text.isEmpty ? null : parsed);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: Tk.numberFieldWidth,
      child: Semantics(
        label: widget.label,
        textField: true,
        child: TextField(
          controller: _controller,
          onChanged: _changed,
          textAlign: TextAlign.end,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
          style: Tk.body.copyWith(fontFeatures: Tk.tabular),
          cursorColor: Tk.accent,
          decoration: InputDecoration(
            isDense: true,
            hintText: widget.hint,
            hintStyle: Tk.body.copyWith(color: Tk.text3),
            filled: true,
            fillColor: Tk.well,
            contentPadding: const EdgeInsets.symmetric(horizontal: Tk.space2 + Tk.space1, vertical: Tk.space2),
            enabledBorder: _border(_invalid ? Tk.danger : Tk.line),
            focusedBorder: _border(_invalid ? Tk.danger : Tk.accent),
            border: _border(Tk.line),
          ),
        ),
      ),
    );
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(Tk.radiusField),
    borderSide: BorderSide(color: color, width: Tk.borderWidth),
  );
}

class TextInput extends StatelessWidget {
  const TextInput({super.key, required this.controller, required this.label});

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      textField: true,
      child: TextField(
        controller: controller,
        style: Tk.body,
        cursorColor: Tk.accent,
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: Tk.well,
          contentPadding: const EdgeInsets.symmetric(horizontal: Tk.space3, vertical: Tk.space2 + Tk.space1),
          enabledBorder: _border(Tk.line),
          focusedBorder: _border(Tk.accent),
          border: _border(Tk.line),
        ),
      ),
    );
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(Tk.radiusField),
    borderSide: BorderSide(color: color, width: Tk.borderWidth),
  );
}

class StatusPanel extends StatelessWidget {
  const StatusPanel({super.key, required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Glass(tint: color, padding: const EdgeInsets.all(Tk.space3), child: child);
  }
}

class ScrollArea extends StatefulWidget {
  const ScrollArea({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  State<ScrollArea> createState() => _ScrollAreaState();
}

class _ScrollAreaState extends State<ScrollArea> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scrollbar(
      controller: _controller,
      child: SingleChildScrollView(controller: _controller, padding: widget.padding, child: widget.child),
    );
  }
}

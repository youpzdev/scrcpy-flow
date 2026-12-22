import 'package:flutter/material.dart';

import 'glass.dart';
import 'tokens.dart';

enum PhoneScreen { absent, waiting, ready, live }

class PhoneGlyph extends StatelessWidget {
  const PhoneGlyph({super.key, required this.screen, required this.color});

  static const _aspect = 9 / 19.5;
  static const _radius = 22.0;
  static const _bezel = 5.0;

  final PhoneScreen screen;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final power = switch (screen) {
      PhoneScreen.absent => 0.0,
      PhoneScreen.waiting => 0.2,
      PhoneScreen.ready => 0.3,
      PhoneScreen.live => 0.85,
    };

    return ExcludeSemantics(
      child: AnimatedOpacity(
        opacity: screen == PhoneScreen.absent ? Tk.disabledOpacity : 1,
        duration: Tk.base,
        child: AspectRatio(
          aspectRatio: _aspect,
          child: Glass(
            radius: _radius,
            fill: Tk.glassFillHover,
            padding: const EdgeInsets.all(_bezel),
            child: AnimatedContainer(
              duration: Tk.base,
              curve: Tk.curve,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(_radius - _bezel),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color.alphaBlend(color.withValues(alpha: power * 0.15), Tk.bg),
                    Color.alphaBlend(color.withValues(alpha: power), Tk.bg),
                  ],
                ),
              ),
              alignment: Alignment.topCenter,
              padding: const EdgeInsets.only(top: Tk.space2),
              child: const DecoratedBox(
                decoration: BoxDecoration(color: Tk.lens, shape: BoxShape.circle),
                child: SizedBox.square(dimension: Tk.dotSize),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

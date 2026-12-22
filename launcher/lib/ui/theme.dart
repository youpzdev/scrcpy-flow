import 'package:flutter/material.dart';

import 'tokens.dart';

ThemeData buildTheme() {
  const scheme = ColorScheme.dark(
    primary: Tk.accent,
    onPrimary: Tk.onAccent,
    surface: Tk.bg,
    onSurface: Tk.text1,
    error: Tk.danger,
  );

  return ThemeData(
    useMaterial3: true,
    visualDensity: VisualDensity.standard,
    colorScheme: scheme,
    scaffoldBackgroundColor: Tk.bg,
    fontFamily: Tk.fontFamily,
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    focusColor: Colors.transparent,
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: Tk.accent,
      selectionColor: Tk.accent.withValues(alpha: 0.35),
      selectionHandleColor: Tk.accent,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: const WidgetStatePropertyAll(Tk.scrollThumb),
      trackColor: const WidgetStatePropertyAll(Colors.transparent),
      trackBorderColor: const WidgetStatePropertyAll(Colors.transparent),
      thickness: const WidgetStatePropertyAll(Tk.scrollbarThickness),
      radius: const Radius.circular(Tk.scrollbarThickness),
      thumbVisibility: const WidgetStatePropertyAll(true),
    ),
    textTheme: const TextTheme(bodyMedium: Tk.body, bodyLarge: Tk.body, bodySmall: Tk.label),
  );
}

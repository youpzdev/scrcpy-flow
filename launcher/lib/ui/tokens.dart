import 'package:flutter/material.dart';

abstract final class Tk {
  static const bg = Color(0xFF14161A);
  static const sceneDeep = Color(0xFF101318);
  static const sceneHigh = Color(0xFF1B3358);
  static const glassFill = Color(0x0DFFFFFF);
  static const glassFillHover = Color(0x1AFFFFFF);
  static const glassFillStrong = Color(0x24FFFFFF);
  static const glassThumb = Color(0x33FFFFFF);
  static const dialogFill = Color(0x9914161A);
  static const well = Color(0x47000000);
  static const line = Color(0x1AFFFFFF);
  static const rimNear = Color(0x66FFFFFF);
  static const rimFar = Color(0x2EFFFFFF);
  static const rimSide = Color(0x0FFFFFFF);
  static const filledTop = Color(0x99EAF4FF);
  static const filledBottom = Color(0x40EAF4FF);
  static const filledSheen = Color(0x33EAF4FF);
  static const filledShadow = Color(0x1A4E9BFF);
  static const scrollThumb = Color(0x33FFFFFF);
  static const lens = Color(0xFF000000);
  static const knob = Color(0xFFF4F6F8);

  static const text1 = Color(0xFFE6E8EB);
  static const text2 = Color(0xFFB0B6BF);
  static const text3 = Color(0xFF969DA8);
  static const accent = Color(0xFF4E9BFF);
  static const accentText = Color(0xFF7DB5FF);
  static const onAccent = Color(0xFF0B1220);
  static const danger = Color(0xFFE5584F);
  static const warn = Color(0xFFD9A441);
  static const scrim = Color(0x73000000);

  static const space1 = 4.0;
  static const space2 = 8.0;
  static const space3 = 16.0;
  static const space4 = 32.0;

  static const radiusField = 10.0;
  static const radiusRow = 12.0;
  static const radiusPanel = 20.0;
  static const borderWidth = 1.0;
  static const focusWidth = 3.0;
  static const focusGap = 3.0;
  static const dotSize = 8.0;
  static const logoSize = 28.0;
  static const hairline = 0.5;
  static const sheenWidth = 1.5;

  static const controlHeight = 34.0;
  static const ctaHeight = 50.0;
  static const rowHeight = 44.0;
  static const numberFieldWidth = 88.0;
  static const contentMaxWidth = 560.0;
  static const wideBreakpoint = 840.0;
  static const dialogWidth = 480.0;
  static const scrollbarThickness = 6.0;
  static const logMaxHeight = 168.0;
  static const phoneMinHeight = 120.0;
  static const phoneMaxHeight = 300.0;

  static const growSmall = 5.0;
  static const growLarge = 10.0;
  static const leanMax = 8.0;
  static const keyImpulse = 24.0;
  static const lightRadius = 110.0;
  static const lightRadiusFilled = 150.0;
  static const disabledOpacity = 0.4;
  static const dropZoom = 0.13;
  static const dialogBlur = 24.0;
  static const glassBezel = 21.0;
  static const glassDepth = 24.0;

  static const fast = Duration(milliseconds: 120);
  static const base = Duration(milliseconds: 220);
  static const curve = Curves.easeOutCubic;
  static const pressSpring = SpringDescription(mass: 1, stiffness: 400, damping: 28);
  static const releaseSpring = SpringDescription(mass: 1, stiffness: 225, damping: 10.8);
  static const dropSpring = SpringDescription(mass: 1, stiffness: 420, damping: 32);

  static const fontFamily = 'Segoe UI';
  static const monoFamily = 'Cascadia Mono';
  static const monoFallback = ['Consolas'];

  static const display = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w600,
    color: text1,
    letterSpacing: -0.4,
    height: 1.2,
  );
  static const title = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: text1,
    letterSpacing: -0.2,
    height: 1.2,
  );
  static const body = TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: text1, height: 1.4);
  static const bodySecondary = TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: text2, height: 1.4);
  static const button = TextStyle(fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: -0.3, height: 1.2);
  static const buttonLarge = TextStyle(fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: -0.34, height: 1.2);
  static const label = TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: text3, height: 1.3);
  static const mono = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: text2,
    fontFamily: monoFamily,
    fontFamilyFallback: monoFallback,
    height: 1.4,
  );
  static const tabular = [FontFeature.tabularFigures()];
}

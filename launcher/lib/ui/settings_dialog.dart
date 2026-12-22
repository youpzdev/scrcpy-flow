import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../app/home_data.dart';
import '../core/config.dart';
import '../core/language.dart';
import '../core/strings.dart';
import '../services/tool_paths.dart';
import 'glass.dart';
import 'segments.dart';
import 'tokens.dart';
import 'widgets.dart';

Future<void> showSettingsDialog(BuildContext context, HomeData data, HomeActions actions) {
  final still = MediaQuery.disableAnimationsOf(context);

  return showGeneralDialog<void>(
    context: context,
    barrierColor: Tk.scrim,
    barrierDismissible: true,
    barrierLabel: S.cancel,
    transitionDuration: still ? Duration.zero : Tk.base,
    transitionBuilder: (_, _, _, child) => child,
    pageBuilder: (_, animation, _) => _DialogGlass(
      animation: CurvedAnimation(parent: animation, curve: Tk.curve, reverseCurve: Tk.curve.flipped),
      child: SettingsDialog(data: data, actions: actions),
    ),
  );
}

class _DialogGlass extends StatelessWidget {
  const _DialogGlass({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(Tk.space3),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: Tk.dialogWidth),
          child: AnimatedBuilder(
            animation: animation,
            builder: (context, child) {
              final t = animation.value;
              return Transform.scale(
                scale: 0.96 + 0.04 * t,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(Tk.radiusPanel),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: Tk.dialogBlur * t, sigmaY: Tk.dialogBlur * t),
                    child: CustomPaint(
                      foregroundPainter: GlassRim(radius: Tk.radiusPanel, strength: t),
                      child: ColoredBox(
                        color: Tk.dialogFill.withValues(alpha: Tk.dialogFill.a * t),
                        child: Opacity(opacity: t, child: child),
                      ),
                    ),
                  ),
                ),
              );
            },
            child: Material(type: MaterialType.transparency, child: child),
          ),
        ),
      ),
    );
  }
}

class SettingsDialog extends StatefulWidget {
  const SettingsDialog({super.key, required this.data, required this.actions});

  final HomeData data;
  final HomeActions actions;

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  late final _scrcpy = TextEditingController(text: widget.data.settings.scrcpyPath ?? '');
  late final _adb = TextEditingController(text: widget.data.settings.adbPath ?? '');
  late final _extra = TextEditingController(text: widget.data.settings.extraPathDir ?? '');

  late Language? _language = widget.data.settings.language;
  bool _closing = false;

  @override
  void dispose() {
    _scrcpy.dispose();
    _adb.dispose();
    _extra.dispose();
    super.dispose();
  }

  String? _clean(TextEditingController c) {
    final t = c.text.trim();

    return t.isEmpty ? null : t;
  }

  void _close() {
    if (_closing) return;
    _closing = true;
    Navigator.of(context).pop();
  }

  void _save() {
    if (_closing) return;
    widget.actions.saveSettings(
      LauncherSettings(
        scrcpyPath: _clean(_scrcpy),
        adbPath: _clean(_adb),
        extraPathDir: _clean(_extra),
        language: _language,
      ),
    );
    _close();
  }

  String _status(String file, TextEditingController c) {
    final tool = widget.actions.resolveToolFor(file, _clean(c));
    if (tool == null) return S.notSet;
    final source = switch (tool.source) {
      ToolSource.besideLauncher => S.sourceBeside,
      ToolSource.settings => S.sourceSettings,
      ToolSource.build => S.sourceBuild,
    };

    return tool.exists ? source : '$source, ${S.fileMissing}: ${tool.path}';
  }

  @override
  Widget build(BuildContext context) {
    return ScrollArea(
      padding: const EdgeInsets.all(Tk.space3 + Tk.space2),
      child: ListenableBuilder(
        listenable: Listenable.merge([_scrcpy, _adb, _extra]),
        builder: (context, _) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(S.settings, style: Tk.title),
            const SizedBox(height: Tk.space3),
            Row(
              children: [
                Expanded(child: Text(S.languageLabel, style: Tk.bodySecondary)),
                Segments<Language>(
                  values: Language.values,
                  selected: _language ?? S.language,
                  labelOf: (l) => l.title,
                  onSelected: (l) => setState(() => _language = l),
                ),
              ],
            ),
            const SizedBox(height: Tk.space3),
            _field(S.scrcpyPath, _scrcpy, _status('scrcpy.exe', _scrcpy)),
            const SizedBox(height: Tk.space3),
            _field(S.adbPath, _adb, _status('adb.exe', _adb)),
            const SizedBox(height: Tk.space3),
            _field(S.extraPath, _extra, null),
            const SizedBox(height: Tk.space4),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                AppButton(label: S.cancel, onPressed: _close),
                const SizedBox(width: Tk.space2),
                AppButton(label: S.save, kind: ButtonKind.primary, onPressed: _save),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(String label, TextEditingController c, String? status) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: Tk.bodySecondary),
        const SizedBox(height: Tk.space1),
        TextInput(controller: c, label: label),
        if (status != null) ...[
          const SizedBox(height: Tk.space1),
          Text(status, style: Tk.label.copyWith(fontWeight: FontWeight.w400)),
        ],
      ],
    );
  }
}

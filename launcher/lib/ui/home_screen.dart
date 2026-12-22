import 'package:flutter/material.dart';

import '../app/home_data.dart';
import '../core/device.dart';
import '../core/device_scan.dart';
import '../core/launch_state.dart';
import '../core/profile.dart';
import '../core/strings.dart';
import 'glass.dart';
import 'logo.dart';
import 'phone_glyph.dart';
import 'pressable.dart';
import 'segments.dart';
import 'settings_dialog.dart';
import 'tokens.dart';
import 'widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.data, required this.actions});

  final HomeData data;
  final HomeActions actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SceneBackground(
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= Tk.wideBreakpoint;
            final pad = wide ? Tk.space4 : Tk.space3;
            final side = EdgeInsets.only(left: pad, right: pad, top: Tk.space2, bottom: pad);
            return Column(
              children: [
                TopBar(padding: pad, onSettings: () => showSettingsDialog(context, data, actions)),
                Expanded(
                  child: wide
                      ? _wide(side)
                      : ScrollArea(
                          padding: side,
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: Tk.contentMaxWidth),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  DevicePane(data: data, actions: actions),
                                  const SizedBox(height: Tk.space4),
                                  ProfilePane(data: data, actions: actions),
                                ],
                              ),
                            ),
                          ),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _wide(EdgeInsets side) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) => ScrollArea(
              padding: side.copyWith(right: Tk.space3),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight - side.vertical),
                child: IntrinsicHeight(
                  child: DevicePane(data: data, actions: actions, phone: true),
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: ScrollArea(
            padding: side.copyWith(left: Tk.space3),
            child: ProfilePane(data: data, actions: actions),
          ),
        ),
      ],
    );
  }
}

// можно ебануть отдельные файлы позже, а то разрослось
class TopBar extends StatelessWidget {
  const TopBar({super.key, required this.padding, required this.onSettings});

  final double padding;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: padding, vertical: Tk.space3 - Tk.space1),
      child: Row(
        children: [
          const Logo(),
          const SizedBox(width: Tk.space2),
          const Text(S.appTitle, style: Tk.title),
          const Spacer(),
          AppButton(label: S.settings, onPressed: onSettings),
        ],
      ),
    );
  }
}

enum Tone { idle, accent, warn, danger }

class Headline {
  const Headline(this.title, this.hint, this.tone, {this.openSettings = false});

  final String title;
  final String hint;
  final Tone tone;
  final bool openSettings;
}

Color toneColor(Tone tone) => switch (tone) {
  Tone.idle => Tk.text3,
  Tone.accent => Tk.accent,
  Tone.warn => Tk.warn,
  Tone.danger => Tk.danger,
};

Headline headlineFor(HomeData data) {
  final launch = data.launch;
  switch (launch.phase) {
    case LaunchPhase.starting:
      return Headline(S.startingTitle, S.startingHint, Tone.accent);
    case LaunchPhase.running:
      return Headline(S.runningTitle, data.launched!.title, Tone.accent);
    case LaunchPhase.stopping:
      return Headline(S.stoppingTitle, '', Tone.idle);
    case LaunchPhase.failed:
      return Headline(
        launch.exitCode == null ? S.spawnFailedTitle : S.failedTitle,
        launch.message ?? S.seeOutput,
        Tone.danger,
      );
    case LaunchPhase.disconnected:
      return Headline(S.disconnectedTitle, S.disconnectedHint, Tone.danger);
    case LaunchPhase.stopped:
      break;
  }
  final scan = data.scan;
  switch (scan) {
    case ScanPending():
      return Headline(S.pendingTitle, S.pendingHint, Tone.idle);
    case ScanAdbMissing():
      return Headline(S.adbMissingTitle, S.adbMissingHint, Tone.warn, openSettings: true);
    case ScanAdbFailed():
      return Headline(S.adbFailedTitle, '${S.adbFailedHint}\n${scan.message}', Tone.danger, openSettings: true);
    case ScanOk():
      if (scan.devices.isEmpty) return Headline(S.noDevicesTitle, S.noDevicesHint, Tone.idle);
      if (scan.ready.isEmpty) {
        final states = scan.devices.map((d) => d.state).toSet();
        if (states.contains(DeviceState.unauthorized)) {
          return Headline(S.unauthorizedTitle, S.unauthorizedHint, Tone.warn);
        }
        if (states.contains(DeviceState.offline)) return Headline(S.offlineTitle, S.offlineHint, Tone.warn);
        if (states.contains(DeviceState.noPermissions)) {
          return Headline(S.noPermissionsTitle, S.noPermissionsHint, Tone.warn);
        }

        return Headline(S.offlineTitle, '${S.adbState(scan.devices.first.rawState)} ${S.offlineHint}', Tone.warn);
      }
      if (data.target == null) return Headline(S.pickTitle, S.pickHint, Tone.accent);
      final t = data.target!;
      final many = scan.devices.length > 1;

      return Headline(S.readyTitle, many ? '${S.chosen} ${t.title}' : t.titleWithSerial, Tone.accent);
  }
}

PhoneScreen phoneScreenFor(HomeData data) {
  if (data.launch.isBusy) return data.launch.phase == LaunchPhase.running ? PhoneScreen.live : PhoneScreen.ready;
  final scan = data.scan;
  if (scan is! ScanOk || scan.devices.isEmpty) return PhoneScreen.absent;

  return data.target == null ? PhoneScreen.waiting : PhoneScreen.ready;
}

class DevicePane extends StatelessWidget {
  const DevicePane({super.key, required this.data, required this.actions, this.phone = false});

  final HomeData data;
  final HomeActions actions;
  final bool phone;

  @override
  Widget build(BuildContext context) {
    final headline = headlineFor(data);
    final launch = data.launch;
    final scan = data.scan;
    final devices = scan is ScanOk ? scan.devices : const <Device>[];
    final showList = devices.length > 1 && !launch.isBusy;
    final showSingle = devices.length == 1 && !devices.first.isReady && !launch.isBusy;
    final showLog = launch.phase == LaunchPhase.failed || launch.phase == LaunchPhase.disconnected;

    final showPhone = phone && !showList && !showLog;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(headline.title, textAlign: TextAlign.center, style: Tk.display),
        const SizedBox(height: Tk.space2),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: MediaQuery.textScalerOf(context).scale(Tk.body.fontSize!) * Tk.body.height!,
              child: Center(child: StatusDot(toneColor(headline.tone))),
            ),
            const SizedBox(width: Tk.space2),
            Flexible(
              child: Text(headline.hint, textAlign: TextAlign.center, style: Tk.bodySecondary),
            ),
          ],
        ),
        if (headline.openSettings) ...[
          const SizedBox(height: Tk.space3),
          Center(
            child: AppButton(label: S.openSettings, onPressed: () => showSettingsDialog(context, data, actions)),
          ),
        ],
        if (showSingle) ...[
          const SizedBox(height: Tk.space3),
          Text(
            devices.first.titleWithSerial,
            textAlign: TextAlign.center,
            style: Tk.body.copyWith(color: Tk.text3),
          ),
        ],
        if (showList) ...[
          const SizedBox(height: Tk.space3),
          Glass(
            padding: const EdgeInsets.all(Tk.space2),
            child: Column(
              children: [
                for (final d in devices)
                  DeviceRow(
                    device: d,
                    selected: data.target?.serial == d.serial,
                    onTap: d.isReady ? () => actions.selectDevice(d.serial) : null,
                  ),
              ],
            ),
          ),
        ],
        if (showPhone)
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: Tk.phoneMinHeight),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: Tk.space3),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: Tk.phoneMaxHeight),
                          child: PhoneGlyph(screen: phoneScreenFor(data), color: toneColor(headline.tone)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          const SizedBox(height: Tk.space4),
        StartButton(data: data, actions: actions),
        if (showLog) ...[const SizedBox(height: Tk.space3), OutputPanel(launch: launch)],
      ],
    );
  }
}

String stateLabel(Device device) => switch (device.state) {
  DeviceState.unauthorized => S.unauthorizedLabel,
  DeviceState.offline => S.offlineLabel,
  DeviceState.noPermissions => S.noPermissionsLabel,
  DeviceState.device || DeviceState.other => device.rawState,
};

class DeviceRow extends StatelessWidget {
  const DeviceRow({super.key, required this.device, required this.selected, required this.onTap});

  final Device device;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: [
        device.title,
        if (device.model != null) device.serial,
        if (!device.isReady) stateLabel(device),
      ].join(', '),
      selected: selected,
      radius: Tk.radiusRow,
      light: Tk.lightRadius,
      builder: (context, state) {
        return AnimatedContainer(
          duration: Tk.fast,
          curve: Tk.curve,
          constraints: const BoxConstraints(minHeight: Tk.rowHeight),
          padding: const EdgeInsets.symmetric(horizontal: Tk.space3, vertical: Tk.space2),
          decoration: BoxDecoration(
            color: selected
                ? Tk.glassFillStrong
                : state.hovered
                ? Tk.glassFillHover
                : Colors.transparent,
            borderRadius: BorderRadius.circular(Tk.radiusRow),
          ),
          child: Row(
            children: [
              StatusDot(selected ? Tk.accent : Tk.glassThumb),
              const SizedBox(width: Tk.space3),
              Expanded(
                child: Wrap(
                  spacing: Tk.space2,
                  children: [
                    Text(device.title, style: Tk.body.copyWith(color: device.isReady ? Tk.text1 : Tk.text3)),
                    if (device.model != null) Text(device.serial, style: Tk.body.copyWith(color: Tk.text3)),
                  ],
                ),
              ),
              if (!device.isReady) ...[
                const SizedBox(width: Tk.space2),
                Text(stateLabel(device), style: Tk.body.copyWith(color: Tk.warn)),
              ],
            ],
          ),
        );
      },
    );
  }
}

class StartButton extends StatelessWidget {
  const StartButton({super.key, required this.data, required this.actions});

  final HomeData data;
  final HomeActions actions;

  @override
  Widget build(BuildContext context) {
    final launch = data.launch;
    final String label;
    final VoidCallback? onPressed;
    var kind = ButtonKind.primary;
    var icon = Icons.play_arrow_rounded;
    switch (launch.phase) {
      case LaunchPhase.starting:
        label = S.starting;
        onPressed = null;
      case LaunchPhase.running:
        label = S.stop;
        onPressed = actions.stop;
        kind = ButtonKind.secondary;
        icon = Icons.stop_rounded;
      case LaunchPhase.stopping:
        label = S.stopping;
        onPressed = null;
        kind = ButtonKind.secondary;
      case LaunchPhase.failed:
      case LaunchPhase.disconnected:
        label = S.startAgain;
        onPressed = data.target == null ? null : actions.start;
      case LaunchPhase.stopped:
        label = S.start;
        onPressed = data.target == null ? null : actions.start;
    }

    return AppButton(
      label: label,
      onPressed: onPressed,
      kind: kind,
      height: Tk.ctaHeight,
      expand: true,
      busy: launch.phase == LaunchPhase.starting || launch.phase == LaunchPhase.stopping,
      textStyle: Tk.buttonLarge,
      icon: icon,
    );
  }
}

class OutputPanel extends StatelessWidget {
  const OutputPanel({super.key, required this.launch});

  final LaunchState launch;

  @override
  Widget build(BuildContext context) {
    final code = launch.exitCode;

    return StatusPanel(
      color: Tk.danger,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            code == null ? S.spawnFailedTitle : '${S.exitCode}: $code',
            style: Tk.body.copyWith(fontWeight: FontWeight.w600),
          ),
          if (launch.tail.isNotEmpty) ...[
            const SizedBox(height: Tk.space2),
            Text(S.lastOutput, style: Tk.label),
            const SizedBox(height: Tk.space1),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: Tk.logMaxHeight),
              child: ScrollArea(
                padding: const EdgeInsets.only(right: Tk.space3),
                child: SelectableText(launch.tail.join('\n'), style: Tk.mono),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String profileLabel(Profile profile) => switch (profile.id) {
  Profile.gameId => S.profileGame,
  Profile.qualityId => S.profileQuality,
  _ => profile.name,
};

class ProfilePane extends StatelessWidget {
  const ProfilePane({super.key, required this.data, required this.actions});

  final HomeData data;
  final HomeActions actions;

  @override
  Widget build(BuildContext context) {
    final p = data.profile;
    final key = p.id;
    final rows = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(S.profile, style: Tk.title)),
            Segments<String>(
              values: [for (final x in data.profiles) x.id],
              selected: p.id,
              labelOf: (id) => profileLabel(data.profiles.firstWhere((x) => x.id == id)),
              onSelected: actions.selectProfile,
            ),
          ],
        ),
        const SizedBox(height: Tk.space2),
        ParamRow(
          label: S.maxSize,
          control: NumberField(
            key: ValueKey('$key-size'),
            value: p.maxSize,
            allowEmpty: true,
            hint: S.noLimit,
            label: S.maxSize,
            onChanged: (v) =>
                actions.updateProfile(v == null ? p.copyWith(clearMaxSize: true) : p.copyWith(maxSize: v)),
          ),
        ),
        ParamRow(
          label: S.maxFps,
          control: NumberField(
            key: ValueKey('$key-fps'),
            value: p.maxFps,
            label: S.maxFps,
            onChanged: (v) => actions.updateProfile(p.copyWith(maxFps: v)),
          ),
        ),
        ParamRow(
          label: S.bitrate,
          control: NumberField(
            key: ValueKey('$key-bitrate'),
            value: p.bitrateMbps,
            label: S.bitrate,
            onChanged: (v) => actions.updateProfile(p.copyWith(bitrateMbps: v)),
          ),
        ),
        ParamRow(
          label: S.codec,
          control: Segments<VideoCodec>(
            values: VideoCodec.values,
            selected: p.codec,
            labelOf: (c) => c.name,
            onSelected: (c) => actions.updateProfile(p.copyWith(codec: c)),
          ),
        ),
        SwitchRow(
          label: S.fastEncoder,
          value: p.fastEncoder,
          onChanged: (v) => actions.updateProfile(p.copyWith(fastEncoder: v)),
        ),
        SwitchRow(
          label: S.audio,
          value: p.audio,
          onChanged: (v) => actions.updateProfile(p.copyWith(audio: v)),
        ),
        SwitchRow(
          label: S.screenOff,
          value: p.screenOff,
          onChanged: (v) => actions.updateProfile(p.copyWith(screenOff: v)),
        ),
        SwitchRow(
          label: S.fullscreen,
          value: p.fullscreen,
          onChanged: (v) => actions.updateProfile(p.copyWith(fullscreen: v)),
        ),
        const SizedBox(height: Tk.space2),
        Center(
          child: AppButton(label: S.resetProfile, onPressed: actions.resetProfile, kind: ButtonKind.plain),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Glass(padding: const EdgeInsets.fromLTRB(Tk.space3, Tk.space3, Tk.space3, Tk.space2), child: rows),
        if (data.notice != null) ...[
          const SizedBox(height: Tk.space3),
          StatusPanel(
            color: Tk.warn,
            child: Text(data.notice!, style: Tk.bodySecondary),
          ),
        ],
      ],
    );
  }
}

class ParamRow extends StatelessWidget {
  const ParamRow({super.key, required this.label, required this.control});

  final String label;
  final Widget control;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: Tk.rowHeight),
      padding: const EdgeInsets.symmetric(vertical: Tk.space1),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Tk.line, width: Tk.borderWidth),
        ),
      ),
      child: Row(
        children: [
          Expanded(child: Text(label, style: Tk.bodySecondary)),
          const SizedBox(width: Tk.space3),
          control,
        ],
      ),
    );
  }
}

class SwitchRow extends StatelessWidget {
  const SwitchRow({super.key, required this.label, required this.value, required this.onChanged});

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () => onChanged(!value),
      semanticLabel: label,
      toggled: value,
      radius: Tk.radiusField,
      builder: (context, state) => ParamRow(
        label: label,
        control: SwitchKnob(value: value, press: state.press),
      ),
    );
  }
}

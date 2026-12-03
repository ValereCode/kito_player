import 'dart:async';

import 'package:kito_player/src/core/kito_player_controller.dart';
import 'package:kito_player/src/core/kito_player_value.dart';
import 'package:kito_player/src/core/video_quality.dart';
import 'package:kito_player/src/l10n/kito_player_strings.dart';
import 'package:kito_player/src/subtitles/subtitle_track.dart';
import 'package:kito_player/src/theme/kito_player_theme.dart';
import 'package:kito_player/src/ui/kito_value_selector.dart';
import 'package:kito_player/src/ui/menus/kito_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// Gear button that opens the [KitoSettingsSheet] of [controller].
///
/// ```dart
/// KitoSettingsButton(controller: controller);
/// ```
class KitoSettingsButton extends StatelessWidget {
  /// Creates the settings button of [controller].
  const new({required this.controller, super.key});

  /// The controller the menu changes.
  final KitoPlayerController controller;

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    return IconButton(
      onPressed: () =>
          unawaited(KitoSettingsSheet.show(context, controller: controller)),
      tooltip: KitoPlayerStrings.of(context).settings,
      color: theme.iconColor,
      iconSize: theme.iconSize,
      padding: theme.buttonPadding,
      icon: Icon(theme.icons.settings),
    );
  }
}

/// The settings menu, YouTube style: one row per setting with its current
/// value — quality, speed, subtitles — each opening its choices in the same
/// panel.
///
/// The quality row only shows when the source has `qualities`, the
/// subtitles row when it has `subtitles`. Choosing a quality or subtitles
/// closes the menu. The speed page, YouTube style, stays open: the speed in
/// large, a fine slider from 0.25 to 2 in steps of 0.05 between − and +
/// buttons, and the shortcuts of `KitoPlayerConfig.speeds`.
///
/// `KitoSettingsButton` opens it; open it from your own button with
/// [KitoSettingsSheet.show]:
///
/// ```dart
/// IconButton(
///   icon: const Icon(Icons.tune_rounded),
///   onPressed: () => KitoSettingsSheet.show(context, controller: controller),
/// );
/// ```
class KitoSettingsSheet extends StatefulWidget {
  /// Creates the settings menu of [controller].
  const new({required this.controller, super.key});

  /// The controller the menu changes.
  final KitoPlayerController controller;

  /// Opens the settings menu of [controller] at the bottom of the screen.
  /// The future completes when it closes.
  static Future<void> show(
    BuildContext context, {
    required KitoPlayerController controller,
  }) => showKitoSheet<void>(
    context,
    builder: (context) => KitoSettingsSheet(controller: controller),
  );

  @override
  State<KitoSettingsSheet> createState() => _KitoSettingsSheetState();
}

enum _Page { main, quality, speed, subtitles }

/// Lowest and highest speeds of the fine slider, and its step.
const double _minSpeed = 0.25;
const double _maxSpeed = 2;
const double _speedStep = 0.05;

class _KitoSettingsSheetState extends State<KitoSettingsSheet> {
  _Page _page = _Page.main;
  bool _forward = true;

  KitoPlayerController get _controller => widget.controller;

  void _open(_Page page) => setState(() {
    _forward = page != _Page.main;
    _page = page;
  });

  void _close() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    return KitoValueSelector<
      KitoPlayerValue,
      (VideoQuality?, double, SubtitleTrack?, Size)
    >(
      listenable: _controller,
      selector: (value) =>
          (value.quality, value.speed, value.subtitle, value.size),
      builder: (context, settings) {
        final (quality, speed, subtitle, size) = settings;
        final page = switch (_page) {
          _Page.main => _mainPage(quality, speed, subtitle, size),
          _Page.quality => _qualityPage(quality, size),
          _Page.speed => _speedPage(speed),
          _Page.subtitles => _subtitlesPage(subtitle),
        };
        return AnimatedSize(
          duration: theme.fadeDuration,
          curve: theme.curve,
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: theme.fadeDuration,
            switchInCurve: theme.curve,
            switchOutCurve: theme.curve,
            transitionBuilder: (child, animation) {
              // The new page comes from the side it goes to: from the right
              // into a sub-menu, from the left back to the main one.
              final incoming = child.key == ValueKey(_page);
              final from = incoming == _forward ? 1.0 : -1.0;
              return SlideTransition(
                position: animation.drive(
                  Tween<Offset>(begin: Offset(from, 0), end: Offset.zero),
                ),
                child: child,
              );
            },
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.topCenter,
              children: [...previous, ?current],
            ),
            child: KeyedSubtree(key: ValueKey(_page), child: page),
          ),
        );
      },
    );
  }

  Widget _mainPage(
    VideoQuality? quality,
    double speed,
    SubtitleTrack? subtitle,
    Size size,
  ) {
    final strings = KitoPlayerStrings.of(context);
    final icons = KitoPlayerTheme.of(context).icons;
    final source = _controller.source;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (source.qualities.isNotEmpty)
          KitoSheetRow(
            leading: icons.quality,
            label: strings.quality,
            value: _qualityLabel(strings, quality, size),
            showChevron: true,
            onTap: () => _open(_Page.quality),
          ),
        KitoSheetRow(
          leading: icons.speed,
          label: strings.speed,
          value: _speedLabel(strings, speed),
          showChevron: true,
          onTap: () => _open(_Page.speed),
        ),
        if (source.subtitles.isNotEmpty)
          KitoSheetRow(
            leading: icons.subtitles,
            label: strings.subtitles,
            value: subtitle?.label ?? strings.subtitlesOff,
            showChevron: true,
            onTap: () => _open(_Page.subtitles),
          ),
      ],
    );
  }

  Widget _qualityPage(VideoQuality? quality, Size size) {
    final strings = KitoPlayerStrings.of(context);
    return _SubPage(
      title: strings.quality,
      onBack: () => _open(_Page.main),
      children: [
        KitoSheetRow(
          label: strings.qualityAuto(
            quality == null ? _resolution(size) : null,
          ),
          selected: quality == null,
          onTap: () => _choose(() => _controller.setQuality(null)),
        ),
        for (final option in _controller.source.qualities)
          KitoSheetRow(
            label: option.label,
            selected: option == quality,
            onTap: () => _choose(() => _controller.setQuality(option)),
          ),
      ],
    );
  }

  /// The speed in large, a fine slider between − and +, and the shortcuts
  /// of `KitoPlayerConfig.speeds`. Changing the speed keeps the menu open.
  Widget _speedPage(double speed) {
    final strings = KitoPlayerStrings.of(context);
    final theme = KitoPlayerTheme.of(context);
    void change(double value) => unawaited(
      _controller.setSpeed(_roundSpeed(value.clamp(_minSpeed, _maxSpeed))),
    );
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: theme.spacing),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: theme.spacing,
        children: [
          // The speed stays centered: the back button has a twin of its
          // width on the other side.
          Row(
            children: [
              IconButton(
                onPressed: () => _open(_Page.main),
                tooltip: strings.back,
                color: theme.iconColor,
                iconSize: theme.iconSize,
                icon: Icon(theme.icons.back),
              ),
              Expanded(
                child: Text(
                  strings.speedValue(speed),
                  style: theme.sheetHeadlineTextStyle,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(width: kMinInteractiveDimension),
            ],
          ),
          Row(
            spacing: theme.spacing,
            children: [
              _RoundButton(
                icon: theme.icons.decrease,
                tooltip: strings.speedDown,
                onPressed: speed > _minSpeed
                    ? () => change(speed - _speedStep)
                    : null,
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: theme.iconColor,
                    thumbColor: theme.iconColor,
                    inactiveTrackColor: theme.trackColor,
                    overlayColor: theme.iconColor.withValues(alpha: 0.12),
                  ),
                  child: Slider(
                    value: speed.clamp(_minSpeed, _maxSpeed),
                    min: _minSpeed,
                    max: _maxSpeed,
                    divisions: ((_maxSpeed - _minSpeed) / _speedStep).round(),
                    semanticFormatterCallback: strings.speedValue,
                    onChanged: change,
                  ),
                ),
              ),
              _RoundButton(
                icon: theme.icons.increase,
                tooltip: strings.speedUp,
                onPressed: speed < _maxSpeed
                    ? () => change(speed + _speedStep)
                    : null,
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: theme.spacing / 2,
            children: [
              for (final option in _controller.config.speeds)
                Expanded(
                  child: _SpeedChip(
                    label: strings.speedOption(option),
                    caption: option == 1 ? strings.speedNormal : null,
                    selected: option == speed,
                    onTap: () => unawaited(_controller.setSpeed(option)),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _subtitlesPage(SubtitleTrack? subtitle) {
    final strings = KitoPlayerStrings.of(context);
    return _SubPage(
      title: strings.subtitles,
      onBack: () => _open(_Page.main),
      children: [
        KitoSheetRow(
          label: strings.subtitlesOff,
          selected: subtitle == null,
          onTap: () => _choose(() => _controller.setSubtitle(null)),
        ),
        for (final track in _controller.source.subtitles)
          KitoSheetRow(
            label: track.label,
            selected: track == subtitle,
            onTap: () => _choose(() => _controller.setSubtitle(track)),
          ),
      ],
    );
  }

  void _choose(Future<void> Function() change) {
    unawaited(change());
    _close();
  }

  static String _qualityLabel(
    KitoPlayerStrings strings,
    VideoQuality? quality,
    Size size,
  ) => quality?.label ?? strings.qualityAuto(_resolution(size));

  static String _speedLabel(KitoPlayerStrings strings, double speed) =>
      speed == 1 ? strings.speedNormal : strings.speedValue(speed);

  /// `720p` for a 1280 × 720 video, or a 720 × 1280 one.
  static String? _resolution(Size size) =>
      size.isEmpty ? null : '${size.shortestSide.round()}p';

  static double _roundSpeed(double value) =>
      ((value / _speedStep).round() * _speedStep * 100).round() / 100;
}

/// Round button on either side of the speed slider.
class _RoundButton extends StatelessWidget {
  const new({required this.icon, required this.tooltip, this.onPressed});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    return Material(
      color: theme.sheetControlColor,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: IconButton(
        onPressed: onPressed,
        tooltip: tooltip,
        color: theme.iconColor,
        disabledColor: theme.trackColor,
        iconSize: theme.iconSize,
        icon: Icon(icon),
      ),
    );
  }
}

/// Pill-shaped speed shortcut, with an optional [caption] under it, such as
/// « Normal » under 1.
class _SpeedChip extends StatelessWidget {
  const new({
    required this.label,
    required this.selected,
    required this.onTap,
    this.caption,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final theme = KitoPlayerTheme.of(context);
    final caption = this.caption;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: theme.spacing / 2,
      children: [
        Semantics(
          button: true,
          selected: selected,
          child: Material(
            color: selected ? theme.iconColor : theme.sheetControlColor,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: SizedBox(
                height: kMinInteractiveDimension,
                width: double.infinity,
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      // The menu's color, opaque even when the menu lets the
                      // video show through.
                      style: selected
                          ? theme.sheetTextStyle.copyWith(
                              color: theme.sheetBackground.withValues(alpha: 1),
                            )
                          : theme.sheetTextStyle,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (caption != null)
          Text(
            caption,
            style: theme.sheetValueTextStyle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    );
  }
}

/// A sub-menu: a header with a back button, then the choices, scrolling
/// when they do not fit.
class _SubPage extends StatelessWidget {
  const new({
    required this.title,
    required this.onBack,
    required this.children,
  });

  final String title;
  final VoidCallback onBack;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        KitoSheetHeader(title: title, onBack: onBack),
        Flexible(
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: children),
          ),
        ),
      ],
    );
  }
}

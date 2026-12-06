import 'package:flutter/services.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:volume_controller/volume_controller.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Device services a `KitoPlayer` relies on: keeping the screen on, the
/// orientation and system bars of full screen, the screen brightness, the
/// media volume and haptic feedback.
///
/// [KitoSystemControls.platform] is the default. Pass another implementation
/// to `KitoPlayer.systemControls` to change how these behave, or to replace
/// them in tests. To change a single behaviour, hand the others to
/// [KitoSystemControls.platform]:
///
/// ```dart
/// class SilentControls extends KitoSystemControls {
///   const SilentControls();
///
///   static const _platform = KitoSystemControls.platform;
///
///   // No vibration on long press.
///   @override
///   Future<void> hapticFeedback() async {}
///
///   @override
///   Future<void> keepScreenOn({required bool enabled}) =>
///       _platform.keepScreenOn(enabled: enabled);
///
///   // … the other methods call _platform the same way.
/// }
///
/// KitoPlayer(controller: controller, systemControls: const SilentControls());
/// ```
abstract class KitoSystemControls {
  /// Base constructor for implementations.
  const new();

  /// The default, built on `wakelock_plus`, `SystemChrome`,
  /// `screen_brightness` and `volume_controller`. Platform failures are
  /// ignored: they never stop playback.
  static const KitoSystemControls platform = _PlatformSystemControls();

  /// Keeps the screen on while [enabled] is true, lets it sleep otherwise.
  ///
  /// `KitoPlayer` counts its players per instance of these controls: it
  /// asks for the screen to stay on when the first one starts playing, and
  /// lets it sleep when the last one stops or leaves.
  Future<void> keepScreenOn({required bool enabled});

  /// Turns the device for full screen, in landscape when [landscape] is
  /// true and in portrait otherwise, and hides the system bars.
  Future<void> enterFullscreen({required bool landscape});

  /// Leaves full screen: allows [orientations] (an empty list gives the
  /// choice back to the platform) and restores the system [uiMode].
  Future<void> exitFullscreen({
    required List<DeviceOrientation> orientations,
    required SystemUiMode uiMode,
  });

  /// Brightness of the screen for this app, from 0 to 1.
  Future<double> brightness();

  /// Sets the brightness of the screen for this app, from 0 to 1.
  Future<void> setBrightness(double brightness);

  /// Gives the screen brightness back to the system setting.
  Future<void> resetBrightness();

  /// Media volume of the device, from 0 to 1.
  Future<double> volume();

  /// Sets the media volume of the device, from 0 to 1, without showing the
  /// system volume panel.
  Future<void> setVolume(double volume);

  /// Light vibration acknowledging a gesture, such as a long press.
  Future<void> hapticFeedback();
}

class _PlatformSystemControls extends KitoSystemControls {
  const new();

  /// Level assumed when the platform cannot tell the current one.
  static const double _unknownLevel = 0.5;

  @override
  Future<void> keepScreenOn({required bool enabled}) async {
    try {
      await WakelockPlus.toggle(enable: enabled);
    } on Exception {
      // The screen may sleep: playback goes on anyway.
    }
  }

  @override
  Future<void> enterFullscreen({required bool landscape}) async {
    try {
      await SystemChrome.setPreferredOrientations(
        landscape
            ? const [
                DeviceOrientation.landscapeLeft,
                DeviceOrientation.landscapeRight,
              ]
            : const [
                DeviceOrientation.portraitUp,
                DeviceOrientation.portraitDown,
              ],
      );
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } on Exception {
      // Full screen still fills the screen, in the current orientation.
    }
  }

  @override
  Future<void> exitFullscreen({
    required List<DeviceOrientation> orientations,
    required SystemUiMode uiMode,
  }) async {
    try {
      await SystemChrome.setPreferredOrientations(orientations);
      await SystemChrome.setEnabledSystemUIMode(uiMode);
    } on Exception {
      // Nothing more can be done: the app keeps the current settings.
    }
  }

  @override
  Future<double> brightness() async {
    try {
      return await ScreenBrightness.instance.application;
    } on Exception {
      return _unknownLevel;
    }
  }

  @override
  Future<void> setBrightness(double brightness) async {
    try {
      // The plugin throws a RangeError outside 0–1.
      await ScreenBrightness.instance.setApplicationScreenBrightness(
        brightness.clamp(0.0, 1.0),
      );
    } on Exception {
      // The brightness stays as it was.
    }
  }

  @override
  Future<void> resetBrightness() async {
    try {
      await ScreenBrightness.instance.resetApplicationScreenBrightness();
    } on Exception {
      // The brightness stays as it was.
    }
  }

  @override
  Future<double> volume() async {
    try {
      return await VolumeController.instance.getVolume();
    } on Exception {
      return _unknownLevel;
    }
  }

  @override
  Future<void> setVolume(double volume) async {
    try {
      final controller = VolumeController.instance..showSystemUI = false;
      await controller.setVolume(volume.clamp(0.0, 1.0));
    } on Exception {
      // The volume stays as it was.
    }
  }

  @override
  Future<void> hapticFeedback() async {
    try {
      await HapticFeedback.lightImpact();
    } on Exception {
      // No vibration on this device.
    }
  }
}

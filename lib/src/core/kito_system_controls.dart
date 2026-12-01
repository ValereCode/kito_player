import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Device services a `KitoPlayer` relies on: keeping the screen on, and the
/// orientation and system bars of full screen.
///
/// [KitoSystemControls.platform] is the default. Pass another implementation
/// to `KitoPlayer.systemControls` to change how full screen behaves, or to
/// replace these services in tests.
abstract class KitoSystemControls {
  /// Base constructor for implementations.
  const new();

  /// The default: `wakelock_plus` for the screen, `SystemChrome` for
  /// orientation and system bars. Platform failures are ignored: they never
  /// stop playback.
  static const KitoSystemControls platform = _PlatformSystemControls();

  /// Keeps the screen on while [enabled] is true, lets it sleep otherwise.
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
}

class _PlatformSystemControls extends KitoSystemControls {
  const new();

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
}

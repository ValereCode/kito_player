import 'package:flutter/services.dart';
import 'package:kito_player/kito_player.dart';

/// Services système factices : enregistre les appels au lieu de toucher à
/// l'écran, à l'orientation ou aux barres système.
class FakeSystemControls extends KitoSystemControls {
  new();

  /// Appels reçus, dans l'ordre, sous une forme lisible.
  final List<String> calls = <String>[];

  /// Si l'écran est maintenu allumé en ce moment.
  bool screenKeptOn = false;

  @override
  Future<void> keepScreenOn({required bool enabled}) async {
    calls.add('keepScreenOn($enabled)');
    screenKeptOn = enabled;
  }

  @override
  Future<void> enterFullscreen({required bool landscape}) async {
    calls.add(
      landscape ? 'enterFullscreen(paysage)' : 'enterFullscreen(portrait)',
    );
  }

  @override
  Future<void> exitFullscreen({
    required List<DeviceOrientation> orientations,
    required SystemUiMode uiMode,
  }) async {
    calls.add('exitFullscreen(${orientations.length}, ${uiMode.name})');
  }
}

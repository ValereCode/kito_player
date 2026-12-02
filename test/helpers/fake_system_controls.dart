import 'package:flutter/services.dart';
import 'package:kito_player/kito_player.dart';

/// Services système factices : enregistre les appels au lieu de toucher à
/// l'écran, à l'orientation, aux barres système, à la luminosité ou au
/// volume.
class FakeSystemControls extends KitoSystemControls {
  new({this.brightnessLevel = 0.5, this.volumeLevel = 0.5});

  /// Appels reçus, dans l'ordre, sous une forme lisible.
  final List<String> calls = <String>[];

  /// Si l'écran est maintenu allumé en ce moment.
  bool screenKeptOn = false;

  /// Luminosité actuelle, de 0 à 1.
  double brightnessLevel;

  /// Volume actuel, de 0 à 1.
  double volumeLevel;

  /// Nombre de vibrations demandées.
  int haptics = 0;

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

  @override
  Future<double> brightness() async => brightnessLevel;

  @override
  Future<void> setBrightness(double brightness) async {
    calls.add('setBrightness');
    brightnessLevel = brightness;
  }

  @override
  Future<void> resetBrightness() async => calls.add('resetBrightness');

  @override
  Future<double> volume() async => volumeLevel;

  @override
  Future<void> setVolume(double volume) async {
    calls.add('setVolume');
    volumeLevel = volume;
  }

  @override
  Future<void> hapticFeedback() async => haptics++;
}

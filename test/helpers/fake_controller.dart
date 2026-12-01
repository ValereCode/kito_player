import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';

import 'fake_player_engine.dart';

/// Source par défaut des tests : jamais lue, le moteur est factice.
const testSource = VideoSource.network('https://example.com/video.mp4');

/// Contrôleur sur un moteur factice de [engines], libéré à la fin du test.
KitoPlayerController fakeController(
  FakeEngineFactory engines, {
  VideoSource source = testSource,
  KitoPlayerConfig config = const KitoPlayerConfig(),
}) {
  final controller = KitoPlayerController(
    source: source,
    config: config,
    engineFactory: engines.create,
  );
  addTearDown(controller.dispose);
  return controller;
}

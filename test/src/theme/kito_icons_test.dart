import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('les icônes par défaut sont les icônes Material arrondies', () {
    const icons = KitoIcons();

    expect(icons.play, Icons.play_arrow_rounded);
    expect(icons.pause, Icons.pause_rounded);
    expect(icons.replay, Icons.replay_rounded);
    expect(icons.seekBackward10, Icons.replay_10_rounded);
    expect(icons.seekForward10, Icons.forward_10_rounded);
    expect(icons.fullscreen, Icons.fullscreen_rounded);
    expect(icons.exitFullscreen, Icons.fullscreen_exit_rounded);
    expect(icons.settings, Icons.settings_outlined);
    expect(icons.subtitlesOn, Icons.closed_caption);
    expect(icons.subtitlesOff, Icons.closed_caption_off_outlined);
  });

  test('== et hashCode tiennent compte de chaque icône', () {
    const icons = KitoIcons();
    const other = IconData(0xe000, fontFamily: 'Custom');
    final variants = [
      const KitoIcons(play: other),
      const KitoIcons(pause: other),
      const KitoIcons(replay: other),
      const KitoIcons(seekBackward10: other),
      const KitoIcons(seekForward10: other),
      const KitoIcons(seekBackward: other),
      const KitoIcons(seekForward: other),
      const KitoIcons(seekChevron: other),
      const KitoIcons(speedBoost: other),
      const KitoIcons(fullscreen: other),
      const KitoIcons(exitFullscreen: other),
      const KitoIcons(settings: other),
      const KitoIcons(quality: other),
      const KitoIcons(speed: other),
      const KitoIcons(subtitles: other),
      const KitoIcons(subtitlesOn: other),
      const KitoIcons(subtitlesOff: other),
      const KitoIcons(next: other),
      const KitoIcons(back: other),
      const KitoIcons(selected: other),
      const KitoIcons(more: other),
      const KitoIcons(decrease: other),
      const KitoIcons(increase: other),
      const KitoIcons(error: other),
      const KitoIcons(retry: other),
      const KitoIcons(brightnessLow: other),
      const KitoIcons(brightnessMedium: other),
      const KitoIcons(brightnessHigh: other),
      const KitoIcons(volumeOff: other),
      const KitoIcons(volumeDown: other),
      const KitoIcons(volumeUp: other),
    ];

    expect(const KitoIcons(), icons);
    expect(const KitoIcons().hashCode, icons.hashCode);
    for (final variant in variants) {
      expect(variant, isNot(icons));
    }
    // Chaque variante ne change qu'une icône, chacune une autre.
    expect(variants.toSet(), hasLength(variants.length));
  });
}

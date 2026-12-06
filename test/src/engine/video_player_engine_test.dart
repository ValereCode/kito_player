import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';

void main() {
  group('canSeekAfterEnd', () {
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    test('faux sur Android, où ExoPlayer peut bloquer après la fin', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(VideoPlayerEngine().canSeekAfterEnd, isFalse);
    });

    test('vrai ailleurs', () {
      for (final platform in [TargetPlatform.iOS, TargetPlatform.macOS]) {
        debugDefaultTargetPlatformOverride = platform;
        expect(
          VideoPlayerEngine().canSeekAfterEnd,
          isTrue,
          reason: '$platform',
        );
      }
    });
  });
}

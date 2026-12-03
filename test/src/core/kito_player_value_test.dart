import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';

void main() {
  const error = KitoNetworkException('offline');
  const quality = VideoQuality(label: '720p', url: 'https://x/720.m3u8');
  const track = SubtitleTrack.memory(label: 'Français', text: 'WEBVTT');
  const cue = SubtitleCue(
    start: Duration(seconds: 9),
    end: Duration(seconds: 11),
    text: 'Bonjour',
  );
  const full = KitoPlayerValue(
    status: KitoPlayerStatus.playing,
    position: Duration(seconds: 10),
    duration: Duration(minutes: 3),
    buffered: Duration(seconds: 40),
    speed: 1.5,
    volume: 0.5,
    size: Size(1280, 720),
    error: error,
    isFullscreen: true,
    isZoomed: true,
    quality: quality,
    subtitle: track,
    subtitleCue: cue,
  );

  test('décrit par défaut un lecteur pas encore initialisé', () {
    const value = KitoPlayerValue();

    expect(value.status, KitoPlayerStatus.idle);
    expect(value.position, Duration.zero);
    expect(value.duration, Duration.zero);
    expect(value.buffered, Duration.zero);
    expect(value.speed, 1);
    expect(value.volume, 1);
    expect(value.size, Size.zero);
    expect(value.error, isNull);
    expect(value.hasError, isFalse);
    expect(value.isFullscreen, isFalse);
    expect(value.isZoomed, isFalse);
    expect(value.quality, isNull);
    expect(value.subtitle, isNull);
    expect(value.subtitleCue, isNull);
  });

  test('isInitialized vaut vrai dès que la vidéo est chargée', () {
    const initialized = {
      KitoPlayerStatus.idle: false,
      KitoPlayerStatus.loading: false,
      KitoPlayerStatus.ready: true,
      KitoPlayerStatus.playing: true,
      KitoPlayerStatus.paused: true,
      KitoPlayerStatus.buffering: true,
      KitoPlayerStatus.completed: true,
      KitoPlayerStatus.error: false,
    };
    for (final MapEntry(key: status, value: expected) in initialized.entries) {
      expect(
        KitoPlayerValue(status: status).isInitialized,
        expected,
        reason: status.name,
      );
    }
  });

  test('isPlaying ne vaut vrai qu’en lecture', () {
    for (final status in KitoPlayerStatus.values) {
      expect(
        KitoPlayerValue(status: status).isPlaying,
        status == KitoPlayerStatus.playing,
        reason: status.name,
      );
    }
  });

  test('aspectRatio vient de la taille, null tant qu’elle est inconnue', () {
    expect(const KitoPlayerValue().aspectRatio, isNull);
    expect(full.aspectRatio, 1280 / 720);
  });

  test('copyWith remplace chaque champ', () {
    final copy = const KitoPlayerValue().copyWith(
      status: full.status,
      position: full.position,
      duration: full.duration,
      buffered: full.buffered,
      speed: full.speed,
      volume: full.volume,
      size: full.size,
      error: full.error,
      isFullscreen: full.isFullscreen,
      isZoomed: full.isZoomed,
      quality: full.quality,
      subtitle: full.subtitle,
      subtitleCue: full.subtitleCue,
    );

    expect(copy, full);
    expect(full.copyWith(), full);
  });

  test('copyWith garde les champs facultatifs, sauf avec clear…', () {
    expect(full.copyWith().error, same(error));
    expect(full.copyWith(clearError: true).error, isNull);
    expect(full.copyWith().quality, quality);
    expect(full.copyWith(clearQuality: true).quality, isNull);
    expect(full.copyWith().subtitle, track);
    expect(full.copyWith(clearSubtitle: true).subtitle, isNull);
    expect(full.copyWith().subtitleCue, cue);
    expect(full.copyWith(clearSubtitleCue: true).subtitleCue, isNull);
  });

  test('== et hashCode tiennent compte de chaque champ', () {
    const copy = KitoPlayerValue(
      status: KitoPlayerStatus.playing,
      position: Duration(seconds: 10),
      duration: Duration(minutes: 3),
      buffered: Duration(seconds: 40),
      speed: 1.5,
      volume: 0.5,
      size: Size(1280, 720),
      error: error,
      isFullscreen: true,
      isZoomed: true,
      quality: quality,
      subtitle: track,
      subtitleCue: cue,
    );
    expect(copy, full);
    expect(copy.hashCode, full.hashCode);

    final variants = [
      full.copyWith(status: KitoPlayerStatus.paused),
      full.copyWith(position: Duration.zero),
      full.copyWith(duration: Duration.zero),
      full.copyWith(buffered: Duration.zero),
      full.copyWith(speed: 2),
      full.copyWith(volume: 1),
      full.copyWith(size: const Size(640, 360)),
      full.copyWith(clearError: true),
      full.copyWith(isFullscreen: false),
      full.copyWith(isZoomed: false),
      full.copyWith(clearQuality: true),
      full.copyWith(clearSubtitle: true),
      full.copyWith(clearSubtitleCue: true),
    ];
    for (final variant in variants) {
      expect(variant, isNot(full), reason: '$variant');
    }
  });

  test('toString cite le statut, le plein écran et le zoom', () {
    expect(full.toString(), contains('status: playing'));
    expect(full.toString(), contains('isFullscreen: true'));
    expect(full.toString(), contains('isZoomed: true'));
    expect(full.toString(), contains('quality: VideoQuality(720p)'));
  });
}

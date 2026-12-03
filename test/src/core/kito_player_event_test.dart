import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';

void main() {
  const second = Duration(seconds: 1);

  test('KitoPlayEvent indique la première lecture', () {
    const event = KitoPlayEvent(position: second, isFirstPlay: true);

    expect(event.position, second);
    expect(event.isFirstPlay, isTrue);
    expect(event.toString(), contains('isFirstPlay: true'));
  });

  test('KitoSeekEvent garde le départ et l’arrivée', () {
    const event = KitoSeekEvent(from: second, to: Duration(seconds: 9));

    expect(event.from, second);
    expect(event.to, const Duration(seconds: 9));
    expect(event.position, event.to);
    expect(event.toString(), contains('from: 0:00:01'));
  });

  test('KitoQualityChangeEvent garde l’ancienne et la nouvelle qualité', () {
    const hd = VideoQuality(label: '720p', url: 'https://x/720.m3u8');
    const event = KitoQualityChangeEvent(position: second, from: null, to: hd);

    expect(event.position, second);
    expect(event.from, isNull);
    expect(event.to, hd);
    expect(event.toString(), contains('to: VideoQuality(720p)'));
  });

  test('KitoCompletedEvent, KitoErrorEvent et KitoBufferingEvent', () {
    const error = KitoNetworkException('lost');
    const completed = KitoCompletedEvent(position: second);
    const failed = KitoErrorEvent(position: second, error: error);
    const buffering = KitoBufferingEvent(
      position: second,
      duration: Duration(milliseconds: 800),
    );

    expect(completed.position, second);
    expect(completed.toString(), contains('KitoCompletedEvent'));
    expect(failed.error, same(error));
    expect(failed.toString(), contains('lost'));
    expect(buffering.duration, const Duration(milliseconds: 800));
    expect(buffering.toString(), contains('duration: 0:00:00.800000'));
  });
}

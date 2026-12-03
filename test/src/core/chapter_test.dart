import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';

void main() {
  const chapters = [
    Chapter(title: 'Intro', start: Duration(seconds: 5)),
    Chapter(title: 'Forêt', start: Duration(seconds: 30)),
    Chapter(title: 'Fin', start: Duration(minutes: 2)),
  ];

  test('at donne le chapitre en cours, ou rien avant le premier', () {
    expect(Chapter.at(chapters, Duration.zero), isNull);
    expect(Chapter.at(chapters, const Duration(seconds: 5)), chapters[0]);
    expect(Chapter.at(chapters, const Duration(seconds: 29)), chapters[0]);
    expect(Chapter.at(chapters, const Duration(seconds: 30)), chapters[1]);
    expect(Chapter.at(chapters, const Duration(hours: 1)), chapters[2]);
    expect(Chapter.at(const [], const Duration(seconds: 30)), isNull);
  });

  test('== et hashCode comparent le titre et le début', () {
    const intro = Chapter(title: 'Intro', start: Duration(seconds: 5));

    expect(intro, chapters[0]);
    expect(intro.hashCode, chapters[0].hashCode);
    expect(intro, isNot(const Chapter(title: 'Intro', start: Duration.zero)));
    expect(
      intro,
      isNot(const Chapter(title: 'Début', start: Duration(seconds: 5))),
    );
    expect(intro.toString(), contains('Intro'));
  });

  test('VideoQuality compare son nom et son adresse', () {
    const hd = VideoQuality(label: '720p', url: 'https://example.com/720.m3u8');

    expect(
      hd,
      const VideoQuality(label: '720p', url: 'https://example.com/720.m3u8'),
    );
    expect(
      hd.hashCode,
      const VideoQuality(
        label: '720p',
        url: 'https://example.com/720.m3u8',
      ).hashCode,
    );
    expect(
      hd,
      isNot(
        const VideoQuality(label: 'HD', url: 'https://example.com/720.m3u8'),
      ),
    );
    expect(
      hd,
      isNot(const VideoQuality(label: '720p', url: 'https://example.com/hd')),
    );
    expect(hd.toString(), 'VideoQuality(720p)');
  });
}

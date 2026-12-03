import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';

SubtitleCue _cue(int from, int to, String text) => SubtitleCue(
  start: Duration(milliseconds: from),
  end: Duration(milliseconds: to),
  text: text,
);

void main() {
  group('parseSrt', () {
    test('lit les blocs numérotés, sur une ou plusieurs lignes', () {
      const srt = '''
1
00:00:01,000 --> 00:00:04,500
Bonjour.

2
00:00:05,250 --> 00:01:02,000
Deux lignes
de texte.
''';

      expect(SubtitleCue.parseSrt(srt), [
        _cue(1000, 4500, 'Bonjour.'),
        _cue(5250, 62000, 'Deux lignes\nde texte.'),
      ]);
    });

    test('retire les balises et décode les entités', () {
      const srt = r'''
1
00:00:01,000 --> 00:00:02,000
{\an8}<i>Il dit</i> &lt;bonjour&gt; &amp; s’en va.
''';

      expect(
        SubtitleCue.parseSrt(srt).single.text,
        'Il dit <bonjour> & s’en va.',
      );
    });

    test('accepte les fins de ligne Windows, un BOM et des heures', () {
      const srt = '﻿1\r\n01:02:03,004 --> 01:02:04,050\r\nTard.\r\n\r\n';

      expect(SubtitleCue.parseSrt(srt), [_cue(3723004, 3724050, 'Tard.')]);
    });

    test('ignore les blocs illisibles, vides ou à l’envers', () {
      const srt = '''
1
pas de temps ici

2
00:00:05,000 --> 00:00:04,000
À l’envers.

3
00:00:06,000 --> 00:00:07,000

4
00:00:08,000 --> 00:00:09,000
Gardé.
''';

      expect(SubtitleCue.parseSrt(srt), [_cue(8000, 9000, 'Gardé.')]);
    });

    test('trie par début, à début égal dans l’ordre du fichier', () {
      const srt = '''
1
00:00:05,000 --> 00:00:06,000
B

2
00:00:01,000 --> 00:00:02,000
A

3
00:00:05,000 --> 00:00:07,000
C
''';

      expect(SubtitleCue.parseSrt(srt).map((cue) => cue.text), ['A', 'B', 'C']);
    });
  });

  group('parseWebVtt', () {
    test('saute l’en-tête, les notes, les styles et les régions', () {
      const vtt = '''
WEBVTT - Épisode 1

NOTE ceci est un commentaire

STYLE
::cue { color: yellow }

REGION
id:bas

intro
00:01.000 --> 00:04.000 align:start line:90%
<v Roger>Salut</v> <c.yellow>toi</c>

00:00:05.000 --> 00:00:06.500
Sans identifiant.
''';

      expect(SubtitleCue.parseWebVtt(vtt), [
        _cue(1000, 4000, 'Salut toi'),
        _cue(5000, 6500, 'Sans identifiant.'),
      ]);
    });

    test('retire les horodatages internes et décode les espaces', () {
      const vtt = '''
WEBVTT

00:00.500 --> 00:02.000
Un<00:00:01.000> mot&nbsp;à la fois
''';

      expect(SubtitleCue.parseWebVtt(vtt).single.text, 'Un mot à la fois');
    });
  });

  test('parse reconnaît le format à l’en-tête WEBVTT', () {
    const vtt = 'WEBVTT\n\n00:01.000 --> 00:02.000\nVTT\n';
    const srt = '1\n00:00:01,000 --> 00:00:02,000\nSRT\n';

    expect(SubtitleCue.parse(vtt).single.text, 'VTT');
    expect(SubtitleCue.parse('﻿$vtt').single.text, 'VTT');
    expect(SubtitleCue.parse(srt).single.text, 'SRT');
    expect(SubtitleCue.parse(''), isEmpty);
  });

  group('at', () {
    final cues = [
      _cue(1000, 2000, 'un'),
      _cue(3000, 6000, 'deux'),
      _cue(5000, 7000, 'trois'),
    ];

    test('trouve le sous-titre affiché, ou rien entre deux', () {
      expect(SubtitleCue.at(cues, Duration.zero), isNull);
      expect(SubtitleCue.at(cues, const Duration(milliseconds: 1000)), cues[0]);
      expect(SubtitleCue.at(cues, const Duration(milliseconds: 1999)), cues[0]);
      expect(SubtitleCue.at(cues, const Duration(milliseconds: 2000)), isNull);
      expect(SubtitleCue.at(cues, const Duration(milliseconds: 6500)), cues[2]);
      expect(SubtitleCue.at(cues, const Duration(seconds: 8)), isNull);
      expect(SubtitleCue.at(const [], Duration.zero), isNull);
    });

    test('superpose deux sous-titres qui se chevauchent', () {
      expect(
        SubtitleCue.at(cues, const Duration(milliseconds: 5500)),
        _cue(5000, 6000, 'deux\ntrois'),
      );
    });
  });

  test('contains, ==, hashCode et toString', () {
    final cue = _cue(1000, 2000, 'un');

    expect(cue.contains(const Duration(milliseconds: 1500)), isTrue);
    expect(cue.contains(const Duration(milliseconds: 2000)), isFalse);
    expect(cue, _cue(1000, 2000, 'un'));
    expect(cue.hashCode, _cue(1000, 2000, 'un').hashCode);
    expect(cue, isNot(_cue(1000, 2001, 'un')));
    expect(cue, isNot(_cue(1001, 2000, 'un')));
    expect(cue, isNot(_cue(1000, 2000, 'deux')));
    expect(cue.toString(), contains('un'));
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';

// Construits à l'exécution : deux appels donnent deux instances distinctes,
// ce qui teste vraiment `==` et pas l'identité des constantes.
VideoSource _network(
  String url, {
  Map<String, String> headers = const <String, String>{},
  String? title,
  String? id,
}) => VideoSource.network(url, headers: headers, title: title, id: id);

VideoSource _file(String path, {String? id}) => VideoSource.file(path, id: id);

VideoSource _asset(String name, {String? package, String? id}) =>
    VideoSource.asset(name, package: package, id: id);

VideoSource _contentUri(String uri, {String? id}) =>
    VideoSource.contentUri(uri, id: id);

/// Un statut choisi avec le Storage Access Framework.
const _status =
    'content://com.android.externalstorage.documents/document/'
    'primary%3AWhatsApp%2FMedia%2F.Statuses%2Fstatus.mp4';

void main() {
  test('chaque constructeur crée le bon type de source', () {
    expect(_network('https://a.test/v.mp4'), isA<NetworkVideoSource>());
    expect(_file('/data/v.mp4'), isA<FileVideoSource>());
    expect(_asset('assets/v.mp4'), isA<AssetVideoSource>());
    expect(_contentUri(_status), isA<ContentUriVideoSource>());
  });

  test('garde les champs fournis', () {
    final source = _network(
      'https://a.test/v.m3u8',
      headers: const {'Authorization': 'Bearer t'},
      title: 'Épisode 1',
      id: 'ep1',
    ) as NetworkVideoSource;

    expect(source.url, 'https://a.test/v.m3u8');
    expect(source.headers, {'Authorization': 'Bearer t'});
    expect(source.title, 'Épisode 1');
    expect(source.id, 'ep1');
    expect(
      (_asset('a.mp4', package: 'demo') as AssetVideoSource).package,
      'demo',
    );
    expect((_file('/v.mp4') as FileVideoSource).path, '/v.mp4');
    expect((_contentUri(_status) as ContentUriVideoSource).uri, _status);
  });

  test('resumeKey vaut id, sinon l’emplacement de la vidéo', () {
    expect(_network('https://a.test/v.mp4').resumeKey, 'https://a.test/v.mp4');
    expect(_network('https://a.test/v.mp4', id: 'ep1').resumeKey, 'ep1');
    expect(_file('/data/v.mp4').resumeKey, '/data/v.mp4');
    expect(_file('/data/v.mp4', id: 'f').resumeKey, 'f');
    expect(_asset('assets/v.mp4').resumeKey, 'asset:assets/v.mp4');
    expect(
      _asset('assets/v.mp4', package: 'demo').resumeKey,
      'asset:demo/assets/v.mp4',
    );
    expect(_asset('assets/v.mp4', id: 'a').resumeKey, 'a');
    expect(_contentUri(_status).resumeKey, _status);
    expect(_contentUri(_status, id: 's').resumeKey, 's');
  });

  group('égalité', () {
    test('deux sources réseau identiques sont égales, en-têtes compris', () {
      final a = _network('https://a.test/v.mp4', headers: const {'A': '1'});
      final b = _network('https://a.test/v.mp4', headers: const {'A': '1'});

      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('chaque champ distingue deux sources réseau', () {
      final base = _network('https://a.test/v.mp4', title: 't', id: 'i');

      expect(
        _network('https://b.test/v.mp4', title: 't', id: 'i'),
        isNot(base),
      );
      expect(
        _network(
          'https://a.test/v.mp4',
          headers: const {'A': '1'},
          title: 't',
          id: 'i',
        ),
        isNot(base),
      );
      expect(
        _network('https://a.test/v.mp4', title: 'u', id: 'i'),
        isNot(base),
      );
      expect(
        _network('https://a.test/v.mp4', title: 't', id: 'j'),
        isNot(base),
      );
    });

    test('fichiers et assets se comparent par valeur', () {
      expect(_file('/v.mp4'), _file('/v.mp4'));
      expect(_file('/v.mp4').hashCode, _file('/v.mp4').hashCode);
      expect(_file('/v.mp4'), isNot(_file('/w.mp4')));
      expect(_file('/v.mp4', id: 'x'), isNot(_file('/v.mp4')));

      expect(_asset('a.mp4', package: 'p'), _asset('a.mp4', package: 'p'));
      expect(
        _asset('a.mp4', package: 'p').hashCode,
        _asset('a.mp4', package: 'p').hashCode,
      );
      expect(_asset('a.mp4', package: 'p'), isNot(_asset('a.mp4')));
      expect(_asset('a.mp4'), isNot(_asset('b.mp4')));
    });

    test('les URI de contenu se comparent par valeur', () {
      expect(_contentUri(_status), _contentUri(_status));
      expect(_contentUri(_status).hashCode, _contentUri(_status).hashCode);
      expect(_contentUri(_status), isNot(_contentUri('content://media/1')));
      expect(_contentUri(_status, id: 's'), isNot(_contentUri(_status)));
      expect(
        const VideoSource.contentUri(
          _status,
          subtitles: [SubtitleTrack.memory(label: 'fr', text: '')],
        ),
        isNot(_contentUri(_status)),
      );
    });

    test('des sources de types différents ne sont jamais égales', () {
      expect(_network('/v.mp4'), isNot(_file('/v.mp4')));
      expect(_file('v.mp4'), isNot(_asset('v.mp4')));
      expect(_contentUri(_status), isNot(_network(_status)));
      expect(_contentUri('/v.mp4'), isNot(_file('/v.mp4')));
    });

    test('qualités, sous-titres, chapitres et vignettes comptent aussi', () {
      VideoSource withExtras({
        String quality = '720p',
        String subtitle = 'Français',
        String chapter = 'Intro',
        int columns = 10,
      }) => VideoSource.network(
        'https://a.test/v.m3u8',
        qualities: [VideoQuality(label: quality, url: 'https://a.test/q')],
        subtitles: [SubtitleTrack.memory(label: subtitle, text: '')],
        chapters: [Chapter(title: chapter, start: Duration.zero)],
        thumbnails: ThumbnailSprite(
          url: 'https://a.test/s.jpg',
          columns: columns,
          interval: const Duration(seconds: 5),
        ),
      );

      expect(withExtras(), withExtras());
      expect(withExtras().hashCode, withExtras().hashCode);
      expect(withExtras(quality: '1080p'), isNot(withExtras()));
      expect(withExtras(subtitle: 'English'), isNot(withExtras()));
      expect(withExtras(chapter: 'Fin'), isNot(withExtras()));
      expect(withExtras(columns: 5), isNot(withExtras()));

      const subtitles = [SubtitleTrack.memory(label: 'fr', text: '')];
      expect(
        const VideoSource.file('/v.mp4', subtitles: subtitles),
        isNot(_file('/v.mp4')),
      );
      expect(
        const VideoSource.asset('a.mp4', subtitles: subtitles),
        isNot(_asset('a.mp4')),
      );
    });
  });

  test('sans précision, une source n’a ni qualités, ni sous-titres, ni '
      'chapitres, ni vignettes', () {
    for (final source in [
      _network('https://a.test/v.mp4'),
      _file('/v.mp4'),
      _asset('a.mp4'),
      _contentUri(_status),
    ]) {
      expect(source.qualities, isEmpty);
      expect(source.subtitles, isEmpty);
      expect(source.chapters, isEmpty);
      expect(source.thumbnails, isNull);
    }
  });

  test('toString décrit la source sans exposer les en-têtes', () {
    final network = _network(
      'https://a.test/v.mp4',
      headers: const {'Authorization': 'Bearer secret'},
    );

    expect(network.toString(), 'VideoSource.network(https://a.test/v.mp4)');
    expect(network.toString(), isNot(contains('secret')));
    expect(_file('/v.mp4').toString(), 'VideoSource.file(/v.mp4)');
    expect(_asset('a.mp4').toString(), 'VideoSource.asset(a.mp4)');
    expect(
      _asset('a.mp4', package: 'p').toString(),
      'VideoSource.asset(a.mp4, package: p)',
    );
  });

  test('toString d’une URI de contenu ne montre que sa forme : le fournisseur, '
      'pas le document', () {
    expect(
      _contentUri(_status).toString(),
      'VideoSource.contentUri(content://com.android.externalstorage.documents'
      '/...)',
    );
    expect(_contentUri(_status).toString(), isNot(contains('Statuses')));
    expect(
      _contentUri('/storage/emulated/0/status.mp4').toString(),
      'VideoSource.contentUri(...)',
    );
    expect(
      _contentUri('content:status.mp4').toString(),
      'VideoSource.contentUri(...)',
    );
  });
}

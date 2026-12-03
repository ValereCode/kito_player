@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:kito_player/src/subtitles/subtitle_loader.dart';

// De simples tests, sans testWidgets : le binding des tests de widgets
// remplacerait le client HTTP par un faux qui répond toujours 400.
void main() {
  test('télécharge une piste réseau, avec ses en-têtes, en UTF-8', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    String? authorization;
    server.listen((request) {
      authorization = request.headers.value(HttpHeaders.authorizationHeader);
      if (request.uri.path == '/fr.vtt') {
        request.response.add(utf8.encode('WEBVTT\n\nÉté'));
      } else {
        request.response.statusCode = HttpStatus.notFound;
      }
      unawaited(request.response.close());
    });
    final base = 'http://${server.address.host}:${server.port}';

    final text = await loadSubtitleText(
      SubtitleTrack.network(
        label: 'Français',
        url: '$base/fr.vtt',
        headers: const {'Authorization': 'Bearer x'},
      ),
    );

    expect(text, 'WEBVTT\n\nÉté');
    expect(authorization, 'Bearer x');
    await expectLater(
      loadSubtitleText(
        SubtitleTrack.network(label: 'Absent', url: '$base/absent.vtt'),
      ),
      throwsA(isA<HttpException>()),
    );
  });

  test('lit une piste fichier', () async {
    final directory = await Directory.systemTemp.createTemp('kito_player');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/en.srt')
      ..writeAsStringSync('1\n00:00:01,000 --> 00:00:02,000\nCafé\n');

    final text = await loadSubtitleText(
      SubtitleTrack.file(label: 'English', path: file.path),
    );

    expect(SubtitleCue.parse(text).single.text, 'Café');
    await expectLater(
      loadSubtitleText(
        SubtitleTrack.file(label: 'Absent', path: '${directory.path}/x.srt'),
      ),
      throwsA(isA<FileSystemException>()),
    );
  });

  test('une piste en mémoire rend son texte', () async {
    expect(
      await loadSubtitleText(
        const SubtitleTrack.memory(label: 'Mémoire', text: 'WEBVTT\n'),
      ),
      'WEBVTT\n',
    );
  });
}

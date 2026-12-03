import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kito_player/kito_player.dart';
import 'package:kito_player/src/subtitles/subtitle_loader.dart';

void main() {
  test('chaque constructeur crée le bon type de piste', () {
    expect(
      const SubtitleTrack.network(label: 'fr', url: 'https://x/fr.vtt'),
      isA<NetworkSubtitleTrack>(),
    );
    expect(
      const SubtitleTrack.asset(label: 'fr', name: 'assets/fr.vtt'),
      isA<AssetSubtitleTrack>(),
    );
    expect(
      const SubtitleTrack.file(label: 'fr', path: '/tmp/fr.vtt'),
      isA<FileSubtitleTrack>(),
    );
    expect(
      const SubtitleTrack.memory(label: 'fr', text: 'WEBVTT'),
      isA<MemorySubtitleTrack>(),
    );
  });

  test('== et hashCode tiennent compte de chaque champ', () {
    const network = SubtitleTrack.network(
      label: 'Français',
      language: 'fr',
      url: 'https://x/fr.vtt',
      headers: {'Authorization': 'Bearer x'},
    );
    const asset = SubtitleTrack.asset(
      label: 'Français',
      language: 'fr',
      name: 'assets/fr.vtt',
      package: 'demo',
    );
    const file = SubtitleTrack.file(
      label: 'Français',
      language: 'fr',
      path: '/tmp/fr.vtt',
    );
    const memory = SubtitleTrack.memory(
      label: 'Français',
      language: 'fr',
      text: 'WEBVTT',
    );
    // Construites à l'exécution : teste vraiment `==`, pas l'identité.
    String fr() => 'fr';
    expect(
      SubtitleTrack.network(
        label: 'Français',
        language: fr(),
        url: 'https://x/fr.vtt',
        headers: const {'Authorization': 'Bearer x'},
      ),
      network,
    );
    expect(
      SubtitleTrack.network(
        label: 'Français',
        language: fr(),
        url: 'https://x/fr.vtt',
        headers: const {'Authorization': 'Bearer x'},
      ).hashCode,
      network.hashCode,
    );
    expect(
      SubtitleTrack.asset(
        label: 'Français',
        language: fr(),
        name: 'assets/fr.vtt',
        package: 'demo',
      ).hashCode,
      asset.hashCode,
    );
    expect(
      SubtitleTrack.file(
        label: 'Français',
        language: fr(),
        path: '/tmp/fr.vtt',
      ).hashCode,
      file.hashCode,
    );
    expect(
      SubtitleTrack.memory(
        label: 'Français',
        language: fr(),
        text: 'WEBVTT',
      ).hashCode,
      memory.hashCode,
    );

    const variants = <(SubtitleTrack, SubtitleTrack)>[
      (
        network,
        SubtitleTrack.network(
          label: 'Français',
          url: 'https://x/fr.vtt',
          language: 'fr',
        ),
      ),
      (
        network,
        SubtitleTrack.network(
          label: 'French',
          url: 'https://x/fr.vtt',
          language: 'fr',
          headers: {'Authorization': 'Bearer x'},
        ),
      ),
      (
        asset,
        SubtitleTrack.asset(
          label: 'Français',
          language: 'fr',
          name: 'assets/fr.vtt',
        ),
      ),
      (
        asset,
        SubtitleTrack.asset(
          label: 'Français',
          language: 'fr',
          name: 'assets/en.vtt',
          package: 'demo',
        ),
      ),
      (
        file,
        SubtitleTrack.file(
          label: 'Français',
          language: 'en',
          path: '/tmp/fr.vtt',
        ),
      ),
      (
        file,
        SubtitleTrack.file(
          label: 'Français',
          language: 'fr',
          path: '/tmp/en.vtt',
        ),
      ),
      (
        memory,
        SubtitleTrack.memory(label: 'Français', language: 'fr', text: ''),
      ),
      (memory, SubtitleTrack.memory(label: 'Français', text: 'WEBVTT')),
      (network, memory),
    ];
    for (final (track, variant) in variants) {
      expect(variant, isNot(track), reason: '$variant');
    }
  });

  test('toString nomme la piste sans montrer les en-têtes', () {
    const network = SubtitleTrack.network(
      label: 'Français',
      url: 'https://x/fr.vtt',
      headers: {'Authorization': 'secret'},
    );

    expect(network.toString(), contains('https://x/fr.vtt'));
    expect(network.toString(), isNot(contains('secret')));
    expect(
      const SubtitleTrack.asset(label: 'a', name: 'assets/a.vtt').toString(),
      contains('assets/a.vtt'),
    );
    expect(
      const SubtitleTrack.file(label: 'f', path: '/tmp/f.srt').toString(),
      contains('/tmp/f.srt'),
    );
    expect(
      const SubtitleTrack.memory(label: 'Mémoire', text: '').toString(),
      contains('Mémoire'),
    );
  });

  testWidgets('une piste asset se lit dans le bundle, d’un package au besoin', (
    tester,
  ) async {
    final keys = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMessageHandler('flutter/assets', (message) async {
        keys.add(utf8.decode(message!.buffer.asUint8List()));
        return ByteData.sublistView(Uint8List.fromList(utf8.encode('WEBVTT')));
      });
    addTearDown(() => messenger.setMockMessageHandler('flutter/assets', null));

    expect(
      await loadSubtitleText(
        const SubtitleTrack.asset(label: 'a', name: 'assets/a.vtt'),
      ),
      'WEBVTT',
    );
    expect(
      await loadSubtitleText(
        const SubtitleTrack.asset(
          label: 'b',
          name: 'assets/b.vtt',
          package: 'demo',
        ),
      ),
      'WEBVTT',
    );
    expect(keys, ['assets/a.vtt', 'packages/demo/assets/b.vtt']);
  });
}

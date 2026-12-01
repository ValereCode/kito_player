# kito_player

`kito_player` est un package Flutter destiné à pub.dev : un lecteur vidéo dont les contrôles, les gestes et les animations atteignent le niveau de l'app YouTube mobile, en une ligne de code pour l'intégrateur (`KitoPlayer(source: VideoSource.network(url))`), beau par défaut et entièrement thémable. Le travail avance par jalons, chacun fermé par une porte de validation. La source de vérité est [`doc/SPEC.md`](doc/SPEC.md), avec les décisions figées de [`doc/adr/`](doc/adr/) : en cas d'écart avec ce fichier, la spec gagne.

## Règles et anti-patterns pour Claude Code

**Toujours**

- Lire cette spec et les ADR avant chaque jalon, et s'arrêter à la fin du jalon pour validation
- Passer par `PlayerEngine` : aucun import de `video_player` hors de `src/engine/`
- Exposer uniquement via `lib/kito_player.dart` ; tout le reste vit dans `src/`
- Libérer chaque `AnimationController`, `Timer`, `StreamSubscription` et le moteur dans `dispose()` ; un test vérifie l'absence de fuite après 20 cycles création/destruction
- Prendre chaque couleur, taille et durée dans `KitoPlayerTheme` ou `KitoPlayerConfig`
- Ajouter un écran à `example/` pour toute nouvelle fonctionnalité
- Mettre à jour `CHANGELOG.md` et la dartdoc dans le même commit que le code

**Jamais**

- Ajouter Riverpod, Bloc, Provider, GetX, freezed ou build\_runner aux dépendances du package
- Reconstruire tout le lecteur à chaque tick de position : seuls la barre et le temps écoutent la position (`ValueListenableBuilder` ciblés, `RepaintBoundary` sur la vidéo)
- Utiliser `setState` dans un widget qui reste monté après `dispose` du contrôleur
- Créer un nouveau moteur pour changer de qualité sans conserver position, vitesse et sous-titre
- Bloquer l'UI pendant l'initialisation ; tout chargement montre `loadingBuilder`
- Coder des chaînes en dur dans les widgets ; tout passe par `KitoPlayerStrings`
- Casser l'API publique dans une version mineure une fois la 1.0.0 publiée
- Laisser des `print` ; utiliser un logger interne désactivable via `KitoPlayerConfig.debugLogs`

## Commandes

| But | Commande |
| --- | --- |
| Formater | `dart format lib test example/lib example/test` |
| Analyser (racine et `example/`) | `flutter analyze` |
| Tester sans les goldens | `flutter test --exclude-tags golden` |
| Vérifier la publication | `dart pub publish --dry-run` |
| Lancer l'app d'exemple | `cd example && flutter run` |

Les tests golden portent le tag `golden` : leurs références sont générées et comparées sur la CI Linux, qui fait foi. En local, on les exclut.

On formate les dossiers de sources plutôt que `.` : sous Windows, `dart format .` échoue dès qu'un build Android a créé `example/build/`, dont certains chemins dépassent 260 caractères. La CI Linux, sur un dépôt fraîchement cloné, garde `dart format --set-exit-if-changed .`.

## Skills

- `flutter-package-gate` : à la fin de chaque jalon (porte de validation, rapport, puis arrêt).
- `flutter-widget-testing` : pour écrire ou corriger n'importe quel test.
- `kito-ui-standards` : avant tout travail dans `lib/src/ui/`.
- `pub-release` : pour préparer une publication sur pub.dev.

## Outillage

- Hook Claude Code (`.claude/settings.json`) : après chaque `Edit` ou `Write` d'un fichier `.dart`, le script `.claude/hooks/format_dart.dart` lance `dart format` sur ce fichier.
- CI (`.github/workflows/ci.yml`) : format, analyse, tests (goldens compris) et `dart pub publish --dry-run` à chaque push et pull request.

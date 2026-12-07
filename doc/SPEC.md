# Spec — Package Flutter lecteur vidéo (style YouTube)

Nov 21, 2026 · @SETODJI VALÈRE

## Vision et périmètre

La v1 est un lecteur vidéo Flutter publié sur pub.dev dont les contrôles, les gestes et les animations atteignent le niveau de l'app YouTube mobile, en une ligne de code pour l'intégrateur. Le flux vertical style TikTok est reporté à une v2, en package séparé.

**Promesse au développeur** : `KitoPlayer(source: VideoSource.network(url))` donne un lecteur complet, beau par défaut, et entièrement thémable.

**Inclus en v1**

- Lecture réseau (MP4, HLS), fichier local et asset ; sur Android, URI de contenu `content://` (ajout du 07/12/2026, pour les documents du Storage Access Framework)
- Overlay de contrôles style YouTube, auto-masqué, animé
- Gestes : double-tap ±10 s avec ondulation, appui long ×2, glisser vertical luminosité/volume, glisser horizontal pour chercher
- Barre de progression avec buffer, chapitres et vignettes d'aperçu (sprite ou callback)
- Menus en bottom sheet : qualité, vitesse, sous-titres
- Plein écran avec rotation, sortie par glissement vers le bas
- Vidéos verticales : plein écran portrait, actions latérales et texte façon Shorts (ajout du 06/12/2026, pour les apps de statuts)
- Sous-titres SRT/WebVTT stylables
- Reprise de position, écran « vidéo suivante » avec compte à rebours
- Lecture en boucle (`KitoPlayerConfig.loop`), sans fin de vidéo (ajout du 07/12/2026, pour les statuts et les clips courts)
- Thème complet + traductions FR/EN intégrées

**Exclu de la v1** (v1.x ou v2)

- Flux vertical, pool de lecteurs, préchargement (package `_feed` en v2)
- Cache disque, téléchargement hors ligne
- PiP et lecture en arrière-plan (v1.1)
- Chromecast/AirPlay, DRM, publicités IMA
- Web et desktop : compile, mais non testé ni annoncé en v1

**Plateformes cibles v1** : Android 7+ (API 24) et iOS 13+, les minimums actuels de video\_player.

## Nom et architecture

Nom retenu : **`kito_player`** (classe `KitoPlayer`, préfixe `Kito` pour toutes les classes publiques).

**Décisions figées**

1. **Moteur interchangeable.** Toute l'UI parle à une interface `PlayerEngine`, jamais à `video_player` directement. La v1 livre `VideoPlayerEngine` (ExoPlayer/AVPlayer, APK léger). Un `MediaKitEngine` pourra sortir plus tard dans un package séparé `kito_player_media_kit`, pour ne pas imposer libmpv à tous.
2. **Zéro dépendance de gestion d'état.** Pas de Riverpod, Bloc ni Provider dans le package. L'état est exposé via `ValueListenable<KitoPlayerValue>` et des `Stream`. Chaque app branche son propre Riverpod par-dessus.
3. **État immuable.** `KitoPlayerValue` est une classe immuable avec `copyWith` écrit à la main (pas de freezed, pour ne pas imposer build\_runner aux utilisateurs).
4. **Dépendances minimales.** Autorisées : `video_player`, `screen_brightness`, `volume_controller`, `wakelock_plus`. Toute autre dépendance doit être justifiée dans un ADR.
5. **UI composée de pièces publiques.** L'overlay par défaut est assemblé à partir de widgets exportés (`KitoSeekBar`, `KitoPlayButton`…) pour que l'intégrateur puisse recomposer sa propre UI.

**Arborescence**

```
kito_player/
├─ lib/
│  ├─ kito_player.dart          # exports publics uniquement
│  └─ src/
│     ├─ core/       # KitoPlayerController, KitoPlayerValue, VideoSource, erreurs
│     ├─ engine/     # PlayerEngine (abstrait) + VideoPlayerEngine
│     ├─ ui/
│     │  ├─ overlay/   # couche de contrôles, auto-masquage
│     │  ├─ gestures/  # double-tap, appui long, glissements
│     │  ├─ seek_bar/  # barre, chapitres, vignettes
│     │  ├─ menus/     # bottom sheets qualité/vitesse/sous-titres
│     │  └─ fullscreen/
│     ├─ subtitles/  # parseurs SRT/WebVTT + rendu
│     ├─ theme/      # KitoPlayerTheme, KitoIcons
│     └─ l10n/       # chaînes FR/EN
├─ example/          # app de démo couvrant chaque fonctionnalité
├─ test/
├─ doc/adr/
└─ CLAUDE.md
```

## API publique

L'API tient en quatre objets : `VideoSource`, `KitoPlayerController`, le widget `KitoPlayer` et `KitoPlayerTheme`. Usage minimal, puis usage complet :

```dart
// Minimal : le widget crée et libère son propre contrôleur
KitoPlayer(source: VideoSource.network('https://exemple.com/video.m3u8'));

// Complet : contrôleur géré par l'app
final controller = KitoPlayerController(
  source: VideoSource.network(
    url,
    headers: {'Authorization': 'Bearer …'},
    qualities: [
      VideoQuality(label: '1080p', url: url1080),
      VideoQuality(label: '480p', url: url480),
    ],
    subtitles: [
      SubtitleTrack.network(label: 'Français', language: 'fr', url: vttFr),
    ],
    chapters: [Chapter(title: 'Intro', start: Duration.zero)],
    thumbnails: ThumbnailSprite(url: spriteUrl, columns: 10, interval: Duration(seconds: 5)),
    title: 'Épisode 1',
  ),
  config: const KitoPlayerConfig(
    autoPlay: true,
    startAt: Duration(seconds: 42),
    seekStep: Duration(seconds: 10),
    speeds: [0.25, 0.5, 0.75, 1, 1.25, 1.5, 1.75, 2],
  ),
);

KitoPlayer(
  controller: controller,
  theme: KitoPlayerTheme.youtube(accent: Colors.red),
  onNext: () => loadNext(),
  topBarActions: [IconButton(icon: Icon(Icons.share), onPressed: share)],
);
```

**Contrôleur** (`KitoPlayerController`) : `play()`, `pause()`, `togglePlay()`, `seekTo()`, `seekBy()`, `setSpeed()`, `setQuality()`, `setSubtitle()`, `setVolume()`, `enterFullscreen()`, `exitFullscreen()`, `dispose()`. Changer de qualité conserve la position et l'état lecture/pause.

**État** (`KitoPlayerValue`) : `status` (idle, loading, ready, playing, paused, buffering, completed, error), `position`, `duration`, `buffered`, `speed`, `quality`, `subtitle`, `isFullscreen`, `error`.

**Événements** : `Stream<KitoPlayerEvent>` pour l'analytique (lecture lancée, seek, changement de qualité, fin, erreur, temps de buffering). Le package n'envoie rien lui-même.

**Points d'extension** : `controlsBuilder` remplace tout l'overlay ; `topBarActions` et `bottomBarActions` ajoutent des boutons ; `errorBuilder`, `loadingBuilder`, `endScreenBuilder` remplacent ces états ; `sideActions` (des `KitoSideAction`) et `sideInfo` ajoutent des actions à droite et un texte en bas à gauche d'une vidéo verticale ; `positionStore` (interface) permet la reprise de position avec le stockage de l'app.

## Fonctionnalités UI style YouTube

La différence avec chewie ou better\_player se joue sur les détails : timings, animations et retours visuels. Chaque comportement ci-dessous a une valeur par défaut et se règle dans `KitoPlayerConfig`.

| Zone | Comportement | Détail attendu |
| --- | --- | --- |
| Overlay | Tap simple = afficher/masquer | Fondu 200 ms ; auto-masquage après 3 s de lecture ; reste visible en pause |
| Overlay | Fond | Dégradé noir en haut et en bas (pas un voile uniforme), pour lire les icônes sans assombrir l'image |
| Centre | Lecture/pause | Icône animée (AnimatedIcon play\_pause), seule au centre comme dans l'app YouTube ; boutons ±10 s de part et d'autre sur option (`showSeekButtons`) |
| Gestes | Double-tap gauche/droite | Ondulation en demi-cercle côté tap, « −/+10 s » avec trois chevrons animés ; taps suivants cumulés (20 s, 30 s…) |
| Gestes | Appui long | Vitesse ×2 tant que le doigt reste posé, pastille « 2x ▶▶ » en haut, retour haptique |
| Gestes | Glisser vertical | Gauche = luminosité, droite = volume, jauge verticale translucide ; activé en plein écran seulement par défaut |
| Gestes | Glisser horizontal | Recherche avec aperçu : vignette + temps cible + delta (« +0:45 ») |
| Barre | Progression | Piste fine (3 px) qui s'épaissit au toucher (5 px) ; buffer en gris clair ; curseur rond qui grossit au drag |
| Barre | Chapitres | Piste segmentée avec espaces de 2 px ; titre du chapitre affiché pendant le drag |
| Barre | Vignettes | Bulle d'aperçu 16:9 au-dessus du doigt, bordée, avec horodatage ; source sprite ou `thumbnailBuilder` |
| Barre | Mode réduit | Overlay masqué = fine ligne de progression rouge au bas de la vidéo (activable) |
| Bas | Ligne de temps | `1:23 / 10:45`, « • Titre du chapitre › » cliquable, bouton plein écran à droite |
| Menus | Réglages | Bottom sheet arrondie : Qualité, Vitesse, Sous-titres, chacune avec sa valeur actuelle ; sous-menu en glissement latéral |
| Menus | Vitesse | Valeurs prédéfinies + curseur fin 0,25–2,0 au pas de 0,05 |
| Plein écran | Entrée/sortie | Rotation paysage auto selon le ratio, barres système masquées (immersive) ; sortie par glissement vers le bas ; entrée par glissement vers le haut |
| Plein écran | Zoom | Pincer pour passer de « ajuster » à « remplir », toast « Zoom pour remplir » |
| Plein écran | Vidéo verticale | Reste en portrait ; `sideActions` empilées à droite (icône au-dessus du libellé), `sideInfo` en bas à gauche ; visibles même quand l'overlay s'efface, effacées pendant le glisser sur la barre ; aussi dans tout lecteur plus haut que large |
| États | Chargement | Spinner fin centré ; pendant le buffering, l'icône lecture est remplacée par le spinner |
| États | Erreur | Message clair localisé + bouton « Réessayer » qui reprend à la dernière position |
| États | Fin | Bouton « Revoir » ; si `onNext` est fourni, carte « Suivant » avec compte à rebours circulaire de 5 s annulable |
| Sous-titres | Rendu | Texte blanc sur fond noir 75 %, coins arrondis, au-dessus de la barre quand l'overlay est visible |
| Système | Divers | Écran maintenu allumé pendant la lecture ; pause sur `AppLifecycleState.paused` ; accessibilité (labels Semantics sur chaque bouton) |

## Design system et thème

Un seul objet, `KitoPlayerTheme`, porte toute l'apparence. Il est récupérable via `KitoPlayerTheme.of(context)` et peut aussi s'enregistrer comme `ThemeExtension` dans le `ThemeData` de l'app.

**Presets fournis**

- `KitoPlayerTheme.youtube()` : accent rouge, icônes blanches arrondies, dégradés noirs (défaut)
- `KitoPlayerTheme.minimal()` : barre fine, icônes plus petites, pour les lecteurs intégrés dans des listes
- `KitoPlayerTheme.cinematic()` : glassmorphism (flou d'arrière-plan sur les menus), accent néon, pour coller à l'esthétique de tes apps

**Jetons personnalisables**

| Groupe | Jetons |
| --- | --- |
| Couleurs | `accent`, `iconColor`, `textColor`, `trackColor`, `bufferColor`, `scrimGradient`, `sheetBackground` |
| Dimensions | `iconSize`, `centerIconSize`, `trackHeight`, `trackHeightActive`, `thumbRadius`, `sheetRadius` |
| Typographie | `timeTextStyle`, `titleTextStyle`, `subtitleTextStyle` (chiffres tabulaires pour le temps, pour éviter que le texte tremble) |
| Animation | `fadeDuration` (200 ms), `autoHideDelay` (3 s), `curve` (`Curves.easeOutCubic`) |
| Icônes | `KitoIcons` : jeu complet remplaçable (play, pause, replay, avance, recul, plein écran, réglages, sous-titres) |

**Localisation** : FR et EN intégrés, langue détectée via `Localizations`. Toute chaîne se remplace via `KitoPlayerStrings`, et des contributions pub.dev pour d'autres langues sont acceptées.

**Règle de rendu** : aucune couleur ni dimension codée en dur dans les widgets ; tout passe par le thème.

## Jalons

Cinq jalons mènent à la 0.1.0 sur pub.dev. Claude Code s'arrête à chaque porte et attend ta validation avant de continuer.

| Jalon | Périmètre | Porte de validation |
| --- | --- | --- |
| J1 · Fondations | `KitoPlayerController`, `KitoPlayerValue` immuable, `VideoSource`, `PlayerEngine` + `VideoPlayerEngine`, `FakePlayerEngine` de test ; lecture réseau MP4/HLS, fichier et asset ; en-têtes HTTP ; erreurs typées ; `positionStore` pour la reprise ; flux `KitoPlayerEvent` ; widget `KitoPlayer` qui affiche la vidéo avec un overlay minimal temporaire | MP4 et HLS lus dans `example/` ; tests du contrôleur verts ; 20 cycles création/libération sans fuite ni timer en attente ; aucun import de `video_player` hors de `src/engine/` |
| J2 · Overlay et barre de progression | Overlay auto-masqué, dégradés, lecture/pause animée, ±10 s ; barre avec buffer et drag ; temps ; plein écran avec rotation et mode immersif ; ligne de progression fine | 20 cycles sans fuite mémoire ; aucun rebuild global par tick de position |
| J3 · Gestes | Double-tap cumulatif avec ondulation, appui long ×2, glissements luminosité/volume, recherche avec aperçu, pincer pour zoomer, sortie du plein écran par glissement | Tests de widgets des gestes ; gestes validés sur un vrai appareil |
| J4 · Menus et médias | Bottom sheets qualité, vitesse, sous-titres ; parseurs SRT/WebVTT et rendu ; chapitres ; vignettes (sprite ou builder) ; écran de fin avec carte Suivant | Changer de qualité conserve position, vitesse et sous-titre |
| J5 · Thème, l10n et publication 0.1.0 | 3 presets, `KitoPlayerTheme` complet, `KitoIcons`, FR/EN via `KitoPlayerStrings`, golden tests, dartdoc complète, README avec GIFs, CI | 160/160 pub points (dry-run) ; puis intégration dans une de tes apps |

Les gestes (J3) viennent après l'overlay parce qu'ils réutilisent ses animations et son auto-masquage. Le J5 ne démarre que si les quatre portes précédentes sont passées sur un vrai téléphone Android d'entrée de gamme, pas seulement sur l'émulateur.

## Qualité pub.dev

Objectif : 160/160 pub points dès la 0.1.0, et une première impression (README + GIF) qui donne envie d'essayer.

- **Analyse** : `very_good_analysis` ou `flutter_lints` strict, zéro warning, `dart format` appliqué
- **Documentation** : dartdoc sur 100 % de l'API publique, chaque classe exportée avec un exemple
- **README** : GIFs des gestes (double-tap, appui long, recherche avec vignette), tableau de fonctionnalités, installation Android/iOS, comparaison avec chewie et better\_player
- **Exemple** : l'app `example/` montre chaque fonctionnalité dans un écran dédié ; c'est aussi elle qui sert aux captures du README
- **Tests** : unitaires pour le contrôleur, l'état, les parseurs SRT/VTT et le calcul des vignettes (moteur simulé via `FakePlayerEngine`) ; tests de widgets pour les gestes et l'overlay ; tests golden pour les trois presets ; couverture visée ≥ 80 % hors moteur
- **CI** : GitHub Actions avec analyze, test et `dart pub publish --dry-run` à chaque PR
- **Versionnage** : SemVer strict ; versions 0.x tant que l'API bouge, 1.0.0 après usage réel dans deux de tes apps ; `CHANGELOG.md` tenu à chaque version
- **Publication** : publisher vérifié sur pub.dev (domaine à toi) pour inspirer confiance ; licence MIT ; `topics` dans le pubspec (video, video-player, youtube, player)

## Règles et anti-patterns pour Claude Code

Ce bloc va tel quel dans le `CLAUDE.md` du dépôt.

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

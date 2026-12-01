## Non publié

- J2 · Overlay et barre de progression :
  - Commandes par défaut `KitoControls` : dégradés noirs, auto-masquage après 3 s de lecture (jamais en pause ni avec un lecteur d'écran), toucher pour afficher ou masquer, ligne de progression fine quand elles sont masquées.
  - Pièces publiques pour recomposer son propre lecteur : `KitoPlayButton` (icône lecture/pause animée, spinner pendant l'attente, « Revoir » à la fin), `KitoSeekButton` (±10 s), `KitoSeekBar` (buffer, glisser avec seek au relâchement, curseur accessible), `KitoTimeLabel`, `KitoMiniProgressBar`, `KitoFullscreenButton`, `KitoLoadingIndicator` et `KitoErrorView`.
  - Plein écran : `enterFullscreen()`, `exitFullscreen()` et `toggleFullscreen()` sur le contrôleur, `KitoPlayerValue.isFullscreen` ; orientation selon le format de la vidéo, mode immersif, puis orientation et barres système restaurées (`KitoPlayerConfig.orientationsAfterFullscreen` et `systemUiModeAfterFullscreen`).
  - Écran maintenu allumé pendant la lecture (`KitoPlayerConfig.keepScreenOn`, via `wakelock_plus`).
  - `KitoPlayer` : `controlsBuilder`, `topBarActions`, `bottomBarActions` et `systemControls` (`KitoSystemControls`).
  - `KitoPlayerTheme` : jetons de la barre, du dégradé, des styles de texte, des durées et de la courbe ; `KitoPlayerConfig.seekStep` et `showMiniProgress`.
  - L'overlay minimal temporaire du J1 est retiré.
- J1 · Fondations du lecteur :
  - `KitoPlayerController`, état immuable `KitoPlayerValue` exposé en `ValueListenable`, et flux `KitoPlayerEvent` pour l'analytique (lecture, recherche, fin, erreur, temps de buffering).
  - `VideoSource` : réseau (MP4, HLS) avec en-têtes HTTP, fichier local et asset.
  - Moteur interchangeable `PlayerEngine`, avec `VideoPlayerEngine` basé sur `video_player`.
  - Erreurs typées : `KitoNetworkException`, `KitoSourceNotFoundException`, `KitoUnsupportedFormatException`, `KitoPlaybackException`, et `retry()` qui reprend à la dernière position.
  - Reprise de position via `KitoPositionStore`, avec `KitoMemoryPositionStore`.
  - Widget `KitoPlayer` avec un overlay minimal temporaire, `KitoVideoView`, et premières versions de `KitoPlayerTheme`, `KitoPlayerStrings` et `KitoPlayerScope`.
- Material passe par le package `material_ui` (ADR 0006) : Flutter 3.50 déprécie `package:flutter/material.dart`. `KitoPlayerTheme` s'enregistre donc dans le `ThemeData` de `material_ui` ; une app restée sur l'ancien Material lui passe son thème par `KitoPlayer(theme: …)`.

## 0.0.1

- Mise en place initiale du dépôt.

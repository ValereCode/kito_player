## Non publié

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

## Non publié

- J4 · Menus et médias :
  - `VideoSource` accepte des `qualities` (`VideoQuality`, réseau), des `subtitles` (`SubtitleTrack`), des `chapters` (`Chapter`) et des `thumbnails` (`ThumbnailSprite`).
  - Qualité : `setQuality()` et `KitoPlayerValue.quality`. Le changement garde la position, la vitesse, le volume, le sous-titre et l'état lecture/pause ; l'ancienne version reste affichée, en `buffering`, jusqu'à ce que la nouvelle soit prête, et reste en place si la nouvelle échoue. Événement `KitoQualityChangeEvent`.
  - Sous-titres : `SubtitleTrack.network`, `.asset`, `.file` et `.memory` ; parseurs SRT et WebVTT écrits dans le package (`SubtitleCue.parse`, balises retirées) ; `setSubtitle()`, `KitoPlayerValue.subtitle` et `subtitleCue` ; rendu `KitoSubtitleView`, au-dessus de la barre quand les commandes s'affichent. Une piste illisible s'éteint avec un `KitoErrorEvent` portant une `KitoSubtitleException`.
  - Menus maison, sans localisations Material (ADR 0006) : carte arrondie flottante, avec une poignée qui la ferme d'un glissement vers le bas.
    - `KitoSettingsButton` et `KitoSettingsSheet` : qualité « Auto (720p) », vitesse et sous-titres, en sous-menus qui glissent latéralement.
    - La vitesse suit le menu de YouTube : la vitesse en grand, un curseur fin de 0,25 à 2 au pas de 0,05 entre des boutons − et +, et les raccourcis de `KitoPlayerConfig.speeds` (0,25, 1, 1,25, 1,5 et 2 par défaut), « Normal » sous 1.
    - `KitoChaptersSheet`, `KitoSubtitleButton` (« CC »), et `KitoSheetRow`, `KitoSheetHeader` et `showKitoSheet` pour des menus au même style.
  - Chapitres : barre segmentée (`chapterGap`), `KitoChapterLabel` « • Titre › » à côté du temps, qui ouvre la liste.
  - Vignettes : `KitoThumbnail`, depuis un sprite (`ThumbnailSprite.tileAt`) ou `KitoPlayer.thumbnailBuilder`, dans la bulle au-dessus du doigt sur la barre (avec temps et chapitre, gardée dans les bords) et dans l'aperçu du glisser horizontal.
  - Fin de vidéo : `KitoPlayer.onNext` montre la carte `KitoUpNext`, compte à rebours circulaire de `KitoPlayerConfig.nextCountdown` (5 s) annulable ; `KitoPlayer.endScreenBuilder` remplace les commandes à la fin.
  - Thème : `sheetBackground`, `sheetBarrierColor`, `sheetControlColor`, `sheetRadius`, `sheetMaxWidth`, `sheetHandleSize`, `sheetTextStyle`, `sheetValueTextStyle`, `sheetHeadlineTextStyle`, `subtitleTextStyle`, `subtitleBackgroundColor`, `subtitlePadding`, `subtitleRadius`, `chapterGap`, `thumbnailWidth`, `thumbnailBorderColor`, `thumbnailBorderWidth` et `thumbnailRadius`. Textes des menus et de la carte dans `KitoPlayerStrings`.
  - Exemple : démos « Menus », « Sous-titres » et « Reprise et vidéo suivante », chapitres et vignettes dans « Barre de progression ».
- J3 · Gestes, par la nouvelle pièce publique `KitoGestureLayer`, placée sous les boutons de `KitoControls` :
  - Double-tap à gauche ou à droite : −/+ `seekStep`, cumulable (20 s, 30 s…) pendant `KitoPlayerConfig.doubleTapWindow` (600 ms), avec ondulation en demi-cercle, trois chevrons en cascade et « +10 s ». Un tap simple attend `kDoubleTapTimeout` pour ne jamais être confondu avec un double-tap.
  - Appui long pendant la lecture : vitesse `longPressSpeed` (×2) tant que le doigt reste posé, pastille « 2x » et retour haptique.
  - Glisser horizontal : recherche avec le temps cible et l'écart (« +0:45 »), sur `dragSeekRange` (90 s) pour toute la largeur ; le seek part au relâchement.
  - Glisser vertical sur le tiers gauche : luminosité, sur le tiers droit : volume, avec une jauge ; en plein écran seulement, sauf `volumeBrightnessInline`. La luminosité revient au réglage système en quittant le plein écran.
  - Glisser vers le haut : plein écran ; vers le bas en plein écran : la vidéo suit le doigt, puis sort ou revient selon `swipeFullscreenThreshold` (`swipeToToggleFullscreen`).
  - Pincer en plein écran : la vidéo remplit l'écran ou y tient entière, avec un toast ; `zoomToFill()` et `zoomToFit()` sur le contrôleur, `KitoPlayerValue.isZoomed`, remis à zéro en quittant le plein écran.
  - Les glissements démarrent au-delà de `dragStartDistance` (12 px) ; `enableGestures: false` ne garde que le tap.
  - `KitoSystemControls` gère aussi la luminosité, le volume (sans panneau système) et le retour haptique, et `KitoPlayerScope` le transmet aux pièces.
  - `KitoPlayerTheme` : `rippleColor`, `gaugeLength`, `gaugeThickness`, `gestureLabelStyle` et `toastDuration`. `KitoPlayerStrings` : `seekSeconds`, `speedValue`, `zoomToFill` et `zoomToFit`.
  - Le dégradé, le titre et le temps des commandes laissent passer les touchers vers les gestes.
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

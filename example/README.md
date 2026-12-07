# kito_player_example

Application de démonstration de [kito_player](../README.md). Chaque fonctionnalité du lecteur y a son écran ; celles qui ne sont pas encore écrites sont grisées et marquées « bientôt ».

## Démos disponibles

**Sources vidéo** : une vidéo par type de source. Chacune s'ouvre dans une page qui affiche le lecteur, son statut et ses derniers événements ; quitter puis rouvrir une vidéo la reprend là où on l'avait laissée.

| Exemple | Ce qu'il montre |
| --- | --- |
| MP4 en réseau | Lecture progressive d'un fichier MP4 |
| HLS en réseau | Flux adaptatif `.m3u8` |
| MP4 avec en-têtes HTTP | `VideoSource.network(url, headers: …)` |
| Asset de l'app | `VideoSource.asset('assets/butterfly.mp4')` |
| Fichier local | `VideoSource.file(chemin)`, avec l'asset copié dans le stockage de l'app |
| Erreur réseau | Une adresse injoignable : message localisé et bouton « Réessayer » |

**Plein écran** : rotation selon le format de la vidéo, sortie par le bouton ou le retour du téléphone, et un logo posé par-dessus le plein écran avec `fullscreenBuilder`. Une app restée sur `package:flutter/material.dart` y mettrait son propre `Scaffold`, pour que ses snack bars s'affichent en plein écran.

**Vidéos verticales** : un extrait 9:16 de *Big Buck Bunny*, avec les actions d'une app de statuts (Republier, Partager, Télécharger) et un texte d'auteur, façon Shorts. Le lecteur 16:9 de la page ne les montre pas ; le bouton « Plein écran » ouvre la vidéo en portrait avec elles, et « Visionneuse » l'ouvre dans un lecteur pleine page, sans plein écran, avec un second statut vers lequel balayer : chaque statut a son lecteur, tourne en boucle comme un Short (`loop: true`), et l'écran reste allumé pendant le passage de l'un à l'autre. Les gestes du lecteur y sont coupés (`enableGestures: false`) : ils captent sinon tout glissement sur la vidéo, et le balayage n'atteindrait plus la page. Chaque action répond par une snack bar, et « Télécharger » devient « Enregistré ».

## Prérequis

- Flutter 3.47.2 ou plus récent, canal stable.
- Android : un téléphone ou un émulateur sous Android 7.0 (API 24) ou plus récent, avec le débogage USB activé pour un vrai téléphone.
- iOS : un Mac avec Xcode. Le projet iOS de l'exemple cible iOS 15.0.

## Lancer l'exemple

Depuis la racine du dépôt :

```sh
cd example
flutter run
```

Avec plusieurs appareils branchés, `flutter devices` donne leurs identifiants, puis `flutter run -d <id>` choisit le bon.

Pour seulement construire l'APK de debug :

```sh
cd example
flutter build apk --debug
```

## Crédits des vidéos

- `assets/butterfly.mp4` et le MP4 en réseau : vidéo de l'exemple du package [video_player](https://pub.dev/packages/video_player), © The Flutter Authors, licence BSD-3-Clause.
- Flux HLS : *Big Buck Bunny*, © Blender Foundation, licence CC BY 3.0, servi par les flux de test publics de Mux.
- `assets/thumbnails/bbb_sprite.jpg` : vignettes extraites de *Big Buck Bunny*, une toutes les 10 s, même licence.
- `assets/bunny_vertical.mp4` : extrait de 12 s de *Big Buck Bunny*, recadré en 9:16, même licence.

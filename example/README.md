# kito_player_example

Application de démonstration de [kito_player](../README.md). Chaque fonctionnalité du lecteur y aura son écran ; pour l'instant, l'accueil liste les démos à venir.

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

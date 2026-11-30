# ADR 0004 — Dépendances minimales

- **Statut** : accepté, décision figée de la spec du 21/11/2026
- **Source** : `doc/SPEC.md`, « Nom et architecture », décision 4

## Contexte

Chaque dépendance d'un package pub.dev est imposée à toutes les apps qui l'utilisent : conflits de versions, poids, maintenance et risque d'abandon en amont.

## Décision

Dépendances autorisées : `video_player`, `screen_brightness`, `volume_controller`, `wakelock_plus`. Toute autre dépendance doit être justifiée dans un ADR.

## Conséquences

- Ce qui n'est pas couvert par ces quatre packages est écrit dans le package : parseurs SRT/WebVTT, calcul des vignettes, chaînes FR/EN, logger interne.
- Ajouter une dépendance commence par un nouvel ADR, avant toute modification du `pubspec.yaml`.
- La porte de chaque jalon vérifie la liste des dépendances.
- Les `dev_dependencies` ne sont pas transmises aux apps ; au J0, elles se limitent à `flutter_test` et `very_good_analysis`.

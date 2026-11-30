# ADR 0001 — Moteur interchangeable

- **Statut** : accepté, décision figée de la spec du 21/11/2026
- **Source** : `doc/SPEC.md`, « Nom et architecture », décision 1

## Contexte

Le lecteur doit pouvoir changer de moteur de lecture sans réécrire son interface. `video_player` (ExoPlayer sur Android, AVPlayer sur iOS) couvre la v1 avec un APK léger. Un moteur basé sur libmpv (`media_kit`) pourrait servir plus tard, mais il alourdit nettement l'application et ne doit pas être imposé à tous.

## Décision

Toute l'UI parle à une interface `PlayerEngine`, jamais à `video_player` directement. La v1 livre `VideoPlayerEngine`. Un `MediaKitEngine` pourra sortir plus tard dans un package séparé, `kito_player_media_kit`.

## Conséquences

- Aucun import de `video_player` hors de `lib/src/engine/` ; la porte de chaque jalon le vérifie.
- Les tests remplacent le moteur par un faux (`FakePlayerEngine`) : aucune vraie vidéo, aucun réseau.
- `PlayerEngine` reste un dénominateur commun : une capacité propre à un seul moteur doit être pensée pour l'interface, ou rester hors du package.
- Ajouter un moteur ne touche ni l'UI ni le contrôleur.

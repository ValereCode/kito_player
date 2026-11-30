# ADR 0002 — Zéro dépendance de gestion d'état

- **Statut** : accepté, décision figée de la spec du 21/11/2026
- **Source** : `doc/SPEC.md`, « Nom et architecture », décision 2

## Contexte

Chaque app intégratrice a déjà sa propre gestion d'état (Riverpod, Bloc, Provider…). Un package qui en impose une crée des conflits de versions et force un style d'architecture qui n'est pas le sien.

## Décision

Pas de Riverpod, Bloc ni Provider dans le package. L'état est exposé via `ValueListenable<KitoPlayerValue>` et des `Stream`. Chaque app branche sa propre gestion d'état par-dessus.

## Conséquences

- Le contrôleur repose uniquement sur les primitives de Flutter (`ValueListenable`, `Stream`).
- Les widgets du lecteur écoutent l'état avec des `ValueListenableBuilder` ciblés, ce qui sert aussi la performance.
- L'intégrateur enveloppe le contrôleur dans son propre outil (un provider Riverpod, un Cubit…) sans conflit de dépendances.
- Un peu plus de plomberie à écrire côté package.

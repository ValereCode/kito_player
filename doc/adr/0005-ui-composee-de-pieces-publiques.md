# ADR 0005 — UI composée de pièces publiques

- **Statut** : accepté, décision figée de la spec du 21/11/2026
- **Source** : `doc/SPEC.md`, « Nom et architecture », décision 5

## Contexte

Un intégrateur veut souvent garder le comportement du lecteur tout en changeant la disposition des contrôles. Avec un overlay monolithique, la seule option est de tout réécrire ou de forker le package.

## Décision

L'overlay par défaut est assemblé à partir de widgets exportés (`KitoSeekBar`, `KitoPlayButton`…), pour que l'intégrateur puisse recomposer sa propre UI.

## Conséquences

- Chaque pièce fait partie de l'API publique : dartdoc avec exemple, et stabilité soumise au SemVer.
- Chaque pièce fonctionne seule avec le contrôleur et le thème, sans dépendre de l'overlay par défaut.
- L'overlay par défaut n'utilise aucun raccourci privé que l'intégrateur ne pourrait pas reproduire.
- La surface d'API à documenter et à tester est plus grande.

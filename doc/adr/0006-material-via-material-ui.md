# ADR 0006 — Material via le package material_ui

- **Statut** : accepté le 01/12/2026
- **Source** : CI du J1 sous Flutter 3.50.1 ; complète l'ADR 0004 (dépendances minimales)

## Contexte

Flutter 3.50 déprécie `package:flutter/material.dart` : la bibliothèque Material vit désormais dans le package `material_ui`, maintenu par l'équipe Flutter dans `flutter/packages`. Chaque import de `material.dart` produit une info d'analyse, et `flutter analyze` échoue sur ces infos : 22 au J1, dans `lib/`, `test/` et `example/`. La CI et la porte de chaque jalon tombent donc, et pub.dev, qui analyse avec le Flutter stable le plus récent, compterait ces dépréciations à la publication.

`material_ui` n'est pas un alias : ses classes (`Theme`, `ThemeData`, `ThemeExtension`…) sont distinctes de celles de `package:flutter/material.dart`. Son `MaterialUiCompatibilityBridge`, lui-même déprécié, ne relie les deux que dans un sens : il permet à une app déjà migrée d'afficher des widgets restés sur l'ancien Material.

## Décision

Le package, ses tests et l'app d'exemple importent `package:material_ui/material_ui.dart` au lieu de `package:flutter/material.dart`. `material_ui` rejoint les dépendances autorisées par l'ADR 0004.

## Conséquences

- Une dépendance directe de plus, avec les siennes : `intl`, `cupertino_ui`, `flutter_localizations`, `collection`, `vector_math`, `material_color_utilities`.
- `KitoPlayerTheme` étend le `ThemeExtension` de `material_ui` : pour l'enregistrer dans son thème, une app utilise le `ThemeData` de `material_ui`. Une app restée sur `package:flutter/material.dart` passe son thème par `KitoPlayer(theme: …)` ou `KitoPlayerScope` ; le lecteur y fonctionne sans autre réglage.
- Les widgets Material qui exigent des localisations, comme les bottom sheets du J4, devront rester utilisables dans ces apps : à vérifier au J4.
- `material_ui` demande Flutter 3.47.0 ou plus, ce qui reste compatible avec la contrainte du package.

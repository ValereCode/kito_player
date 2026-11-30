# ADR 0003 — État immuable

- **Statut** : accepté, décision figée de la spec du 21/11/2026
- **Source** : `doc/SPEC.md`, « Nom et architecture », décision 3

## Contexte

L'état du lecteur change très souvent (position, buffer, statut) et circule entre plusieurs écouteurs. Un état immuable rend les comparaisons fiables et évite qu'un écouteur modifie ce que voit un autre. `freezed` générerait ce code, mais imposerait `build_runner` aux utilisateurs du package.

## Décision

`KitoPlayerValue` est une classe immuable avec un `copyWith` écrit à la main. Pas de `freezed`.

## Conséquences

- Aucune génération de code ni fichier généré dans le dépôt.
- `copyWith`, `==` et `hashCode` sont maintenus à la main : chaque nouveau champ doit y être ajouté, et des tests le vérifient.
- Les champs nullables demandent un soin particulier dans `copyWith`, par exemple pour effacer une erreur.

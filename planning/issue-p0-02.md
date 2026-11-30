## Contexte

Le parseur de durée actuel remplace successivement `PT`, `H`, `M` et `S`, ce qui produit des sorties incorrectes pour les formes ISO 8601 partielles, notamment `PT1H` et `PT1M`. Il mélange également le cas de durée nulle avec un état live.

## Travail réalisé

Introduire `::YouTubeLink::format::duration` pour gérer les durées YouTube entières `PT[nH][nM][nS]`. Le renderer produit `MM:SS` ou `HH:MM:SS` avec zéro-padding, retourne `N/A` pour une valeur invalide et conserve `::YouTubeLink::FCT:ISO8601:TO:DURATION` comme wrapper de compatibilité.

## Critères d’acceptation

- [x] `PT3M5S` produit `03:05`.
- [x] `PT1H` produit `01:00:00`.
- [x] `PT1M` produit `01:00`.
- [x] `PT1H2M3S` produit `01:02:03`.
- [x] `PT0S` produit `00:00`.
- [x] `PT5S` produit `00:05`.
- [x] Une valeur vide, `PT` ou non ISO produit `N/A` sans exception.
- [x] L’ancien nom de procédure reste compatible.

## Validation

```text
tclsh tests/p0-02-duration-regression.tcl
Total 8 Passed 8 Skipped 0 Failed 0
```

Le statut `live` n’est pas déduit de `PT0S`. Il devra être traité à partir des champs API dans un chantier de modèle de données distinct.

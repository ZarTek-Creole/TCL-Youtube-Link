## Résumé

Remplace le parseur fragile de durée ISO 8601 par `::YouTubeLink::format::duration`.

## Changements

- accepte les durées YouTube `PT[nH][nM][nS]` ;
- rend `MM:SS` ou `HH:MM:SS` avec zéro-padding ;
- retourne `N/A` pour les entrées invalides ;
- conserve l’ancien nom de procédure comme wrapper de compatibilité ;
- ne déduit pas l’état live de `PT0S` ;
- branche directement les handlers recherche et annonce de liens au nouveau parseur.

## Validation

- `tclsh tests/p0-02-duration-regression.tcl` : 8 passés, 0 échec ;
- `tclsh tests/p0-01-date-regression.tcl` : 4 passés, 0 échec ;
- `git diff --check` : OK.

## Revue complémentaire

La revue statique complète est disponible dans `planning/07-revue-complete-code-tcl.md`. Elle identifie notamment les prochains risques P0 liés au client HTTP/API, aux secrets, aux champs API optionnels, au renderer IRC et au nettoyage Eggdrop.

Cette PR ne ferme aucune issue GitHub historique. Les issues #4, #5, #8, #9, #11, #12, #14 et #18 restent gérées par leurs chantiers dédiés.

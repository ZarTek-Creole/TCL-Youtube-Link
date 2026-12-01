# Contribuer à TCL-Youtube-Link

## Prérequis

Le projet cible Eggdrop 1.9.x et Tcl 8.6+. Les tests sont hors réseau et ne nécessitent aucune clé API.

```bash
./tests/run.sh
```

## Modifications

Chaque changement doit être ciblé, documenté et accompagné d’un test de régression lorsque le comportement est testable. Les secrets et fichiers `Youtube-Link.conf` ne doivent jamais être ajoutés au dépôt.

Utiliser des commits atomiques avec un préfixe explicite : `fix`, `feat`, `test`, `refactor`, `docs`, `ci` ou `chore`.

## Pull requests

Une pull request doit décrire le problème, la solution, les tests exécutés, les risques connus et les étapes de migration éventuelles. La CI doit être verte. Les appels réseau YouTube réels et les clés personnelles ne sont pas autorisés dans la CI.

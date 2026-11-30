# Synthèse d’audit et plan d’action — TCL‑Youtube‑Link

**Dépôt audité :** `ZarTek-Creole/TCL-Youtube-Link` — branche `develop`  
**Date d’audit :** 28 août 2026  
**Périmètre :** code Tcl, documentation, tickets GitHub ouverts, gouvernance/CI, références IRC et contraintes YouTube.  
**Statut :** préparation uniquement. Aucun changement de code, commit, pull request, issue, label ou commentaire GitHub n’a été publié.

## Verdict

Le projet possède un noyau fonctionnel pertinent : il exploite l’API YouTube Data v3 officielle pour la recherche et les annonces de liens, avec namespace, flag de salon et throttling déjà présents.[1] Il faut toutefois traiter une séquence de **sept sujets P0** avant d’ajouter les features demandées : le chemin d’annonce de lien échoue sur un défaut de variable confirmé, le formatage de durée est incorrect pour plusieurs formes ISO 8601, et la couche HTTP/API doit devenir défensive.[2]

> La recommandation professionnelle est une **v3 structurée mais rétrocompatible côté IRC** : conserver `!yt`, `!youtube`, l’annonce de liens et le flag de salon, tout en refondant les frontières internes (configuration, API, données, formatage, sortie IRC et tests).

| État | Éléments |
|---|---|
| Confirmé par audit | Bug bloquant sur l’annonce de lien, parseur de durée défectueux, recherche sans `type=video`, JSON lu par indices, sorties IRC non limitées en octets, état de résultats global sans expiration. |
| À corriger P0 | Stabilisation, config hors code, client API, modèle vidéo, cache/anti-flood, tests et CI. |
| Features recommandées P1 | URLs modernes/Shorts, `!yt help`, templates sûrs avec styles IRC, URL de miniature. |
| Features à décision P2/P3 | Historique local opt-in et sélection aléatoire planifiée. |
| Feature refusée | Téléchargement/MP3 avec youtube-dl/yt-dlp : hors périmètre et incompatible avec les restrictions YouTube.[3] |

## Livrables préparés

| Fichier | Utilité | Lecture recommandée |
|---|---|---|
| `01-cahier-des-charges-v3.md` | Objectifs, périmètre, exigences fonctionnelles/non fonctionnelles, commandes, contraintes et critères d’acceptation. | En premier, pour valider le cadrage. |
| `02-architecture-et-qualite-v3.md` | Diagnostic détaillé, architecture, contrats de données, stratégie de test, risques et gouvernance. | Avant le premier développement. |
| `03-roadmap-et-backlog-v3.md` | 16 éléments de travail rédigés, jalons, dépendances, labels, traitement des 8 tickets ouverts et checklist de release. | Pour créer/mettre à jour le backlog après validation. |
| `05-registre-issues-ouvertes-et-cloture.md` | Tableau exhaustif des 8 issues ouvertes, chantiers liés, décisions, dépendances, conditions de fermeture et commentaires prêts à publier. | Pour piloter le triage, les PR et les clôtures. |
| `06-rapport-implementation-p0-01.md` | Correctif implémenté, tests exécutés, commit local et limites de validation. | Pour la revue technique du premier chantier. |
| `07-revue-complete-code-tcl.md` | Revue statique complète du script actuel, risques classés et prochains chantiers recommandés. | Pour prioriser P0-03 à P0-07. |
| `08-commandes-github-patchs-p0-02.md` | Patchs, procédure de PR et commandes de clôture conditionnelles, non exécutées. | Pour publier après revue. |
| `09-rapport-implementation-p0-02.md` | Résultat détaillé de P0-02, tests et décision de non-fermeture automatique. | Pour valider le second chantier. |

## Première séquence d’exécution recommandée

La première étape n’est pas un grand refactoring. Elle consiste à créer une branche dédiée pour P0-01, écrire le test de régression qui reproduit l’échec de lien puis corriger exclusivement le défaut de date. P0-02 traite ensuite les durées. Ces deux correctifs réduisent le risque avant que P0-03 ne déplace la configuration.

```bash
cd /chemin/vers/TCL-Youtube-Link
git switch develop
git pull --ff-only
git switch -c fix/p0-01-link-announcement

# Après création de la suite de tests prévue par P0-07 :
tclsh tests/run.tcl
```

| Ordre | Issue préparée | Résultat concret |
|---:|---|---|
| 1 | P0-01 | Les liens YouTube annoncent à nouveau titre/date sans erreur Tcl. |
| 2 | P0-02 | Les durées `PT1M`, `PT1H`, `PT1H2M3S` sont correctement affichées. |
| 3 | P0-03 | `Youtube-Link.conf` local + `.example` versionné, clé API non exposée. |
| 4 | P0-04 / P0-05 | API robuste, erreurs propres, `type=video`, modèle données stable. |
| 5 | P0-06 | Cache, anti-flood et résultats `!yt info` isolés par utilisateur/salon. |
| 6 | P0-07 / P1-01 | Tests, CI, documentation et règles de contribution. |
| 7 | P1 | Améliorations de l’expérience IRC, dont prévisualisation par miniature. |

## Décisions attendues du mainteneur avant implementation

| Sujet | Proposition | Décision attendue |
|---|---|---|
| Cible technique | Eggdrop 1.9.x et Tcl 8.6+, sans nouveaux packages ni binaire externe. | Valider. |
| Config API | `Youtube-Link.conf` ignoré, `Youtube-Link.conf.example` versionné ; démarrage bloqué si absent. | Valider. |
| Historique #11 | Historique local opt-in, sans PII IRC par défaut, rétention de 30 jours. | Valider / reporter / refuser. |
| Aléatoire #12 | Uniquement après historique, désactivé par défaut, timer annulé au rehash. | Valider / reporter / refuser. |
| Aperçu #18 | URL de miniature uniquement ; aucune promesse de lecteur dans IRC. | Valider. |
| youtube-dl #9 | Fermeture `declined` après commentaire expliquant la décision. | Valider. |
| Licence | Conserver GPL‑2.0 ou choisir une migration GPL‑3.0 ; aligner README/badge. | Choisir. |

## Références

[1]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/blob/develop/Youtube-Link.tcl "Script actuel TCL-Youtube-Link"
[2]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/blob/develop/Youtube-Link.tcl#L387-L410 "Annonce de lien et formatage de durée actuels"
[3]: https://developers.google.com/youtube/terms/developer-policies-guide "YouTube — Guide de conformité des politiques développeur"

# Registre consolidé des issues GitHub ouvertes et plan de clôture

**Dépôt :** `ZarTek-Creole/TCL-Youtube-Link`  
**État vérifié :** 28 août 2026 — **8 issues ouvertes**, aucune pull request ouverte  
**Statut :** plan de réalisation et de clôture ; aucune action GitHub n’a été exécutée  
**Auteur :** Manus AI

## 1. Réponse directe

**Oui : les huit issues ouvertes ont été vérifiées, lues et intégrées à la préparation.** Elles ne sont pas seulement citées : chacune est désormais rattachée à un chantier, une issue de backlog/PR de réalisation, une décision de produit et une condition de fermeture. Les issues ne seront **fermées qu’après** le merge testé de la pull request associée, sauf l’issue #9 qui est une demande explicitement exclue et nécessitera un commentaire de décision avant fermeture.

> **Principe de clôture :** aucune issue n’est fermée parce qu’elle est ancienne. Une fermeture signifie soit « comportement livré et vérifié », soit « décision explicite, documentée et approuvée de ne pas réaliser la demande ».

## 2. Vue d’ensemble des chantiers

| Chantier | Finalité | Issues GitHub historiques intégrées | Backlog de réalisation | État de préparation |
|---|---|---|---|---|
| A — Fiabilité et sécurité | Réparer les défauts, sortir le secret du code, rendre HTTP/API/IRC robuste. | #5, #14 | P0-01 à P0-08 | Prêt à démarrer. |
| B — Expérience IRC | Aide, templates sûrs, URL modernes, aperçu par miniature. | #4, #8, #18 | P1-02 à P1-05 | Dépend du chantier A. |
| C — Mémoire communautaire | Historique local minimal, puis recommandation aléatoire temporisée. | #11, #12 | P2-01, P3-01 | Décision du mainteneur requise. |
| D — Périmètre et gouvernance | Documenter les décisions, CI, licence, sécurité et contributions. | #9, plus documentation de tous les tickets | P0-07, P1-01, P1-06 | Prêt ; #9 attend validation de la décision. |

## 3. Registre de réalisation et de fermeture

| Issue ouverte | État vérifié | Décision | Chantier / réalisation | Dépendances | Condition de fermeture | Action GitHub à exécuter après validation |
|---:|---|---|---|---|---|---|
| [#4 — Balises couleurs conviviales][1] | Ouverte depuis 2021 ; demande de tokens de couleur simplifiés. | **Réaliser.** | B / P1-04 : templates whitelistés sans `subst`. | P0-03, P0-05, P0-07. | Tokens documentés, aucune évaluation Tcl, tests de rendu et longueur IRC verts. | Mettre à jour titre/labels, PR avec `Closes #4`, puis merge. |
| [#5 — Couleurs dans putloglev][2] | Ouverte ; commentaire historique indique une suppression, mais la version actuelle contient encore des codes IRC `\003` dans plusieurs diagnostics. | **Réaliser et fermer.** | A / **P0-08** : logs sans formatage IRC. | P0-04, P0-07. | Aucun caractère de contrôle IRC dans `putlog`/`putloglev`, test de journal inclus. | Mettre à jour titre/labels, PR avec `Closes #5`, puis merge. |
| [#8 — !help][3] | Ouverte depuis 2021 ; demande non détaillée. | **Réaliser.** | B / P1-03 : `!yt help`, `version`, `status` opérateur. | P0-03, P0-06, P0-07. | Help sans appel API, messages documentés, contrôle d’accès de status testé. | Ajouter labels, PR avec `Closes #8`, puis merge. |
| [#9 — youtube-dl][4] | Ouverte ; demande téléchargement de titre et exemple `exec youtube-dl`. | **Ne pas réaliser ; fermer par décision.** | D / décision de périmètre documentée. | Accord explicite du mainteneur. | Commentaire de décision publié, lien vers documentation, aucun code de téléchargement intégré. | Ajouter `status:declined`, commentaire préparé, fermer manuellement. |
| [#11 — DB title][5] | Ouverte ; demande une base d’URLs pour une playlist continue. | **Décision requise avant réalisation.** | C / P2-01 : historique local opt-in à rétention limitée. | Accord fonctionnel + P0-03/05/06/07. | Finalité, format, rétention et purge approuvés ; tests de persistance/corruption verts. | Ajouter `status:needs-decision`; après réalisation, PR avec `Closes #11`. |
| [#12 — son aléatoire depuis DB][6] | Ouverte ; explicitement liée à #11 et demande un timer X. | **Planifier après #11.** | C / P3-01 : `!yt random` et timer optionnel par salon. | #11 livré et validé. | Historique actif, timer non accumulable, anti-flood, activation opt-in et tests rehash verts. | Ajouter `status:blocked`; après réalisation, PR avec `Closes #12`. |
| [#14 — configuration séparée][7] | Ouverte ; spécifie `Youtube-Link.conf.example` et arrêt propre si config réelle absente. | **Réaliser prioritairement.** | A / P0-03 : config externe validée, réelle ignorée par Git. | P0-01. | Config exemple complète, config réelle ignorée, démarrage refusé sans config, clé jamais affichée. | Ajouter `prio:P0`, PR avec `Closes #14`, puis merge. |
| [#18 — aperçu YouTube][8] | Ouverte ; demande une prévisualisation et commentaire mainteneur sur limites IRC. | **Réaliser sous forme limitée.** | B / P1-05 : URL de miniature + métadonnées enrichies, configurable. | P0-05, P1-04. | URL miniature officielle si disponible, absence non fatale, documentation de la limite client IRC. | Ajouter labels, PR avec `Closes #18`, puis merge. |

## 4. Nouveau P0-08 — Finaliser l’issue #5

### Titre prêt à publier ou à substituer au titre existant

`fix(logging): supprimer les codes IRC des journaux Eggdrop`

| Champ | Valeur |
|---|---|
| Issue GitHub concernée | #5 existante — **ne pas créer de doublon**. |
| Labels | `prio:P0`, `type:bug`, `area:core`, `area:irc`, `status:ready`, `release:v3.0`. |
| Branche proposée | `fix/5-plain-eggdrop-logs`. |
| Dépendances | P0-04 afin de centraliser l’erreur API et les logs. |
| Pull request proposée | `fix(logging): remove IRC formatting control codes from Eggdrop logs`. |

**Contexte.** Le commentaire de l’issue indique que les couleurs ont été retirées historiquement, mais le script courant contient encore des séquences IRC dans des messages destinés à `putloglev` et `DEBUG`. Ces séquences ne doivent jamais être émises dans les logs/partyline ; elles sont réservées au renderer IRC canal.

**Travail.** Créer `log::info`, `log::debug`, `log::warn` et `log::error`. Les entrées les alimentent avec texte brut et contexte sanitizé. Toute chaîne affichée dans `putlog` ou `putloglev` est filtrée des caractères de contrôle IRC et ne contient ni URL avec clé API ni secret.

**Critères d’acceptation.** Les messages de prérequis, réseau, quota et erreurs API sont lisibles en texte brut ; une suite de tests inspecte les messages capturés ; aucune séquence `\002`, `\003`, `\017`, `\026`, CR, LF ou NUL ne survit dans les logs ; les couleurs d’annonce canal restent possibles via le module `format`.

## 5. Séquence de triage GitHub proposée

La séquence ci-dessous est préparée, mais elle implique des écritures sur GitHub. Elle ne sera exécutée qu’après votre confirmation explicite.

| Étape | Action proposée | Tickets touchés | Résultat attendu |
|---:|---|---|---|
| 1 | Créer les labels de priorité, type, domaine et statut. | Tous. | Backlog filtrable sans perdre les labels existants. |
| 2 | Mettre à jour les titres/descriptions minimales des issues #4, #5, #8, #11, #12, #14 et #18 avec le chantier associé. | 7 tickets. | Une issue historique pointe vers son livrable concret. |
| 3 | Marquer #11 `status:needs-decision` et #12 `status:blocked`. | #11, #12. | Pas de promesse de feature avant décision de finalité. |
| 4 | Ajouter commentaire de décision et fermer #9. | #9. | Demande traitée de façon transparente, sans code non conforme. |
| 5 | Développer les issues par jalon et ouvrir une PR par ticket/ensemble atomique. | #14, #5, #4, #8, #18. | Chaque PR porte un lien `Closes #n`. |
| 6 | Laisser GitHub fermer l’issue lors du merge vers `develop`, puis contrôler les tests et le changelog. | Toutes les issues réalisées. | Traçabilité de bout en bout. |

## 6. Textes de commentaires préparés

### #9 — Décision de fermeture proposée

> Merci pour la proposition. Après revue du périmètre v3, l’intégration de `youtube-dl`/`yt-dlp` et de l’extraction audio ne sera pas ajoutée au projet. TCL‑Youtube‑Link reste un script de recherche et d’affichage de métadonnées via l’API YouTube officielle. Cette décision évite l’exécution d’un binaire externe, la gestion de cookies sensibles et s’aligne sur les restrictions YouTube concernant le téléchargement hors YouTube Premium et la séparation audio/vidéo.[9]  
> 
> L’issue est donc fermée comme **hors périmètre**. Les améliorations de recherche, de cache, de formatage, d’aide et de miniature continuent dans la feuille de route v3.

### #11 — Demande de décision proposée

> La demande est intégrée au chantier « historique local » de la roadmap v3. Avant implémentation, il faut valider la finalité : **(A)** conserver localement et temporairement les vidéos partagées dans certains salons, ou **(B)** construire une véritable playlist communautaire.  
> 
> La proposition recommandée est l’option A, désactivée par défaut, sans hostmask ni historique de recherche, avec rétention limitée et commandes de purge. Dès validation de cette finalité, l’issue passe en réalisation.

### #12 — Dépendance proposée

> Cette fonctionnalité dépend d’abord de l’issue #11 : il faut un historique persistant, borné et validé avant de pouvoir sélectionner une vidéo aléatoire. L’issue est donc planifiée mais **bloquée** jusqu’à la livraison du chantier historique.  
> 
> La future implémentation sera désactivée par défaut, respectera le cooldown par salon et annulera proprement ses timers lors d’un rehash.

### Modèle de commentaire de livraison pour #4, #5, #8, #14 et #18

> Livré par la pull request #PR. La demande est couverte par les tests automatisés et la documentation v3.  
> 
> Validation effectuée : **[résumer ici les critères d’acceptation vérifiés]**. L’issue est fermée par le merge associé.

## 7. Conditions de fermeture contrôlées

Avant fermeture automatique/manuelle, le mainteneur contrôle les éléments suivants.

| Type de ticket | Conditions obligatoires |
|---|---|
| Bug (#5, #14) | Test de régression présent et vert ; PR relue ; CI verte ; comportement manuel validé sur Eggdrop ; changelog mis à jour. |
| Feature (#4, #8, #18) | Critères d’acceptation satisfaits ; configuration exemple/documentation mise à jour ; rétrocompatibilité commandée testée ; CI verte. |
| Feature différée (#11, #12) | Ne pas fermer : conserver avec `needs-decision` ou `blocked` jusqu’à décision/livraison. |
| Hors périmètre (#9) | Décision explicite du mainteneur, commentaire transparent, label `status:declined`; aucune PR de code nécessaire. |

## 8. Résultat pour la roadmap

Le backlog v3 passe de **15 à 16 éléments de travail préparés** : les quinze items initiaux plus **P0-08** dédié à la finition vérifiable de l’issue #5. Les huit issues GitHub existantes sont toutes couvertes par un chantier ; aucune n’est abandonnée ni dupliquée sans raison.

| Catégorie de traitement | Nombre d’issues GitHub ouvertes | Tickets |
|---|---:|---|
| Réalisation planifiée | 5 | #4, #5, #8, #14, #18. |
| Décision produit préalable | 1 | #11. |
| Bloquée par dépendance | 1 | #12. |
| Refus justifié, attente validation fermeture | 1 | #9. |
| **Total vérifié** | **8** | **#4, #5, #8, #9, #11, #12, #14, #18**. |

## Références

[1]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/issues/4 "Issue #4 — Balises couleurs"
[2]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/issues/5 "Issue #5 — Couleurs dans putloglev"
[3]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/issues/8 "Issue #8 — !help"
[4]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/issues/9 "Issue #9 — youtube-dl"
[5]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/issues/11 "Issue #11 — DB title"
[6]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/issues/12 "Issue #12 — Son aléatoire"
[7]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/issues/14 "Issue #14 — Configuration séparée"
[8]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/issues/18 "Issue #18 — Aperçu YouTube"
[9]: https://developers.google.com/youtube/terms/developer-policies-guide "Guide de conformité YouTube"

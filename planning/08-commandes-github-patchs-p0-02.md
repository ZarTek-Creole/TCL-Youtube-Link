# Patchs et commandes GitHub — P0-02

**Dépôt :** `ZarTek-Creole/TCL-Youtube-Link`  
**Branche locale :** `fix/p0-01-p0-02-youtube-metadata`  
**Commit P0-02 :** `068029e` — `fix: parse YouTube ISO 8601 durations`  
**Statut :** commandes préparées uniquement ; aucune commande distante d’écriture n’a été exécutée

## 1. Situation des issues

P0-02 est un élément du backlog v3 et **ne correspond actuellement à aucune issue GitHub historique**. Les huit issues ouvertes vérifiées précédemment sont #4, #5, #8, #9, #11, #12, #14 et #18. P0-02 ne doit donc fermer aucune de ces issues : #5 concerne les couleurs des logs et doit être traitée par P0-08 ; les autres ont leurs propres chantiers.

Pour conserver la traçabilité, deux options sont prévues : créer une nouvelle issue P0-02, ou ouvrir directement la PR avec une description qui référence le commit et les tests. La fermeture automatique n’est possible que si une issue P0-02 est créée puis mentionnée par `Closes #<numero>` dans la PR fusionnée vers `develop`.

## 2. Patchs générés

Les fichiers de patch remis avec ce document sont :

| Fichier | Contenu |
|---|---|
| `TCL-Youtube-Link-p0-02.patch` | Commit P0-02 seul, applicable après le commit P0-01. |
| `TCL-Youtube-Link-p0-01-p0-02-series.patch` | Série complète P0-01 + P0-02, applicable depuis `develop`. |

Les patchs contiennent uniquement `Youtube-Link.tcl` et les tests P0-01/P0-02. Les rapports de planification restent séparés et ne sont pas inclus dans le commit applicatif.

## 3. Vérifications locales avant publication

```bash
cd /chemin/vers/TCL-Youtube-Link
git switch fix/p0-01-p0-02-youtube-metadata
git log --oneline develop..HEAD

tclsh tests/p0-01-date-regression.tcl
tclsh tests/p0-02-duration-regression.tcl
git diff develop..HEAD --check
git status --short
```

Le résultat attendu est **4 tests P0-01 réussis**, **8 tests P0-02 réussis**, aucune erreur `git diff --check` et aucun changement applicatif non prévu.

## 4. Publication proposée — à exécuter après revue

Les commandes suivantes modifient GitHub. Elles sont données comme procédure, mais n’ont pas été exécutées.

### Option A — créer d’abord l’issue P0-02

```bash
cd /chemin/vers/TCL-Youtube-Link
git push -u origin fix/p0-01-p0-02-youtube-metadata

P002_ISSUE=$(gh issue create \
  --repo ZarTek-Creole/TCL-Youtube-Link \
  --title 'fix(format): gérer correctement les durées ISO 8601 et les lives' \
  --label 'bug' \
  --body-file planning/issue-p0-02.md \
  | sed -n 's#.*/issues/##p')

gh pr create \
  --repo ZarTek-Creole/TCL-Youtube-Link \
  --base develop \
  --head fix/p0-01-p0-02-youtube-metadata \
  --title 'fix(format): parse YouTube ISO 8601 durations' \
  --body "$(cat planning/pr-p0-02.md | sed "s/<P002_ISSUE>/${P002_ISSUE}/g")"
```

La création de l’issue et de la PR doit être contrôlée avant le merge. Le corps de PR doit contenir `Closes #${P002_ISSUE}` et reprendre les résultats de test réels.

### Option B — créer la PR sans nouvelle issue

```bash
cd /chemin/vers/TCL-Youtube-Link
git push -u origin fix/p0-01-p0-02-youtube-metadata

gh pr create \
  --repo ZarTek-Creole/TCL-Youtube-Link \
  --base develop \
  --head fix/p0-01-p0-02-youtube-metadata \
  --title 'fix(format): parse YouTube ISO 8601 durations' \
  --body-file planning/pr-p0-02-no-issue.md
```

Cette option ne ferme aucune issue. Elle convient si le mainteneur conserve P0-02 comme chantier interne de la roadmap.

## 5. Modèle d’issue P0-02

Le fichier `planning/issue-p0-02.md` doit contenir le titre, le contexte du parseur actuel, les huit critères de test et la référence au rapport de revue. Il doit préciser que `PT0S` devient `00:00` et ne signifie pas automatiquement `live`.

## 6. Modèle de PR P0-02

Le fichier `planning/pr-p0-02.md` doit contenir au minimum :

```markdown
## Résumé

Remplace le parseur fragile de durée ISO 8601 par `::YouTubeLink::format::duration`.

## Changements

- accepte `PT[nH][nM][nS]` ;
- rend `MM:SS` ou `HH:MM:SS` avec zéro-padding ;
- retourne `N/A` pour les entrées invalides ;
- conserve l’ancien nom de procédure comme wrapper de compatibilité ;
- ne déduit pas l’état live de `PT0S`.

## Validation

- `tclsh tests/p0-02-duration-regression.tcl` : 8 passés, 0 échec ;
- `tclsh tests/p0-01-date-regression.tcl` : 4 passés, 0 échec ;
- `git diff --check` : OK.

Closes #<P002_ISSUE>
```

Si aucune issue n’est créée, supprimer la ligne `Closes #<P002_ISSUE>` et conserver la référence au chantier P0-02 dans le corps de PR.

## 7. Commandes de fermeture des issues historiques — ne pas exécuter dans le cadre de P0-02

P0-02 ne ferme pas les issues historiques. À titre de rappel, les commandes de clôture préparées dans le registre général sont conditionnelles :

```bash
# Après merge uniquement : issues réalisées
for issue in 4 5 8 14 18; do
  gh issue view "$issue" --repo ZarTek-Creole/TCL-Youtube-Link
  # Fermer seulement après vérification de la PR associée.
done

# Décision explicite nécessaire avant la fermeture hors périmètre de #9
gh issue view 9 --repo ZarTek-Creole/TCL-Youtube-Link
# gh issue comment 9 --repo ZarTek-Creole/TCL-Youtube-Link --body-file planning/comment-issue-9.md
# gh issue close 9 --repo ZarTek-Creole/TCL-Youtube-Link --reason 'not planned'
```

Les deux dernières commandes sont volontairement commentées. Aucune issue ne doit être fermée automatiquement par une simple génération de patch.

## 8. Conditions de merge et de fermeture

| Contrôle | Obligatoire |
|---|---:|
| Tests P0-01 et P0-02 verts | Oui |
| Revue du diff `Youtube-Link.tcl` | Oui |
| Validation de compatibilité du wrapper historique | Oui |
| Test sous Eggdrop 1.9.x avec clé dédiée | Avant release recommandée |
| Issue P0-02 identifiée dans la PR | Oui si fermeture automatique souhaitée |
| Fermeture manuelle d’une issue historique par simple correspondance sémantique | Interdite |

## Références

[1]: https://cli.github.com/manual/gh_pr_create "GitHub CLI — gh pr create"
[2]: https://cli.github.com/manual/gh_issue_create "GitHub CLI — gh issue create"
[3]: https://docs.github.com/en/issues/tracking-your-work-with-issues/closing-issues-using-keywords "GitHub — fermeture d’issues par mots-clés"

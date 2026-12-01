# Feuille de route et backlog d’issues prêt à exécuter — v3

**Projet :** `ZarTek-Creole/TCL-Youtube-Link`  
**Statut :** backlog préparé — aucune issue créée, modifiée, fermée ou publiée  
**Auteur :** Manus AI  
**Date :** 28 août 2026

## 1. Ordre de réalisation

La v3 doit être livrée par jalons de valeur plutôt que par accumulation de fonctionnalités. Le premier objectif est de rétablir et fiabiliser le comportement de base ; les enrichissements visibles viennent ensuite. Cette séquence réduit le risque de réécrire plusieurs fois les mêmes chemins de données.

| Jalon | Objectif de sortie | Issues obligatoires | Condition de passage |
|---|---|---|---|
| M0 — Stabilisation | Annonce de lien réparée, aucune erreur Tcl connue sur les cas normaux. | P0-01, P0-02 | Harnais d’intégration vert avec vidéo VOD, live, indisponible et timeout. |
| M1 — Socle v3 | Configuration séparée, données normalisées, cache et sorties IRC robustes. | P0-03 à P0-06 | Le script se charge avec une config exemple adaptée et résiste aux fixtures d’erreur. |
| M2 — Qualité livrable | Tests automatisés, CI, documentation de migration et gouvernance minimale. | P0-07, P1-01 | Pull request de démonstration entièrement verte. |
| M3 — UX IRC | Aide, URL YouTube étendues, templates sûrs et aperçu par URL de miniature. | P1-02 à P1-05 | Compatibilité de commande `!yt` préservée et documentation à jour. |
| M4 — Mémoire communautaire | Historique local opt-in puis sélection aléatoire et planification. | P2-01, P3-01 | Évaluation de conformité, rétention et purge validées. |
| M5 — Release | Version `3.0.0`, changelog, notes de migration, smoke test réel. | P1-06 | Checklist release intégralement validée. |

> **Règle de réalisation :** une issue est prise dans l’ordre de son jalon et de ses dépendances. Aucune fonction de base de données, de minuteur récurrent ou de prévisualisation ne doit s’appuyer sur l’état global v2 actuel.

## 2. Taxonomie GitHub à créer avant publication

Le dépôt utilise aujourd’hui très peu de labels : seuls `enhancement` et `question` apparaissent sur une partie des tickets ouverts.[1] La taxonomie suivante rendra le backlog filtrable et permettra une lecture instantanée de l’état.

| Groupe | Labels à créer | Usage |
|---|---|---|
| Priorité | `prio:P0`, `prio:P1`, `prio:P2`, `prio:P3` | Blocage release, important, planifié, idée. |
| Type | `type:bug`, `type:feature`, `type:security`, `type:docs`, `type:maintenance`, `type:testing` | Nature du travail. |
| Domaine | `area:core`, `area:api`, `area:irc`, `area:config`, `area:format`, `area:history`, `area:ci`, `area:docs` | Sous-système impacté. |
| État | `status:ready`, `status:blocked`, `status:needs-decision`, `status:duplicate`, `status:declined` | Décision de triage et préparation. |
| Release | `release:v3.0`, `release:v3.1`, `release:future` | Jalon de livraison. |

Les tickets nouveaux proposés ci-dessous sont rédigés pour être publiés tels quels. Le mainteneur peut les créer manuellement ou utiliser ultérieurement un import contrôlé après relecture ; ils ne doivent pas être publiés automatiquement sans validation explicite.

## 3. Backlog de stabilisation — M0

### P0-01 — Corriger l’annonce des liens et le formatage de dates

| Champ | Valeur prête à publier |
|---|---|
| Titre | `fix(core): réparer l’annonce de lien et centraliser le formatage de date` |
| Labels | `prio:P0`, `type:bug`, `area:core`, `area:irc`, `status:ready`, `release:v3.0` |
| Dépendances | Aucune. |
| Référence | Défaut confirmé dans le chemin `IRC:Listen:Links`.[2] |

**Contexte.** Le script actuel crée `MUSIC_PUBLISH_iso8601`, puis tente d’évaluer `${MUSIC_PUBLISH}_iso8601`. Sur un lien vidéo valide, Tcl échoue avec `can't read "MUSIC_PUBLISH": no such variable` avant l’envoi IRC. La correction minimale doit être couverte par un test avant la refonte plus large.

**Travail demandé.** Corriger la référence de variable, extraire le formatage de date dans une fonction pure et ajouter des replis pour les champs de publication absents ou malformés. Toutes les annonces de liens doivent passer par ce chemin unique.

**Critères d’acceptation.** Une fixture VOD produit une annonce sans erreur Tcl ; une date RFC 3339 est rendue selon la locale configurée ; une date absente donne `N/A` ; une date non parseable ne casse ni handler ni Eggdrop ; les tests couvrent ces quatre cas.

### P0-02 — Remplacer le parseur de durée fragile par un formatage ISO 8601 correct

| Champ | Valeur prête à publier |
|---|---|
| Titre | `fix(format): gérer correctement les durées ISO 8601 et les lives` |
| Labels | `prio:P0`, `type:bug`, `area:format`, `area:api`, `status:ready`, `release:v3.0` |
| Dépendances | P0-01. |
| Référence | La fonction existante renvoie `1:s` pour `PT1H` et `PT1M` dans le harnais d’audit.[3] |

**Contexte.** Le remplacement de `PT`, `H`, `M`, `S` par substitutions successives ne respecte pas les formes ISO 8601 partielles et mélange le cas de streaming avec une durée VOD.

**Travail demandé.** Implémenter une procédure pure `format::duration` qui valide la forme attendue, extrait heures/minutes/secondes par capture nommée ou positions contrôlées, rend `MM:SS` ou `HH:MM:SS` avec zéro-padding et retourne `N/A` sur entrée invalide. L’état live doit être décidé depuis les champs API adéquats, non depuis une durée fantaisiste.

**Critères d’acceptation.** `PT3M5S` rend `03:05`, `PT1H` rend `01:00:00`, `PT1M` rend `01:00`, `PT1H2M3S` rend `01:02:03`, `PT0S` rend `00:00` et une valeur invalide rend `N/A`. Les états `live`, `upcoming` et VOD apparaissent distinctement dans des tests de modèle.

## 4. Backlog du socle v3 — M1

### P0-03 — Externaliser et valider la configuration utilisateur

| Champ | Valeur prête à publier |
|---|---|
| Titre | `feat(config): séparer la configuration utilisateur et protéger la clé API` |
| Labels | `prio:P0`, `type:security`, `area:config`, `area:docs`, `status:ready`, `release:v3.0` |
| Dépendances | P0-01. |
| Reprend | Issue existante [#14][4]. |

**Contexte.** La clé API et les paramètres utilisateur sont actuellement mêlés au code, tandis que l’issue #14 demande déjà un `Youtube-Link.conf.example` et un refus de démarrer en son absence. Les politiques YouTube proscrivent l’incorporation de credentials dans les projets open source.[5]

**Travail demandé.** Introduire `Youtube-Link.conf.example`, chercher `Youtube-Link.conf` relativement au script, valider toutes les options avant bind et ajouter `Youtube-Link.conf` au `.gitignore`. La migration v2 doit être documentée et la clé ne doit jamais figurer dans un log, une URL de diagnostic ou une fixture.

**Critères d’acceptation.** Le script s’arrête proprement et sans bind si le fichier réel manque ; l’exemple est complet et chargeable après copie ; la clé placeholder est refusée ; un entier hors borne et un template invalide sont refusés avec un journal explicite ; `git check-ignore Youtube-Link.conf` réussit.

### P0-04 — Fiabiliser le client HTTP/API, les erreurs et la gestion TLS

| Champ | Valeur prête à publier |
|---|---|
| Titre | `refactor(api): centraliser HTTP, erreurs YouTube et nettoyage des requêtes` |
| Labels | `prio:P0`, `type:bug`, `area:api`, `area:core`, `status:ready`, `release:v3.0` |
| Dépendances | P0-03. |
| Référence | Le client actuel ne retourne pas d’échec normalisé et ne nettoie le token que sur succès.[6] |

**Contexte.** Le code actuel mélange construction d’URL, transport, désérialisation et traitement métier. Il journalise une erreur de connexion mais laisse les appelants manipuler un résultat potentiellement vide.

**Travail demandé.** Créer une couche `http::request` qui configure TLS une fois, applique le timeout, lit le code HTTP, capture les exceptions et nettoie systématiquement le token. Créer `api::request` pour convertir JSON/erreurs vers un dictionnaire contractuel, en masquant `key=` dans les logs.

**Critères d’acceptation.** Les fixtures timeout, HTTP 400, 403 quota, 404, 429, 500, JSON invalide et réponse `error` API produisent un résultat contrôlé ; aucun `dict get` sur donnée absente ; aucune clé API n’apparaît dans les sorties de test ; tous les tokens simulés sont libérés.

### P0-05 — Normaliser le modèle vidéo et optimiser les requêtes API

| Champ | Valeur prête à publier |
|---|---|
| Titre | `refactor(api): utiliser type=video et un modèle de métadonnées défensif` |
| Labels | `prio:P0`, `type:bug`, `area:api`, `area:core`, `status:ready`, `release:v3.0` |
| Dépendances | P0-04. |
| Référence | `search.list` retourne par défaut vidéos, chaînes et playlists ; `type=video` est nécessaire au contrat actuel.[7] |

**Contexte.** La recherche v2 ne fixe pas `type=video`, ajoute un résultat au `maxResults` demandé et lit les réponses par index. Ces choix rendent la recherche sensible aux items incomplets et entraînent une requête de détail par résultat riche.

**Travail demandé.** Ajouter `type=video`, borner `maxResults` à la politique v3, convertir chaque réponse dans le modèle interne documenté et regrouper les IDs pour un enrichissement unique `videos.list`. Les champs facultatifs sont lus avec repli et la vidéo absente est une catégorie contrôlée.

**Critères d’acceptation.** La requête de recherche contient `type=video` ; aucun résultat channel/playlist ne peut atteindre le renderer ; les détails de N résultats utilisent une requête groupée ; les champs `title`, `channel`, `duration`, `views`, `thumbnail`, `state` ont une valeur sûre ; une liste `items` vide donne un message cohérent.

### P0-06 — Ajouter cache borné, anti-flood déterministe et état de recherche isolé

| Champ | Valeur prête à publier |
|---|---|
| Titre | `feat(core): isoler l’état utilisateur et ajouter cache TTL anti-abus` |
| Labels | `prio:P0`, `type:feature`, `area:core`, `area:api`, `area:irc`, `status:ready`, `release:v3.0` |
| Dépendances | P0-05. |
| Référence | La v2 conserve `YTDB` global et applique un throttle uniquement par clés simples.[8] |

**Contexte.** `!yt info <n>` peut lire la dernière numérotation globale au lieu de celle du demandeur et l’état n’est pas purgé. Un projet de référence récent utilise un cache par vidéo et une limite par canal ; le concept est pertinent, mais la v3 l’implémente sans binaire externe.[9]

**Travail demandé.** Ajouter cache TTL à capacité bornée, contexte de recherche par `{chan nick requestId}`, limitation configurable par utilisateur/salon/ID/requête, purge sur timer et unload. Un refus de throttle doit être silencieux ou journalisé debug selon config, sans appel API.

**Critères d’acceptation.** Deux utilisateurs dans deux salons ne peuvent pas consulter les résultats l’un de l’autre ; les résultats expirés renvoient une aide ; une URL repostée dans le TTL ne crée pas de nouvel appel API ; l’état reste borné après tests de charge simulés ; tous les timers sont annulés à l’unload.

### P0-08 — Supprimer définitivement les codes IRC des logs Eggdrop

| Champ | Valeur prête à publier |
|---|---|
| Titre | `fix(logging): supprimer les codes IRC des journaux Eggdrop` |
| Labels | `prio:P0`, `type:bug`, `area:core`, `area:irc`, `status:ready`, `release:v3.0` |
| Dépendances | P0-04, P0-07. |
| Reprend | Issue existante [#5][6]. |

**Contexte.** L’issue #5 signale à juste titre que les couleurs IRC n’ont pas d’utilité dans `putloglev`. Bien qu’un commentaire historique annonce leur retrait, le script actuel contient encore des séquences de couleur ou de style dans plusieurs diagnostics. Le chantier doit être réalisé et testé, pas fermé sur la seule base du commentaire historique.

**Travail demandé.** Centraliser les diagnostics dans des procédures de journalisation texte brut, supprimer les codes IRC des prérequis, erreurs réseau/API et niveaux debug, puis filtrer systématiquement les caractères de contrôle avant `putlog` ou `putloglev`. Les styles IRC restent autorisés exclusivement dans les annonces destinées aux salons.

**Critères d’acceptation.** Les tests capturent les messages de log et vérifient l’absence de `\002`, `\003`, `\017`, `\026`, CR, LF et NUL ; les erreurs restent actionnables sans URL avec clé API ; les annonces canaux conservent le comportement de style configuré ; l’issue #5 n’est fermée qu’au merge de la pull request associée.

## 5. Backlog qualité et gouvernance — M2

### P0-07 — Introduire tests Tcl, fixtures et CI GitHub Actions

| Champ | Valeur prête à publier |
|---|---|
| Titre | `test(ci): couvrir le noyau Tcl et exécuter les contrôles sur chaque pull request` |
| Labels | `prio:P0`, `type:testing`, `area:ci`, `area:core`, `status:ready`, `release:v3.0` |
| Dépendances | P0-01 à P0-06. |
| Référence | Le dépôt ne possède actuellement aucun workflow.[10] |

**Contexte.** Les fonctions de parsing, formatage, cache et rendu sont testables sans Eggdrop réel. L’API YouTube ne doit pas être contactée par CI, pour éviter dépendance réseau, consommation de quota et exposition de secrets.

**Travail demandé.** Créer une arborescence `tests/` avec `tcltest`, doubles Eggdrop/HTTP, fixtures JSON et un workflow GitHub Actions sur push et pull request. Ajouter des contrôles de présence du fichier de config exemple et de non-commit de config réelle.

**Critères d’acceptation.** La commande de test est documentée et reproductible localement ; la CI exécute tests unitaires/contrat sans clé API ; les bugs P0-01/P0-02 deviennent des régressions couvertes ; un échec retourne un code non nul ; la branche develop reste sans secrets en clair.

### P1-01 — Assainir licence, README, contribution et publication

| Champ | Valeur prête à publier |
|---|---|
| Titre | `docs(governance): aligner la licence, documenter la contribution et la migration v3` |
| Labels | `prio:P1`, `type:docs`, `area:docs`, `status:ready`, `release:v3.0` |
| Dépendances | P0-03, P0-07. |
| Référence | README badge CC BY contre `LICENSE` GPL‑2.0 ; pas de `CONTRIBUTING.md` ni `SECURITY.md`.[11] |

**Contexte.** Les contributeurs ont besoin d’un contrat clair. Le badge CC BY de la page README est incohérent avec le fichier de licence GPL‑2.0 reconnu par GitHub.

**Travail demandé.** Décider et documenter la licence du code, corriger le badge/notice, créer `CONTRIBUTING.md`, `SECURITY.md`, `CHANGELOG.md`, un modèle d’issue et le guide de migration v2→v3. Le README présente les prérequis v3, l’installation, les commandes, le dépannage et les limites YouTube.

**Critères d’acceptation.** Une seule licence est présentée de manière cohérente ; le README ne recommande plus une version de runtime hors cible v3 ; un contributeur peut lancer les tests et soumettre une PR avec la documentation ; la migration de config est exécutable pas à pas.

## 6. Backlog expérience IRC — M3

### P1-02 — Étendre et tester l’extraction des URL YouTube

| Champ | Valeur prête à publier |
|---|---|
| Titre | `feat(url): reconnaître les formats YouTube modernes et canonicaliser les IDs` |
| Labels | `prio:P1`, `type:feature`, `area:irc`, `area:core`, `status:ready`, `release:v3.1` |
| Dépendances | P0-05, P0-07. |

**Contexte.** La regexp v2 cible principalement `watch?v=` et `youtu.be`. Les formats `/shorts/`, `/embed/`, le domaine mobile et les paramètres désordonnés restent à couvrir.

**Travail demandé.** Remplacer la regexp globale par une extraction pure validée par hôte, chemin et query. Canonicaliser uniquement l’identifiant et construire ensuite l’URL courte sûre. Documenter explicitement les formats acceptés/rejetés.

**Critères d’acceptation.** La matrice du cahier des charges est couverte ; `notyoutube.com` est rejeté ; un ID de longueur différente est rejeté ; les URLs avec tracking sont acceptées sans conserver les paramètres ; aucune capture ne déborde sur la ponctuation IRC.

### P1-03 — Ajouter une aide contextualisée et un statut opérateur

| Champ | Valeur prête à publier |
|---|---|
| Titre | `feat(irc): ajouter !yt help, !yt version et !yt status` |
| Labels | `prio:P1`, `type:feature`, `area:irc`, `area:docs`, `status:ready`, `release:v3.1` |
| Dépendances | P0-03, P0-06, P0-07. |
| Reprend | Issue existante [#8][12]. |

**Contexte.** Une aide publique courte réduit les usages erronés et rend la configuration accessible. `status` doit être réservé à un flag opérateur configuré et ne jamais révéler la clé API.

**Travail demandé.** Ajouter les sous-commandes et les messages localisables ; définir le mode canal ou notice ; exposer pour `status` uniquement version, cache, backoff quota et dernier type d’erreur.

**Critères d’acceptation.** `!yt help` ne fait aucun appel API ; les commandes renvoient un usage cohérent sur mauvais argument ; `status` est refusé à un utilisateur sans flag ; aucune information secrète ne peut apparaître dans les sorties.

### P1-04 — Créer des templates et styles IRC sûrs et conviviaux

| Champ | Valeur prête à publier |
|---|---|
| Titre | `feat(format): proposer des tokens de métadonnées et styles IRC sans subst` |
| Labels | `prio:P1`, `type:feature`, `area:format`, `area:config`, `status:ready`, `release:v3.1` |
| Dépendances | P0-03, P0-05, P0-07. |
| Reprend | Issue existante [#4][13]. |

**Contexte.** L’issue #4 demande des balises plus simples que les codes IRC bruts. La v2 applique actuellement `subst`, ce qui exécute des substitutions Tcl dans un template de configuration.[14]

**Travail demandé.** Ajouter les tokens `{title}`, `{channel}`, `{duration}`, `{views}`, `{published}`, `{url}`, `{thumbnail}`, `{state}` et les styles `{bold}`, `{reset}`, `{c:NN}` via une whitelist. Prévoir un template v2 de migration compatible sur le résultat affiché, puis documenter la syntaxe v3.

**Critères d’acceptation.** Les valeurs sont correctement remplacées ; une balise inconnue reste lisible ou déclenche une validation config ; les crochets, dollars et substitutions de commande ne sont jamais évalués ; les sorties restent sous le budget IRC.

### P1-05 — Proposer une prévisualisation textuelle et l’URL de miniature

| Champ | Valeur prête à publier |
|---|---|
| Titre | `feat(preview): exposer une miniature HTTPS et les métadonnées enrichies` |
| Labels | `prio:P1`, `type:feature`, `area:api`, `area:irc`, `area:format`, `status:ready`, `release:v3.1` |
| Dépendances | P0-05, P1-04. |
| Reprend | Issue existante [#18][15]. |

**Contexte.** L’IRC ne fournit pas de lecteur d’image/vidéo universel. L’implémentation utile et honnête consiste à transmettre, si activée, l’URL HTTPS de la miniature renvoyée par YouTube ; le client IRC décidera s’il affiche un aperçu. La miniature YouTube ne doit pas être modifiée.[16]

**Travail demandé.** Ajouter `thumbnail` au modèle interne et la commande `!yt thumb <n>` ou un token de template, tous deux désactivables. Définir une sélection déterministe `high`, puis `medium`, puis `default` ; supprimer la sortie si elle dépasse le budget IRC.

**Critères d’acceptation.** Une vidéo avec miniatures fournit une URL valide ; une vidéo sans miniatures n’échoue pas ; l’option par défaut n’ajoute aucun bruit ; la documentation ne promet pas la lecture intégrée dans IRC.

### P1-06 — Définir la checklist de release v3.0.0

| Champ | Valeur prête à publier |
|---|---|
| Titre | `release: préparer et valider la publication 3.0.0` |
| Labels | `prio:P1`, `type:maintenance`, `area:docs`, `area:ci`, `status:blocked`, `release:v3.0` |
| Dépendances | Tous les P0 et P1-01. |

**Contexte.** La release doit être traçable, testée et facile à installer. La version v3 est une rupture structurelle due au changement de configuration et de runtime ciblé.

**Travail demandé.** Préparer changelog, notes de migration, matrice de tests manuels, tag de release et archive d’exemple de configuration. Vérifier les docs générées si elles sont conservées, ainsi que l’alignement version script/README/changelog.

**Critères d’acceptation.** Checklist complète cochée ; CI verte ; smoke test Eggdrop réel documenté ; aucun fichier de configuration réel ni secret dans l’archive ; notes de migration accessibles depuis la release.

## 7. Backlog historique communautaire — M4

### P2-01 — Concevoir un historique local opt-in avec rétention et purge

| Champ | Valeur prête à publier |
|---|---|
| Titre | `feat(history): enregistrer facultativement les vidéos des salons autorisés` |
| Labels | `prio:P2`, `type:feature`, `area:history`, `area:config`, `status:needs-decision`, `release:future` |
| Dépendances | P0-03, P0-05, P0-06, P0-07. |
| Reprend | Issue existante [#11][17]. |

**Décision requise avant démarrage.** Valider la finalité exacte : simple liste locale de vidéos récemment partagées ou fonctionnalité de playlist communautaire. La première option est recommandée ; elle reste opt-in, limitée dans le temps et ne stocke ni hostmask ni recherche utilisateur par défaut.

**Travail demandé après décision.** Spécifier le fichier de persistance, la clé ID vidéo, la rétention, la capacité, les commandes de purge et les salons concernés. Implémenter écriture atomique, récupération d’erreur, désactivation totale et tests de corruption de fichier.

**Critères d’acceptation.** L’historique est désactivé par défaut ; la rétention supprime les entrées âgées ; la purge administrateur fonctionne ; les données sont minimales et documentées ; une corruption ne bloque pas le bot.

### P3-01 — Proposer une vidéo aléatoire et planification optionnelle

| Champ | Valeur prête à publier |
|---|---|
| Titre | `feat(history): proposer une sélection aléatoire avec planification par salon` |
| Labels | `prio:P3`, `type:feature`, `area:history`, `area:irc`, `status:blocked`, `release:future` |
| Dépendances | P2-01. |
| Reprend | Issue existante [#12][18]. |

**Contexte.** Cette feature dépend strictement d’un historique fiable. Elle ne doit pas tourner par défaut ni publier si aucun utilisateur n’est actif ou si la fenêtre anti-flood du salon est atteinte.

**Travail demandé.** Ajouter `!yt random` et, seulement après validation, un minuteur configurable par salon. Le minuteur utilise une commande Tcl sous forme de liste, est annulé explicitement à l’unload, respecte cooldown/cache et évite les répétitions récentes.

**Critères d’acceptation.** La sélection est déterministe sous graine de test ; aucune annonce si historique vide ; aucun doublon dans la fenêtre configurée ; le rehash n’accumule pas de timers ; une option unique désactive commandes et minuteries.

## 8. Traitement des issues ouvertes existantes

| Issue | Décision proposée | Action GitHub après validation | Justification |
|---:|---|---|---|
| #4 — Balises couleurs | Acceptée, remplacée par P1-04. | Ajouter commentaire de liaison, labels, puis fermer lors du merge. | Besoin pertinent, approche `subst` à remplacer. |
| #5 — Couleurs dans putloglev | À réaliser et vérifier via P0-08. | Mettre à jour titre/labels, lier la PR P0-08 puis fermer au merge. | Le commentaire historique annonce un retrait, mais l’audit du script courant relève encore des séquences IRC dans les diagnostics. |
| #8 — `!help` | Acceptée, remplacée par P1-03. | Lier et fermer lors du merge. | Fonction UX simple, sans appel API. |
| #9 — `youtube-dl` | Refusée / hors périmètre. | Commentaire de décision et fermeture `status:declined`. | Le téléchargement/offline et l’extraction audio sont contraires aux politiques YouTube.[19] |
| #11 — Base de titres | À décider, incarnée par P2-01. | Ajouter `status:needs-decision`; ne pas implémenter avant accord. | Risque données/conformité ; besoin encore imprécis. |
| #12 — Son aléatoire | Planifiée après #11, incarnée par P3-01. | Marquer bloquée par P2-01. | Dépendance fonctionnelle et timers à maîtriser. |
| #14 — Configuration séparée | Acceptée, remplacée par P0-03. | Lier puis fermer au merge. | Besoin clair et prioritaire de sécurité/maintenance. |
| #18 — Aperçu vidéo | Acceptée sous forme limitée, P1-05. | Lier et fermer au merge. | URL de miniature faisable ; lecteur intégral IRC non universel. |

## 9. Cadence de réalisation recommandée

| Sprint | Charge indicative | Résultat démontrable | Risque principal |
|---|---:|---|---|
| S1 | 3–5 jours | P0-01 et P0-02, tests de caractérisation. | Découverte d’autres défauts lors de la séparation API. |
| S2 | 5–7 jours | P0-03 à P0-06, config v3 et noyau robuste. | Compatibilité de rehash/flags Eggdrop. |
| S3 | 3–5 jours | P0-07 et P1-01, CI/documentation prête. | Ajustements des doubles Eggdrop. |
| S4 | 4–6 jours | P1-02 à P1-05, UX IRC v3.1 candidate. | Limite IRC avec titres longs et templates. |
| S5 | 2–3 jours | P1-06, v3.0.0 release candidate. | Smoke test réel et migration utilisateurs. |
| Post-release | À décider | P2-01 puis P3-01. | Gouvernance des données et maintenance récurrente. |

Ces durées représentent une estimation de charge de développement, test et documentation pour un mainteneur expérimenté, non un engagement de calendrier. Elles excluent les temps de revue communautaire et de décision sur les fonctionnalités P2/P3.

## 10. Comptage consolidé du backlog

Le backlog contient **16 éléments de travail** : huit chantiers P0, six chantiers P1, un P2 et un P3. L’élément P0-08 est rattaché à l’issue GitHub #5 existante et ne crée donc aucun doublon de ticket.

| Niveau | Éléments | Nombre |
|---|---|---:|
| P0 | P0-01 à P0-08 | 8 |
| P1 | P1-01 à P1-06 | 6 |
| P2 | P2-01 | 1 |
| P3 | P3-01 | 1 |
| **Total** |  | **16** |

## 11. Checklist de démarrage de la première issue

Avant d’ouvrir P0-01, créer une branche `fix/p0-01-link-announcement`, exécuter le harnais de régression et capturer la sortie actuelle. La correction doit être accompagnée de son test qui échoue avant correction et passe après correction. La pull request décrit l’impact fonctionnel, ne comprend pas de refonte opportuniste et cible `develop`.

Le premier merge ne doit corriger que le bug de date et poser le test associé. La refonte de durée et du client API sont ensuite réalisées dans des PR distinctes, ce qui rend les bisect et retours arrière possibles. Tous les tickets historiques ne sont modifiés qu’après la PR liée et la validation du mainteneur.

## Références

[1]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/issues "Issues ouvertes TCL-Youtube-Link"
[2]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/blob/develop/Youtube-Link.tcl#L387-L395 "Chemin d’annonce de lien actuel"
[3]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/blob/develop/Youtube-Link.tcl#L398-L410 "Formatage de durée actuel"
[4]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/issues/14 "Issue #14"
[5]: https://developers.google.com/youtube/terms/developer-policies#accessing-youtube-api-services "Politiques YouTube — credentials"
[6]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/blob/develop/Youtube-Link.tcl#L248-L267 "Client HTTP v2"
[7]: https://developers.google.com/youtube/v3/docs/search/list "YouTube Data API — search.list"
[8]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/blob/develop/Youtube-Link.tcl#L225-L239 "État de throttle v2"
[9]: https://github.com/duckrpg/youtubetitle-yt-dlp/blob/main/youtube-dlp.tcl "Référence cache et flood control"
[10]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/actions "Automatisation GitHub actuelle"
[11]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/blob/develop/LICENSE "Licence GPL-2.0 du dépôt"
[12]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/issues/8 "Issue #8"
[13]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/issues/4 "Issue #4"
[14]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/blob/develop/Youtube-Link.tcl#L344 "Rendu v2 par subst"
[15]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/issues/18 "Issue #18"
[16]: https://developers.google.com/youtube/terms/developer-policies-guide "Guide YouTube — respect des métadonnées et miniatures"
[17]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/issues/11 "Issue #11"
[18]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/issues/12 "Issue #12"
[19]: https://developers.google.com/youtube/terms/developer-policies-guide "Guide YouTube — interdiction de téléchargement/extraction audio"

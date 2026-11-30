# Architecture cible, diagnostic et stratégie qualité — v3

**Projet :** `ZarTek-Creole/TCL-Youtube-Link`  
**Statut :** proposition de conception — aucun changement de production effectué  
**Auteur :** Manus AI  
**Date :** 28 août 2026

## 1. Synthèse exécutive

L’audit du dépôt confirme qu’il s’agit d’un script compact de **414 lignes** organisé dans un namespace unique, avec deux parcours principaux : recherche publique `!yt`/`!youtube` et écoute de liens.[1] Cette base est saine dans son intention — API officielle, namespace, configuration de throttling, channel flag et déchargement — mais sa robustesse est insuffisante pour une publication v3 : un bug bloquant sur le chemin de lien est reproductible, les réponses API sont traitées comme des listes positionnelles, la configuration contient le point d’extension de la clé API et le pipeline qualité est absent.

La recommandation est une **refonte interne contrôlée**, sans dépendance externe et sans casser l’interface IRC de base. Le changement majeur est structurel, non cosmétique : séparer configuration/état, convertir les données JSON dans un modèle stable, isoler I/O HTTP et rendre l’annonce à partir de templates sûrs. Le projet reste un module de métadonnées, conforme à la fonction d’origine et aux restrictions YouTube.[2]

## 2. Diagnostic vérifié

Le tableau distingue les défauts vus directement dans le code de ceux reproduits par un harnais Tcl isolé. Les éléments « confirmés » doivent être traités avant toute feature fonctionnelle.

| Gravité | Constat | Preuve | Effet en production | Remédiation v3 |
|---|---|---|---|---|
| Critique | La date d’annonce de lien référence `${MUSIC_PUBLISH}_iso8601` au lieu de la variable créée `MUSIC_PUBLISH_iso8601`. | Lecture de `Youtube-Link.tcl`, lignes 387–390 ; reproduction par harnais : `can't read "MUSIC_PUBLISH"`. [3] | Toute annonce de lien valide échoue avant `puthelp`. | Référencer la bonne variable puis centraliser le formatage de date dans `format::date`. |
| Élevée | Le parseur de durée transforme `PT1H` et `PT1M` en `1:s`. | Reproduction isolée des sorties actuelles. [4] | Durées erronées pour vidéos sans secondes, live/VOD spécifiques. | Parser ISO 8601 par regexp nommée puis `format` avec zéro-padding ; gérer live séparément. |
| Élevée | `search.list` n’utilise pas `type=video`, alors que les données sont lues comme si chaque item portait `id(videoId)`. | URL construite à la ligne 294 ; comportement documenté de `search.list`.[5] | Chaînes/playlists peuvent produire un item sans vidéo et des résultats incohérents. | Ajouter `type=video`, ignorer défensivement les items sans `videoId`. |
| Élevée | Les réponses JSON sont parcourues par indices de listes (`lindex ... 1 1`, etc.). | Lignes 311–317 et 385–394.[6] | Régression silencieuse si la structure varie, champs absents difficiles à traiter. | Utiliser uniquement des dictionnaires et des garde-fous `dict exists`. |
| Élevée | Une erreur de transport n’est pas propagée de manière structurée ; les tokens HTTP ne sont nettoyés que dans un seul chemin. | `API:GetInfo`, lignes 248–267.[7] | Exceptions secondaires, absence de diagnostic complet, ressources mal gérées. | Enveloppe `try/finally` ou procédure de cleanup unique ; codes d’erreur normalisés. |
| Moyenne | Le template est évalué via `subst`. | Lignes 344 et 395.[8] | Une configuration contenant `[commande]` peut déclencher une substitution Tcl ; comportement imprévisible et surface de risque évitable. | Moteur de tokens whitelisté fondé sur `string map`. |
| Moyenne | La clé API est configurée dans le fichier applicatif et le fichier de configuration réel n’est pas ignoré. | Lignes 62–67 et `.gitignore` actuel.[9] | Risque de commit de secret lors de la séparation future ; maintenance moins sûre. | `Youtube-Link.conf` local, example versionné et règle `.gitignore`. |
| Moyenne | Les sorties ne calculent pas leur longueur en octets. | Tous les `puthelp` ; absence de couche de rendu.[10] | Rejet ou troncature lorsque le titre/chaîne est long ; IRC limite une ligne complète à 512 octets.[11] | `irc::sendChannel` impose un budget dynamique et tronque UTF‑8 correctement. |
| Moyenne | La liste `YTDB` est globale, numérotée uniquement et non expirée. | Lignes 44, 281–285 et 315.[12] | Collision entre utilisateurs/salons et mémoire croissante. | Stockage par `{chan nick requestId}` avec TTL et cleanup. |
| Faible | Le README annonce Eggdrop 1.6.20/Tcl 8.5 tandis que l’orientation v3 doit être 1.9/8.6. | README, prérequis ; décision de cible v3.[13] | Documentation obsolète et tests trop ambigus. | Baseline v3 explicite, matrice de compatibilité et migration. |
| Faible | Badge README CC BY 4.0 alors que le fichier `LICENSE` et GitHub déclarent GPL‑2.0. | README lignes 2–5 ; `LICENSE`.[14] | Ambiguïté de licence pour les contributions et distributions. | Choisir une licence de code, corriger badge/notice et documenter la décision. |

> **Conclusion opérationnelle :** ne pas implémenter les issues #4, #8, #11, #12 ou #18 avant correction du chemin d’annonce, du client API et de la sortie IRC. Autrement, chaque nouvelle fonction répliquerait la dette actuelle.

## 3. Architecture modulaire proposée

La v3 reste livrable dans un seul `Youtube-Link.tcl` afin de conserver l’installation simple d’Eggdrop. Les sections internes sont néanmoins séparées par responsabilités et n’accèdent à l’état partagé qu’au travers de procédures dédiées.

```mermaid
flowchart LR
    I[IRC pub/pubm] --> H[irc::handleCommand / handleLink]
    H --> U[url::extractVideoId]
    H --> P[api::search / api::videos]
    P --> C[cache::get / put]
    P --> X[http::request]
    X --> Y[YouTube Data API v3]
    P --> M[model::fromApi]
    M --> F[format::render]
    F --> S[irc::sendChannel]
    H --> L[log::event]
    H --> R[history::record optional]
```

| Module | Responsabilité | Entrées | Sorties / invariants |
|---|---|---|---|
| `lifecycle` | Préconditions, lecture config, binds, unload. | Répertoire du script, config. | Aucun bind si configuration non valide ; suppression ciblée des binds/timers propres. |
| `config` | Valeurs par défaut, validation et valeurs dérivées. | `Youtube-Link.conf`. | Dictionnaire immuable de paramètres validés ; secret jamais journalisé. |
| `log` | Journal structuré et niveau de verbosité. | `level`, `event`, dict de contexte. | Ligne sans codes IRC, URL ni clé API complète. |
| `url` | Extraction et canonicalisation d’ID vidéo. | Texte IRC. | `{ok 1 id <11 chars> source <type>}` ou `{ok 0 reason unsupported}`. |
| `http` | TLS, requête, timeout, code HTTP, cleanup. | URL sans secret dans logs, timeout. | Résultat normalisé ; aucun token vivant en retour. |
| `api` | Construction de requêtes, réponse API, traduction d’erreur. | Requête/ID(s), paramètres. | Dictionnaire API vérifié ; aucune indexation positionnelle. |
| `model` | Conversion vers `video` interne. | Item `videos.list`. | Clés stables et repli sur valeurs sûres. |
| `cache` | TTL en mémoire, réutilisation par ID/requête. | Clé, TTL, valeur. | Capacité bornée et purge déterministe. |
| `history` | Persistance facultative, rétention, random. | Vidéo normalisée, horodatage. | Désactivé par défaut ; écritures atomiques et données minimales. |
| `format` | Durée, compteurs, date, tokens et styles IRC. | Modèle vidéo, template. | Texte dépourvu de CR/LF/NUL ; pas d’évaluation Tcl. |
| `irc` | Contrôle d’autorisation, limites, envoi et aides. | Événements Eggdrop, texte. | `puthelp`, budget octets, comportement non-flood. |

## 4. Contrats de données et erreurs

### 4.1 Résultat normalisé

Toutes les procédures de frontière utilisent des dictionnaires. Cette convention évite les appels qui lèvent une erreur parce qu’un champ est absent.

```tcl
# Succès
set result [dict create ok 1 data $video]

# Échec contrôlé
set result [dict create \
    ok 0 \
    category quota_exceeded \
    userMessage "Quota YouTube temporairement indisponible." \
    logMessage "API 403 quotaExceeded" \
    httpStatus 403]
```

| Catégorie | Exemple | Réponse publique | Journal |
|---|---|---|---|
| `config` | Clé manquante / template invalide | Aucun message canal au chargement. | Erreur et action corrective précise. |
| `network` | DNS, TLS, timeout | `Service YouTube momentanément indisponible.` | Hôte, timeout, code d’erreur Tcl sans clé. |
| `http` | HTTP 500 | `YouTube ne répond pas correctement.` | Statut HTTP et corps limité/sanitisé. |
| `api` | `keyInvalid`, `forbidden` | `Configuration YouTube indisponible.` | Raison API, ID de requête si disponible. |
| `quota` | `quotaExceeded` | `Quota YouTube atteint, réessayez plus tard.` | Compteur local et statut 403. |
| `notFound` | vidéo supprimée/privée | `Vidéo indisponible.` | ID vidéo, catégorie 404/objet vide. |
| `input` | URL non supportée / `info` expiré | Message d’aide bref. | Debug seulement. |

### 4.2 Grille d’extraction d’URL

L’extraction doit être une fonction pure testée sur une table de cas, plutôt qu’une regexp globale unique difficile à maintenir.

| URL / entrée | Résultat attendu |
|---|---|
| `https://youtu.be/dQw4w9WgXcQ` | `dQw4w9WgXcQ` |
| `https://www.youtube.com/watch?v=dQw4w9WgXcQ&t=20` | `dQw4w9WgXcQ` |
| `https://www.youtube.com/watch?t=20&v=dQw4w9WgXcQ` | `dQw4w9WgXcQ` |
| `https://m.youtube.com/shorts/dQw4w9WgXcQ?feature=share` | `dQw4w9WgXcQ` |
| `https://www.youtube.com/embed/dQw4w9WgXcQ` | `dQw4w9WgXcQ` |
| `https://notyoutube.com/watch?v=dQw4w9WgXcQ` | Rejet |
| `https://youtube.com/watch?v=short` | Rejet |
| Texte avec deux liens | Premier ID reconnu ; comportement documenté. |

## 5. Décisions de conception

### 5.1 Optimisation de quota

L’appel `search.list` doit demander exclusivement des vidéos. Google précise que `search.list` peut retourner trois types de ressources par défaut ; `type=video` est donc une obligation de correction.[15] Une recherche consomme une unité dans un compartiment de quota de recherche, alors que `videos.list` consomme une unité ; la logique privilégie l’enrichissement groupé et le cache temporaire.[16]

| Usage | Décision | Gain attendu |
|---|---|---|
| Lien identique reposté | Cache par ID pendant 10 min par défaut. | Évite une requête de détail répétée. |
| Recherche identique | Cache par requête normalisée 60 s par défaut. | Limite les abus sans figer longtemps les résultats. |
| Résultats riches | Un `videos.list` pour tous les IDs affichés, borné à 10. | Réduit N appels à 1. |
| Recherche floodée | Limite utilisateur + salon avant API. | Aucun coût API après refus. |
| État quota | Backoff local de 15 min après `quotaExceeded`, configurable. | Évite le spam d’erreurs et les requêtes inutiles. |

### 5.2 Templates et couleurs

L’issue #4 doit être implémentée via une syntaxe fermée, non Tcl. Le modèle rend les valeurs exclusivement à partir d’une table de remplacement et autorise des styles nommés limités. Les crochets ne sont jamais évalués.

| Syntaxe proposée | Rendu | Notes |
|---|---|---|
| `{title}` | Titre normalisé | Valeur textuelle sanitisée. |
| `{duration}` | `03:05`, `01:02:03`, `DIRECT` | Aucun parsing dans le template. |
| `{views}` | `12 345` ou `N/A` | Locale configurable. |
| `{c:04}` | Code IRC rouge | Valeur whitelistée `00`–`15,99`. |
| `{bold}` / `{reset}` | `\002` / `\017` | Styles simples documentés. |
| `[expr …]`, `$variable`, `[commande]` | Littéraux | Jamais évalués. |

### 5.3 Historique local

L’historique ne doit pas stocker le nick, le hostmask ni une trace comportementale par défaut. Il conserve seulement un ensemble de vidéos explicitement admises depuis les liens des salons autorisés, avec rétention. Cette limitation réduit le risque de traitement inutile de données de personnes et suit le principe de transparence demandé par les politiques YouTube.[17]

### 5.4 Téléchargement et reproductibilité

Le script de référence fondé sur `yt-dlp` illustre des fonctions intéressantes — cache, limite par salon, formatage des nombres et état live — mais introduit un exécutable, un fichier cookies et des appels `exec`.[18] Ces idées de **cache/anti-flood** sont réutilisables ; l’exécution externe et l’extraction de médias ne le sont pas. Une v3 propre ne dépend donc pas de `yt-dlp`, n’exécute aucune commande shell et n’accède pas aux cookies YouTube.

## 6. Stratégie de test et de livraison

Le dépôt ne contient aucun workflow GitHub Actions et aucun test automatisé à la date de l’audit.[19] La stratégie v3 introduit une pyramide de tests qui sépare les fonctions pures de l’intégration Eggdrop.

| Niveau | Cible | Technologie | Cas obligatoires |
|---|---|---|---|
| Lint structurel | Syntaxe Tcl, présence fichiers de release | `tclsh`, scripts shell simples | Syntaxe complète ; config exemple non secrète ; aucune clé dans les fixtures. |
| Unitaire | `url`, `format`, `model`, `cache`, `history` | `tcltest` fourni avec Tcl | URLs, durées ISO, dates, UTF‑8, messages > 510 octets, tokens template, TTL. |
| Contrat API | `api`, conversion JSON | Fixtures JSON versionnées | succès, item vide, 400, 403, 404, 429, 5xx, JSON non valide. |
| Intégration simulée | Handlers Eggdrop | Doubles `bind`, `puthelp`, `utimer`, `channel`, `http` | Chargement, rehash, permissions, help, recherche, lien, throttling. |
| Smoke manuel | Eggdrop 1.9 réel avec clé de test | Checklist documentée | `!yt`, repost, vidéo privée, live, longueur de titre, reload. |

La CI doit être bloquante sur les tests unitaires et le contrôle de configuration, exécutée sur pull request et push sur `develop`. Le workflow ne contacte **jamais** l’API YouTube réelle : pas de secret CI nécessaire et résultats déterministes. La publication d’une release s’effectue après une checklist manuelle : changelog, tag signé si possible, documentation de migration, exemple de configuration et smoke test.

## 7. Gouvernance et documentation

Le dépôt possède une branche par défaut `develop`, aucun pull request ouvert et aucun workflow à la date de l’audit.[19] La proposition de gouvernance est légère mais complète : contribution par branches `feature/<issue>-<slug>`, PR obligatoire vers `develop`, checklist de revue, `CHANGELOG.md`, labels cohérents et modèles GitHub.

| Élément | Décision proposée |
|---|---|
| Branches | `develop` est l’intégration ; `main`/`master` devient la branche de release stable après décision explicite. |
| Versionnage | SemVer : `3.0.0` pour cette rupture structurelle, puis `3.1.0` / `3.1.1`. |
| Licence | Conserver GPL‑2.0 **ou** migrer vers GPL‑3.0 après décision du mainteneur ; ne pas conserver le badge CC BY sur le README du code. |
| Issues | Labels `type:bug`, `type:feature`, `type:docs`, `prio:P0` à `prio:P3`, `status:ready`, `area:*`. |
| Documentation | README FR prioritaire avec une courte section EN ; `docs/architecture.md`, `docs/migration-v2-v3.md`, `docs/troubleshooting.md`. |
| Sécurité | `SECURITY.md` avec canal de signalement privé ; aucun secret de test ; revue des dépendances/URL. |

## 8. Risques et mesures de maîtrise

| Risque | Probabilité | Impact | Mesure |
|---|---:|---:|---|
| Régression après refonte | Moyenne | Élevé | Conserver les commandes, écrire tests de caractérisation v2, livrer par jalons. |
| Épuisement de quota | Moyenne | Élevé | Type=video, cache, regroupement, fenêtre de refus et logs de catégorie quota. |
| Évolution API/termes YouTube | Moyenne | Moyen | Point unique de client, documentation de version API, revue trimestrielle des politiques. |
| Fuite de clé API | Moyenne | Élevé | Config externe ignorée, jamais de clé en log/URL, secret scanning et rotation documentée. |
| Flood IRC / troncature | Moyenne | Moyen | `puthelp`, anti-flood, budget d’octets et limites de résultats. |
| Historique non désiré | Faible | Moyen | Opt-in, rétention courte, purge opérateur, pas de PII par défaut. |
| Demande de téléchargement | Élevée | Élevé | Hors périmètre explicite ; pas de `exec` ; lien vers politiques YouTube. |

## Références

[1]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/blob/develop/Youtube-Link.tcl "Script principal v2.7.2"
[2]: https://developers.google.com/youtube/terms/developer-policies-guide "YouTube — Guide de conformité"
[3]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/blob/develop/Youtube-Link.tcl#L387-L395 "Ligne de formatage de date dans l’annonce de lien"
[4]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/blob/develop/Youtube-Link.tcl#L398-L410 "Fonction actuelle de formatage ISO 8601"
[5]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/blob/develop/Youtube-Link.tcl#L294 "Construction de requête de recherche actuelle"
[6]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/blob/develop/Youtube-Link.tcl#L310-L342 "Traitement positionnel de résultats de recherche"
[7]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/blob/develop/Youtube-Link.tcl#L248-L267 "Client HTTP actuel"
[8]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/blob/develop/Youtube-Link.tcl#L344 "Rendu actuel par subst"
[9]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/blob/develop/Youtube-Link.tcl#L62-L67 "Configuration de la clé API"
[10]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/blob/develop/Youtube-Link.tcl#L299-L395 "Sorties IRC actuelles"
[11]: https://www.rfc-editor.org/rfc/rfc2812#section-2.3 "RFC 2812 — messages IRC"
[12]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/blob/develop/Youtube-Link.tcl#L225-L239 "Throttle et état global"
[13]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/blob/develop/README.md#pre-requis "README — prérequis actuels"
[14]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/blob/develop/LICENSE "Fichier de licence GPL-2.0"
[15]: https://developers.google.com/youtube/v3/docs/search/list "YouTube Data API — search.list et type"
[16]: https://developers.google.com/youtube/v3/guides/quota_and_compliance_audits "YouTube — quotas et audits"
[17]: https://developers.google.com/youtube/terms/developer-policies "YouTube — confidentialité et conservation des données"
[18]: https://github.com/duckrpg/youtubetitle-yt-dlp/blob/main/youtube-dlp.tcl "Référence externe youtubetitle-yt-dlp"
[19]: https://github.com/ZarTek-Creole/TCL-Youtube-Link "Dépôt TCL-Youtube-Link"

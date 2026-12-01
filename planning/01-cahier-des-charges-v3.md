# Cahier des charges — TCL‑Youtube‑Link v3

**Projet :** `ZarTek-Creole/TCL-Youtube-Link`  
**Statut :** proposition prête à validation — aucun changement de code ni publication GitHub effectué  
**Cible :** Eggdrop **1.9.x** et Tcl **8.6+**  
**Auteur :** Manus AI  
**Date :** 28 août 2026

## 1. Finalité et positionnement

TCL‑Youtube‑Link v3 sera un module Eggdrop **fiable, configurable et économe en quota** qui détecte les liens YouTube publiés dans les salons autorisés, affiche leurs métadonnées et permet une recherche textuelle. La version actuelle fournit déjà ces deux parcours au moyen de l’API YouTube Data v3, mais le flux d’annonce d’un lien contient un défaut bloquant confirmé par test et plusieurs chemins d’erreur ne sont pas correctement normalisés.[1]

> **Principe directeur :** la v3 doit rester un script IRC de consultation de métadonnées. Elle ne devient ni un lecteur multimédia ni un téléchargeur de contenu YouTube.

| Dimension | Décision v3 | Justification |
|---|---|---|
| Runtime | Eggdrop 1.9.x, Tcl 8.6+ | Base modernisée, testable et cohérente avec le support cible. |
| Source de données | YouTube Data API v3 officielle | `videos.list` coûte 1 unité et permet de lire les parties `snippet`, `contentDetails`, `statistics` et `liveStreamingDetails` nécessaires.[2] |
| Recherche | `search.list` limité à `type=video` | Sans ce filtre, l’API peut retourner vidéos, chaînes et playlists ; le script actuel suppose à tort un `videoId`.[3] |
| Sorties IRC | Une couche unique, avec plafonnement en octets et file `puthelp` | Une ligne IRC complète ne doit pas dépasser 512 octets, CRLF compris.[4] |
| Dépendances | Aucun nouvel exécutable ni package ajouté ; TLS/HTTP/JSON explicitement contrôlés | Réduction des risques d’exploitation et installation reproductible. |
| Configuration | Fichier utilisateur séparé, non versionné, et exemple versionné | Résout directement l’issue #14 et évite de mélanger secret et logique applicative.[5] |

## 2. Périmètre fonctionnel

Le périmètre minimal de la v3 priorise la stabilité de la fonction existante, puis enrichit l’expérience IRC sans alourdir la charge API. Les fonctionnalités optionnelles ne seront ajoutées qu’après validation des tests de régression et de quota.

| Priorité | Exigence | Description et critères mesurables |
|---|---|---|
| Must | Affichage de lien fiable | Reconnaître `youtu.be`, `youtube.com/watch`, `m.youtube.com/watch`, `music.youtube.com/watch`, `/shorts/`, `/embed/` et les paramètres `v=` dans n’importe quel ordre. Extraire un identifiant de 11 caractères sans faux positif de domaine. |
| Must | Recherche de vidéos | `!yt <requête>` et alias configurables ; requête vide renvoie une aide courte ; la requête API contient `type=video`, `maxResults` entre 1 et 10, `safeSearch` configurable et des résultats numérotés. |
| Must | Commande de détail | `!yt info <n>` réaffiche le résultat de la dernière recherche du même utilisateur dans le même salon ; expiration configurable. |
| Must | Métadonnées normalisées | Titre, chaîne, URL canonique, durée, vues, date de publication, état live et miniature optionnelle. Les champs absents deviennent `N/A` sans exception Tcl. |
| Must | Gestion des lives | Afficher `DIRECT`, `À VENIR` ou une durée formatée selon les données `liveStreamingDetails` / `contentDetails`, sans déductions fragiles depuis une durée ISO 8601. |
| Must | Limitation anti-abus | Fenêtres distinctes par utilisateur, salon, vidéo et recherche ; cache de métadonnées temporaire ; compteurs observables dans les logs. |
| Must | Messages IRC sûrs | Nettoyer CR, LF, NUL et codes de contrôle non souhaités ; tronquer sans couper un octet UTF‑8 ; respecter le budget de ligne calculé pour le salon réel. |
| Must | Erreurs compréhensibles | Traduire les erreurs réseau, HTTP, JSON, quota, clé invalide, vidéo inexistante/privée et mauvais paramétrage en messages utilisateur brefs et journaux détaillés. |
| Must | Rechargement propre | Le rehash retire uniquement les binds/timers appartenant au namespace du script, annule les timers de cache et ne laisse pas d’état obsolète. |
| Should | Templates conviviaux | Ajouter un moteur de balises non exécutable : `{title}`, `{channel}`, `{duration}`, `{views}`, `{published}`, `{url}`, `{thumbnail}`, `{state}` et balises de style IRC documentées. Cette exigence reprend l’intention de l’issue #4 sans utiliser `subst`.[6] |
| Should | Aide et diagnostic | `!yt help`, `!yt version`, `!yt status` (droits configurables) ; aide par notice optionnelle pour limiter le bruit du canal. Cela couvre l’issue #8. |
| Should | Miniature textuelle | Ajouter l’URL HTTPS de la miniature officielle dans une annonce ou une commande `!yt thumb <n>`, uniquement si activé. IRC ne peut garantir l’affichage intégré d’images ; le client décide du rendu. |
| Should | Historique local minimal | Journal de liens opt-in, strictement local, avec rétention/effacement configurables et sans stockage de données personnelles IRC inutiles. Prépare l’issue #11. |
| Could | Découverte communautaire | `!yt random` propose une vidéo de l’historique autorisé ; planification `utimer` désactivée par défaut et cadencée par salon. Dépend de l’historique et couvre l’issue #12. |
| Won’t | Téléchargement ou extraction audio | L’issue #9 ne sera pas intégrée au cœur v3 : les politiques YouTube interdisent explicitement le téléchargement hors YouTube Premium ainsi que la séparation audio/vidéo.[7] |
| Won’t | Lecture vidéo dans IRC | Le script peut fournir un lien et une miniature, mais ne peut pas imposer un lecteur intégré au client IRC. |

## 3. Commandes et contrats d’usage

La syntaxe conserve les commandes existantes tout en adoptant un sous-commandeur extensible. Les alias restent configurables afin de ne pas casser les habitudes des salons existants.

| Commande | Accès par défaut | Effet | Exemple de réponse |
|---|---|---|---|
| `!yt <mots>` | Public, flag `-` configurable | Recherche jusqu’à `search.maxResults` vidéos | `1. Artiste — Titre — https://youtu.be/ID` |
| `!yt info <n>` | Public | Détail d’un résultat local non expiré | `Artiste — Titre · 03:05 · 12 345 vues · 02/01/2024` |
| `!yt help` | Public | Affiche commandes et paramètres essentiels | `Usage : !yt <recherche> | !yt info <n>` |
| `!yt thumb <n>` | Public, désactivable | Retourne l’URL de miniature du résultat | `Miniature : https://i.ytimg.com/...` |
| `!yt status` | Opérateur/flag configurable | Affiche version, état clé, cache et dernière erreur sans secret | `v3.0.0 · cache: 12 · API: OK` |
| `!yt random` | Public, désactivé par défaut | Propose une entrée conforme de l’historique local | `Sélection : …` |

Chaque commande doit accepter des entrées malformées sans provoquer d’erreur Tcl. L’aide et les erreurs de syntaxe ne doivent jamais consommer de quota API. La liste de résultats associée à `info` est isolée par **salon + nick + identifiant de recherche**, expire après un délai déterministe et est nettoyée lors de l’unload.

## 4. Exigences techniques détaillées

### 4.1 Configuration et secrets

Le script principal doit charger, depuis son propre répertoire, un fichier `Youtube-Link.conf`. Si ce fichier est absent, il doit refuser l’initialisation avec un `putlog` explicite, indiquer la commande de copie depuis `Youtube-Link.conf.example` et ne créer aucun bind. La clé API est une valeur obligatoire de ce fichier ; l’exemple ne contient qu’un placeholder. Le `.gitignore` doit couvrir le fichier réel de configuration.

La configuration est validée avant tout bind : clé non vide et différente du placeholder, entiers dans leurs bornes, durées positives, modèles ne dépassant pas le budget IRC, formats `clock` valides, liste de salons valide et options booléennes explicites. Une erreur de configuration doit indiquer la clé fautive, jamais la clé API elle-même. Les politiques YouTube interdisent d’incorporer les identifiants API dans un projet open source.[8]

### 4.2 Client HTTP / API

Le client API doit centraliser les appels et retourner un résultat normalisé sous la forme `{ok 1 data <dict>}` ou `{ok 0 category <catégorie> message <message> httpStatus <code>}`. Chaque réponse, y compris les échecs de transport ou les JSON invalides, doit libérer le token HTTP. L’enregistrement TLS sera fait une fois à l’initialisation, non à chaque requête.

Les appels doivent demander seulement les champs nécessaires via `fields`. Pour une recherche, le script demandera `items(id/videoId,snippet/title,snippet/channelTitle,snippet/publishedAt)` avec `type=video`. Pour plusieurs résultats détaillés, les identifiants seront regroupés dans un seul `videos.list?id=id1,id2,…` lorsque le template en a besoin, au lieu d’un appel par résultat. La v3 doit journaliser la catégorie d’erreur mais jamais l’URL complète contenant `key=`.

> La recherche est la ressource coûteuse : l’allocation par défaut publiée par YouTube est de 100 appels `search.list` et 10 000 unités quotidiennes pour les autres points d’accès. Le cache, la limitation par canal et le regroupement des détails sont donc des exigences de fiabilité, non de simples optimisations.[3]

### 4.3 Modèle de données interne

Toute réponse API est convertie en un dictionnaire stable, afin de supprimer les indexations de listes JSON fragiles. Les procédures de rendu ne lisent que ce dictionnaire.

| Clé normalisée | Source API | Valeur de repli |
|---|---|---|
| `id` | `id` | Non négociable ; l’item est ignoré si absent. |
| `title` | `snippet.title` | `Vidéo sans titre` |
| `channel` | `snippet.channelTitle` | `Chaîne inconnue` |
| `publishedAt` | `snippet.publishedAt` | `N/A` |
| `duration` | `contentDetails.duration` | `N/A` ou état live |
| `views` | `statistics.viewCount` | `N/A` |
| `likes` | `statistics.likeCount` | `N/A` |
| `thumbnail` | `snippet.thumbnails.medium/high/default.url` | Chaîne vide |
| `state` | `snippet.liveBroadcastContent` et `liveStreamingDetails` | `VOD` |
| `url` | construit depuis `id` | `https://youtu.be/<id>` |

### 4.4 Robustesse Tcl et Eggdrop

Le code utilisera un namespace unique `::YouTubeLink` avec des sous-modules cohérents : `config`, `log`, `http`, `api`, `url`, `model`, `format`, `irc`, `cache`, `history` et `lifecycle`. Les nouvelles procédures adoptent le `camelCase`, les valeurs de retour sont documentées et les effets de bord sont confinés.

Les exceptions Tcl sont capturées au niveau du client API et des handlers IRC. Les dictionnaires sont lus avec `dict exists` avant `dict get`. Les templates sont rendus par `string map` à partir d’une whitelist ; le script ne doit pas évaluer un template de configuration au moyen de `subst`, `eval` ou d’une substitution de commande. Les sorties canal utilisent `puthelp`, qui emploie la file prévue pour les messages vers canaux ou utilisateurs ; `putlog`/`putloglev` est réservé aux diagnostics conformément à la documentation Eggdrop.[9]

### 4.5 Historique facultatif

L’historique est une phase v3.2 optionnelle. Son format recommandé est un fichier Tcl-dict atomiquement réécrit, sans base SQL externe : suffisant pour un Eggdrop unique, portable et facilement sauvegardable. La clé est l’ID vidéo ; les métadonnées minimales sont la date d’ajout, le dernier usage et les compteurs. L’auteur IRC, le hostmask et les requêtes de recherche ne sont pas enregistrés par défaut.

La politique de rétention par défaut est de 30 jours, configurée et documentée. Les commandes opérateur `!yt history purge` et `!yt history forget <id>` permettent l’effacement manuel. L’activation doit être explicite, car les politiques YouTube imposent la transparence et la maîtrise des données stockées.[10]

## 5. Exigences non fonctionnelles et critères d’acceptation

| Domaine | Exigence | Validation attendue |
|---|---|---|
| Compatibilité | Fonctionne sous Eggdrop 1.9.x/Tcl 8.6 et ne demande aucune nouvelle dépendance par rapport à TLS, HTTP et JSON déjà documentés. | Chargement sur instance de test ; journal de version clair. |
| Sécurité | Clé absente du dépôt, des logs et des messages IRC ; aucune exécution de commande système. | Recherche `git grep` ; tests d’erreurs ; revue manuelle. |
| Résilience | Toutes les erreurs HTTP, API, JSON, item vide et champ absent sont non fatales. | Fixtures de 400/403/404/429/500, JSON invalide, vidéo privée/supprimée et timeout. |
| Quota | Cache TTL de métadonnées et limitation d’au moins une requête de recherche par fenêtre configurable ; regroupement des détails. | Compteurs factices et tests d’appels simulés. |
| Anti-flood | Aucun `putnow`; messages canaux en file, longueur effective contrôlée, limite de messages par commande. | Test de titre de 1 000 octets et de salon long. |
| Internationalisation | UTF‑8 normalisé, date/locale configurables, chaînes utilisateur centralisées dans le fichier de configuration. | Tests de titres avec accents, emoji, CJK et caractères IRC. |
| Maintenabilité | Couverture de tests des fonctions pures, README d’installation reproductible, changelog et version cohérents. | Exécution automatisée des tests sur chaque PR. |
| Rétrocompatibilité | Alias `!yt`/`!youtube`, flag de salon et modèle d’annonce de base préservés lors de la migration. | Matrice v2 → v3, configuration example validée. |

## 6. Hors périmètre et décisions explicites

L’intégration directe de `youtube-dl` ou `yt-dlp`, proposée par l’issue #9, est rejetée pour le cœur du projet. Outre la maintenance d’un binaire externe et le risque lié aux cookies, elle contredirait les restrictions API officielles sur le téléchargement hors YouTube Premium et l’extraction audio.[7] Elle ne doit pas être implémentée sous forme de `exec` caché ni documentée comme fonction officielle.

Une feature de miniature est réalisable seulement comme **URL de miniature** ; le protocole IRC n’offre pas de média intégré universel. Les clients web peuvent choisir un aperçu riche, mais le script doit rester neutre et ne pas promettre la lecture dans le canal. Enfin, une base de « titres » n’est acceptable que comme historique local facultatif et limité ; elle ne devient pas un catalogue public ni un système d’analytique.

## 7. Livrables attendus

| Livrable | Contenu |
|---|---|
| `Youtube-Link.tcl` refactorisé | Noyau v3, handlers, client API, formatage, lifecycle et compatibilité configurée. |
| `Youtube-Link.conf.example` | Configuration complète, commentée, sûre et copiable. |
| `.gitignore` | Exclusion de `Youtube-Link.conf`, historiques locaux et rapports de test. |
| `tests/` | Tests Tcl isolés, fixtures JSON et doubles des primitives Eggdrop/HTTP. |
| `README.md` | Installation, migration, commandes, configuration, dépannage, politique de données et limites. |
| `CHANGELOG.md` | Versionnage Keep a Changelog et notes de migration v2 → v3. |
| `.github/` | Modèles d’issues, workflow de tests, politique de sécurité et guide de contribution. |
| Documentation de décision | Ce cahier des charges, architecture cible, registre de risques et backlog d’issues. |

## Références

[1]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/blob/develop/Youtube-Link.tcl#L358-L395 "Flux actuel d’annonce de lien TCL-Youtube-Link"
[2]: https://developers.google.com/youtube/v3/docs/videos/list "YouTube Data API — videos.list"
[3]: https://developers.google.com/youtube/v3/docs/search/list "YouTube Data API — search.list"
[4]: https://www.rfc-editor.org/rfc/rfc2812#section-2.3 "RFC 2812 — format et limite des messages IRC"
[5]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/issues/14 "Issue #14 — Configuration séparée"
[6]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/issues/4 "Issue #4 — Balises de couleurs"
[7]: https://developers.google.com/youtube/terms/developer-policies-guide "Guide de conformité des politiques YouTube"
[8]: https://developers.google.com/youtube/terms/developer-policies#accessing-youtube-api-services "Politiques YouTube — identifiants API"
[9]: https://docs.eggheads.org/using/tcl-commands.html "Eggdrop Tcl Commands"
[10]: https://developers.google.com/youtube/terms/developer-policies "Politiques YouTube — transparence et contrôle des données"

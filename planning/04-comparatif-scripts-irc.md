# Comparatif d’implémentations IRC et sélection de fonctionnalités — v3

**Projet de destination :** `ZarTek-Creole/TCL-Youtube-Link`  
**Méthode :** lecture statique des sources publiques ; aucune référence n’a été exécutée ni intégrée  
**Date :** 28 août 2026  
**Auteur :** Manus AI

## 1. Méthode et limites

Quatre projets ont été examinés : le dépôt cible, deux scripts Eggdrop/Tcl et un bot IRC Rust. La sélection ne mesure pas la sécurité globale de ces projets et ne vaut pas approbation de leurs dépendances. Elle sert exclusivement à isoler des idées de produit et des choix de conception transposables.

> Une feature externe n’est retenue que si elle reste compatible avec trois contraintes : **API YouTube officielle**, **aucun téléchargement/extracteur**, et **installation Eggdrop sans nouvelle dépendance**.

| Projet | Langage / approche | État observé | Rôle dans la comparaison |
|---|---|---|---|
| `ZarTek-Creole/TCL-Youtube-Link` | Tcl / Eggdrop / YouTube Data API v3 | v2.7.2 ; branche par défaut `develop`. | Référence fonctionnelle et base de migration. [1] |
| `tclscripts/YoutubeTitle` | Tcl / Eggdrop / service HTTP tiers | Détection de lien, recherche, anti-flood, templates multilingues. | Source d’idées UX IRC, à ne pas reprendre telle quelle pour le transport de données. [2] |
| `duckrpg/youtubetitle-yt-dlp` | Tcl / Eggdrop / binaire `yt-dlp` | Cache, limite de débit, VOD/live, formatage compact. | Source d’idées de résilience locale ; exécution externe explicitement exclue. [3] |
| `JustAnotherArchivist/youtube-irc-bot` | Rust / bot IRC d’archivage | Parser d’URLs typées, limites de burst/tâches, workflows d’archive. | Source d’idées de validation de liens et limites opérationnelles ; archivage exclu. [4] |

## 2. Comparaison fonctionnelle

| Capacité | TCL‑Youtube‑Link v2 | YoutubeTitle | youtubetitle‑yt‑dlp | Bot Rust | Décision v3 |
|---|---:|---:|---:|---:|---|
| Détection automatique de liens | Oui, regexp `watch?v`/`youtu.be` principalement. | Oui, y compris action CTCP. | Oui, deux patterns simples. | Oui, parser typé. | **Conserver et étendre.** Utiliser un extracteur pur, validé par table de tests. |
| Recherche textuelle | Oui, `!yt` et `!youtube`. | Oui, commande configurable `yt`. | Oui, avec `ytsearch1:`. | Non, mission centrée archive. | **Conserver.** Ajouter `type=video`, aide et validation requête. |
| API officielle YouTube | Oui. | Non : endpoint tiers. | Non : `yt-dlp`. | Non : chaîne d’archivage. | **Conserver exclusivement l’API officielle.** |
| Anti-flood | Oui, par nick/salon/lien, simple TTL. | Seuil par host et salon, ignore temporaire. | Limite salon + cache vidéo. | Burst window + task limit. | **Améliorer.** Fenêtres séparées, état borné, cache et backoff quota. |
| Cache | Non, seulement throttle. | Non identifié. | Oui, TTL vidéo. | Gestion de tâches, non transposable directement. | **Ajouter.** Cache TTL de recherche et de métadonnées. |
| Formats de sortie | Templates Tcl `subst`. | Nombreux templates/langues/couleurs. | Trois messages simples. | Réponses opérationnelles. | **Améliorer.** Tokens sûrs, styles whitelistés, budget d’octets. |
| Métadonnées | Titre, chaîne, durée, vues, date. | Ajoute likes et barre d’appréciation. | Ajoute likes et statut live. | Focus archive plutôt que métadonnées. | **Étendre avec prudence.** Likes, miniature et état live s’ils sont renvoyés, sinon `N/A`. |
| Internationalisation | Date/locale config ; chaînes surtout FR. | Sorties multilingues par salon. | Espagnol / anglais de fait. | Config anglaise. | **Planifier P1.** FR/EN d’abord, dictionnaire de messages ; autres langues via contributions. |
| Configuration séparée | Non. | Non identifiée. | Non, chemins dans le script. | Oui, TOML exemple. | **Ajouter P0.** Config locale + exemple versionné. |
| Historique / playlist | Résultats globaux en mémoire. | Compteur de liens seulement. | Non. | Archive de ressources. | **P2 opt-in.** Historique minimal sans PII IRC. |
| Téléchargement | Non. | Non. | Oui, via `yt-dlp`. | Oui, archive. | **Écarter.** Hors périmètre et contraire aux restrictions YouTube.[5] |
| Tests automatisés | Non. | Non identifié. | Non identifié. | Tests parser intégrés. | **Ajouter P0.** `tcltest` et fixtures sans réseau. |

## 3. Bonnes idées à adopter

### 3.1 Protection contre le flood et cache (idée adaptée de youtubetitle‑yt‑dlp)

Le script `duckrpg` sépare une limite de publication par salon et un cache par vidéo à durée de vie de cinq minutes.[3] Cette séparation est utile, mais une v3 doit aller plus loin : la clé du cache doit être l’ID canonique, le throttle de commande doit distinguer utilisateur/salon/requête et tout état doit expirer ou être borné. La fonctionnalité est retenue comme **P0-06**.

### 3.2 Réponses multilingues et styles simplifiés (idée adaptée de YoutubeTitle)

`YoutubeTitle` expose des modèles par langue et des annonces en couleur, ce qui répond au besoin de l’issue #4. Toutefois, la v3 ne doit pas reprendre les grands templates librement évalués. Elle adoptera des **tokens non exécutables** et une courte liste de styles IRC autorisés. Cette feature est retenue comme **P1-04**, avec français et anglais initialement.[2]

### 3.3 Métadonnées compactes, live et liens

Le script `yt-dlp` rend clairement l’état live, la durée, les vues et les likes, sans tenter de surcharger une seule ligne IRC.[3] La v3 adopte la même philosophie : un message principal compact, et des informations secondaires selon configuration. Elle ajoute `thumbnail` comme **URL facultative**, sans supposer que chaque client IRC puisse afficher une image. La feature relève de **P1-05**.

### 3.4 Canonicalisation testable d’URL (idée adaptée du bot Rust)

Le bot Rust modélise distinctement URLs de chaîne, playlist et vidéo, puis teste les formats non supportés.[4] La v3 ne doit accepter que les vidéos, mais reprend ce principe : l’extracteur retourne une structure de succès ou d’échec, il valide domaine/chemin/ID, et sa matrice de test inclut les URLs `/shorts/`, `/embed/`, mobile et paramètres désordonnés. Cette feature relève de **P1-02**.

### 3.5 Limites d’opération visibles

Le bot Rust possède des paramètres de limite de tâches et de rafale.[4] La v3 n’a pas de tâches asynchrones d’archivage, mais doit rendre les limites visibles via `!yt status` pour les opérateurs : taille cache, cooldown, backoff quota et dernière catégorie d’erreur. Cette feature est incluse dans **P1-03**.

## 4. Idées à écarter ou à traiter séparément

| Idée observée | Pourquoi elle est écartée du cœur v3 | Alternative professionnelle |
|---|---|---|
| Endpoint tiers de récupération de métadonnées | Dépendance non maîtrisée, résilience/conditions de service inconnues, pas de contrôle direct du contrat de données. | YouTube Data API v3 avec `fields`, cache et erreurs structurées. |
| `exec yt-dlp` / cookies YouTube | Ajoute un exécutable, des cookies sensibles et un problème de maintenance/sécurité ; l’extraction audio et le téléchargement sont interdits par les politiques YouTube dans le cadre de l’API.[5] | URL canonique et métadonnées officielles ; aucun média local. |
| Archive de chaîne ou playlist complète | Dépasse le rôle d’un bot de métadonnées, charge API importante, volume/disponibilité à gérer. | Historique local minimal, opt-in et borné, puis `!yt random` seulement si validé. |
| Multiples `PRIVMSG` sans budget de taille | Risque de flood et d’incompatibilité avec la limite protocolaires. | Un renderer central avec limite en octets, `puthelp` et plafonnement de résultats. [6] |
| Barre de like / métrique dérivée | Peut surcharger l’IRC, masquer les champs absents et nécessite une prudence de conformité. | Afficher la valeur API brute optionnelle (`likes`) ou `N/A`, sans score propriétaire. [7] |

## 5. Fonctionnalités supplémentaires proposées après comparaison

Les propositions suivantes ne dupliquent pas directement les tickets ouverts : elles complètent le produit sans compromettre son périmètre.

| Proposition | Valeur | Priorité | Prérequis |
|---|---|---:|---|
| `safeSearch`, région et langue de pertinence configurables | Résultats adaptés au salon et contenu restreint filtrable. | P1 | Client API v3. |
| Exclusion de chaînes / mots-clés par salon | Modération volontaire sans analyser le contenu au-delà des paramètres configurés. | P2 | Configuration par salon, documentation claire. |
| `!yt last` | Réaffiche la dernière vidéo annoncée dans le salon, sans nouvel appel API. | P1 | Cache/état isolé. |
| `!yt cache clear` opérateur | Diagnostic et réponse rapide après changement de config. | P2 | Cache borné, contrôle d’accès. |
| `!yt link <n>` | Retourne l’URL canonique d’un résultat de recherche, utile aux clients texte. | P1 | État de recherche isolé. |
| Registre de compatibilité client | Documente que miniatures/embeds sont décidés par le client IRC. | P1 | README et feature thumbnail. |
| Mode silencieux / notice | Évite de saturer les gros salons avec l’aide et les détails. | P2 | Couche IRC centralisée. |

## 6. Décision de synthèse

Les deux scripts Tcl apportent des idées valables de **protection flood**, **cache**, **formatage de durée**, **état live**, **aide** et **configuration par salon**. Le bot Rust renforce l’intérêt d’un parsing d’URL modulaire et testé. Aucun de ces projets ne doit cependant fournir de code copié sans analyse de licence et réécriture adaptée ; la v3 conserve son implémentation propre, l’API officielle et un périmètre de métadonnées.

| Retenir maintenant | Retenir plus tard | Ne pas retenir |
|---|---|---|
| Cache TTL, anti-flood séparé, URLs modernes, état live, likes optionnels, aide, templates sûrs, tests de parser. | Langues additionnelles, `!yt last`, historique local, random/timer, filtres par salon. | `yt-dlp`, `youtube-dl`, cookies, extraction MP3, téléchargement, archive de masse, API tierce non documentée. |

## Références

[1]: https://github.com/ZarTek-Creole/TCL-Youtube-Link "TCL-Youtube-Link"
[2]: https://github.com/tclscripts/YoutubeTitle/blob/master/YoutubeTitle.tcl "YoutubeTitle — script Eggdrop Tcl"
[3]: https://github.com/duckrpg/youtubetitle-yt-dlp/blob/main/youtube-dlp.tcl "youtubetitle-yt-dlp — script Eggdrop Tcl"
[4]: https://github.com/JustAnotherArchivist/youtube-irc-bot "youtube-irc-bot — implémentation Rust"
[5]: https://developers.google.com/youtube/terms/developer-policies-guide "YouTube — Guide de conformité développeur"
[6]: https://www.rfc-editor.org/rfc/rfc2812#section-2.3 "RFC 2812 — limites de ligne IRC"
[7]: https://developers.google.com/youtube/terms/developer-policies "YouTube — politiques développeur"

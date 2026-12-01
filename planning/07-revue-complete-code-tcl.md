# Revue complète du code TCL — après P0-02

**Dépôt :** `ZarTek-Creole/TCL-Youtube-Link`  
**Branche examinée :** `fix/p0-01-p0-02-youtube-metadata` avec les commits P0-01 et P0-02  
**Périmètre :** `Youtube-Link.tcl`, tests P0-01/P0-02 et conventions Eggdrop/Tcl 8.6  
**Date :** 28 août 2026  
**Statut :** revue statique terminée ; aucun correctif supplémentaire appliqué

## 1. Résumé exécutif

P0-02 est fonctionnel dans le périmètre défini par la roadmap : le parseur accepte les durées entières `PT[nH][nM][nS]`, produit un affichage zéro-paddé, retourne `N/A` pour les entrées invalides et conserve un wrapper de compatibilité. Les huit tests P0-02 et les quatre tests P0-01 passent.

La revue complète montre néanmoins que le script reste **non prêt pour une release v3** tant que P0-03, P0-04, P0-05 et P0-06 ne sont pas réalisés. Le risque le plus important est la gestion de l’API : une erreur de transport peut laisser un résultat vide aux appelants, les tokens HTTP ne sont pas systématiquement nettoyés et une URL pouvant contenir la clé API est envoyée dans une réponse IRC sur un chemin d’erreur.

| Niveau | Nombre | Décision recommandée |
|---|---:|---|
| P0 — sécurité/fiabilité avant release | 5 | Traiter dans les prochains chantiers. |
| P1 — robustesse/compatibilité importante | 6 | Traiter avant v3.0 ou documenter explicitement. |
| P2 — dette technique / maintenance | 5 | Planifier après stabilisation. |

## 2. Constats P0

| ID | Emplacement | Défaut vérifié | Impact | Chantier |
|---|---|---|---|---|
| R-P0-01 | `Youtube-Link.tcl:278-297` | `API:GetInfo` ne retourne pas une erreur structurée lorsqu’un `geturl` échoue ou lorsqu’un statut HTTP n’est pas `ok`. | Les handlers peuvent transmettre une valeur vide à `dict`, provoquer une exception Tcl et ne pas informer proprement le salon. | P0-04 |
| R-P0-02 | `Youtube-Link.tcl:287-294` | `http::cleanup` et `http::unregister` ne sont exécutés que sur le chemin de succès. | Fuite potentielle de tokens/ressources et état HTTP incorrect après erreur ou timeout. | P0-04 |
| R-P0-03 | `Youtube-Link.tcl:363` | L’URL API complète est incluse dans un `PRIVMSG` d’erreur. Elle contient la clé `key=...`. | Exposition directe du secret dans IRC, logs clients et historiques de salon. | P0-03/P0-04 |
| R-P0-04 | `Youtube-Link.tcl:326-365`, `412-428` | Après validation superficielle de la réponse, de nombreux `dict get` supposent que `items`, `snippet`, `title`, `channelTitle`, `duration`, `viewCount` existent. | Réponse partielle, vidéo supprimée ou changement API pouvant interrompre le handler Eggdrop. | P0-04/P0-05 |
| R-P0-05 | `Youtube-Link.tcl:244-254` | `Script:Unload` journalise des opérations `unbind`, mais ne semble appeler aucune commande `unbind`. | Les binds peuvent rester actifs après rehash/rechargement ; risque de doublons, callbacks vers namespace supprimé et erreurs de timer. | P0-04 / ticket dédié |

Le défaut R-P0-05 doit recevoir un test de rechargement dans P0-07. Le handler devrait obtenir les bindings via `binds`, exécuter réellement `unbind` avec les bons arguments, annuler tous les timers du namespace, puis supprimer le namespace dans un ordre contrôlé. L’expression `namespace delete [namespace current] ::[namespace current]` mérite également une vérification sous Eggdrop réel : le second nom est inutilement redondant et rend le nettoyage difficile à raisonner.

## 3. Constats P1

| ID | Emplacement | Défaut vérifié | Impact | Correction prévue |
|---|---|---|---|---|
| R-P1-01 | `Youtube-Link.tcl:165` | La regexp d’URL est limitée et utilise des points non échappés dans `www.` ; elle ne couvre pas `/shorts/`, `/embed/`, `youtube-nocookie.com` ou d’autres variantes valides. | Vidéos valides non annoncées ou correspondances trop permissives. | P1-02, parser canonique testé. |
| R-P1-02 | `Youtube-Link.tcl:324` | La recherche ne transmet pas explicitement `type=video`. | Résultats non vidéo possibles et logique de détail incompatible avec certains items. | P0-04/P1-02. |
| R-P1-03 | `Youtube-Link.tcl:324-375` | Une recherche peut déclencher une requête `search` puis une requête `videos` par résultat pour enrichir les données. | Coût quota et latence multipliés ; le nombre maximal n’est pas validé. | P0-04/P0-06. |
| R-P1-04 | `Youtube-Link.tcl:377`, `431` | `subst` sert de renderer ; la sortie n’est pas contrôlée par budget d’octets ni filtrée des CR/LF et caractères de contrôle IRC. | Titres ou canaux contenant des contrôles peuvent casser une ligne IRC ou produire une sortie non conforme. | P0-05, P1-04. |
| R-P1-05 | `Youtube-Link.tcl:312-314`, `346` | `YTDB` est un tableau global partagé, sans propriétaire, expiration, purge ni limite. | `!yt info N` peut consulter le résultat d’un autre utilisateur/salon ; croissance mémoire et données obsolètes. | P0-06. |
| R-P1-06 | `Youtube-Link.tcl:255-269` | Les clés `nick`, `chan` et `link` sont mélangées dans le même tableau sans préfixe. | Collision possible si un nick, un salon ou un identifiant vidéo ont la même valeur ; cooldown incorrect. | P0-06. |

Le `subst` n’est pas à remplacer par une concaténation aveugle : les templates configurables sont utiles. Il faut en revanche remplacer l’évaluation libre par un renderer à tokens whitelistés, filtrer les valeurs venant de YouTube et centraliser `puthelp` derrière un budget IRC. Une configuration d’administrateur peut rester considérée comme de confiance, mais elle doit être validée au chargement.

## 4. Constats P2

| ID | Emplacement | Défaut / dette | Impact | Suite |
|---|---|---|---|---|
| R-P2-01 | `Youtube-Link.tcl:429-430` | `isotime` et `views` sont calculées puis jamais utilisées dans le handler de lien. | Code mort qui masque les vrais champs et augmente la confusion. | Supprimer lors de P0-05. |
| R-P2-02 | `Youtube-Link.tcl:351-356` | `MUSIC_DURATION` est testé deux fois ; le test ne couvre pas exactement les tokens `${MUSIC_*}` avec la forme configurable attendue. | Requête d’enrichissement déclenchée de façon imprécise. | Refactoriser dans P0-05. |
| R-P2-03 | `Youtube-Link.tcl:73-74`, `126-127` | `Max_Resultats` et `Max_Links` sont lus sans validation de type, borne ou valeur positive. | Configuration invalide pouvant provoquer des requêtes coûteuses ou une sortie incohérente. | P0-03. |
| R-P2-04 | `Youtube-Link.tcl:179-181` | `add_thousand_separators` suppose un nombre positif et applique un regroupement générique de trois caractères. | Valeurs inattendues mal affichées ; nommage et argument `seprator` incohérents. | P1-06 / refactor utilitaires. |
| R-P2-05 | ensemble du fichier | Convention de nommage hétérogène (`Nombre`, `URL_DATA`, `FCT:...`, `Annonce`, noms anglais/français) et logique réseau/métier/IRC fortement couplée. | Revue, tests unitaires et évolutions difficiles. | Architecture v3, sans refactor big-bang. |

## 5. Analyse spécifique P0-02

La nouvelle procédure `::YouTubeLink::format::duration` est pure et ne dépend d’aucun état Eggdrop. Elle valide une forme entière `PT[nH][nM][nS]`, rejette `PT` vide, convertit les groupes absents en zéro et rend `MM:SS` ou `HH:MM:SS`. Le wrapper `::YouTubeLink::FCT:ISO8601:TO:DURATION` évite de casser une extension existante.

| Entrée | Sortie vérifiée |
|---|---|
| `PT3M5S` | `03:05` |
| `PT1H` | `01:00:00` |
| `PT1M` | `01:00` |
| `PT1H2M3S` | `01:02:03` |
| `PT0S` | `00:00` |
| vide, `PT`, `1H2M` | `N/A` |

Le choix `PT0S => 00:00` suit explicitement le cahier des charges. L’état `live` ne doit pas être déduit d’une durée nulle : un futur modèle de données doit exploiter les champs API dédiés et distinguer `live`, `upcoming` et VOD.

La regexp ne couvre volontairement que la forme YouTube entière `PT...` prévue par P0-02. Si une source API réelle renvoie des durées avec jours ou composantes fractionnaires, il faudra étendre le contrat dans une issue dédiée plutôt que d’accepter silencieusement une forme non testée.

## 6. Tests exécutés

```bash
cd /home/ubuntu/TCL-Youtube-Link
tclsh tests/p0-02-duration-regression.tcl
tclsh tests/p0-01-date-regression.tcl
git diff --check -- Youtube-Link.tcl
```

Résultats : **P0-02 : 8 passés, 0 échec ; P0-01 : 4 passés, 0 échec ; contrôle de diff sans erreur**. Les tests sont hors réseau et simulent Eggdrop, HTTP, JSON et `clock::iso8601`. Une validation finale sous Eggdrop 1.9.x avec une clé dédiée reste nécessaire avant release.

## 7. Ordre recommandé des corrections suivantes

| Ordre | Chantier | Motif |
---:|---|---|
| 1 | P0-03 | Retirer la clé du code et interdire son exposition. |
| 2 | P0-04 | Normaliser erreurs, cleanup HTTP, TLS et réponses API. |
| 3 | P0-05 | Modèle de données, champs optionnels, sortie IRC sûre et suppression du code mort. |
| 4 | P0-06 | Isoler état utilisateur/salon, bornes et cache. |
| 5 | Ticket `unload` à créer ou rattacher | Corriger réellement les `unbind` et le rechargement. |
| 6 | P0-07 | Étendre la CI avec tests de chargement, rehash et fixtures API. |

## Références

[1]: https://github.com/ZarTek-Creole/TCL-Youtube-Link/blob/develop/Youtube-Link.tcl "Script TCL-Youtube-Link"
[2]: https://docs.eggheads.org/using/tcl-commands.html "Eggdrop Tcl Scripting Reference"
[3]: https://www.tcl-lang.org/man/tcl8.6.13/TclCmd/regexp.htm "Tcl 8.6 — regexp"
[4]: https://www.tcl-lang.org/man/tcl8.6.13/TclCmd/clock.htm "Tcl 8.6 — clock"
[5]: https://developers.google.com/youtube/v3/docs/videos "YouTube Data API — videos resource"
[6]: https://developers.google.com/youtube/v3/docs/search/list "YouTube Data API — search.list"
[7]: https://www.rfc-editor.org/rfc/rfc2812#section-2.3.1 "RFC 2812 — IRC message format"

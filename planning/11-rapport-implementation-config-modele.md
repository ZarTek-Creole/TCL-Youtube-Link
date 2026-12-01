# Rapport d’implémentation — configuration externe et modèle vidéo défensif

**Projet :** TCL-Youtube-Link v3  
**Date d’exécution :** 30 novembre 2026  
**État de l’environnement :** copie restaurée sans répertoire `.git`; aucun commit local n’a pu être vérifié ou créé.

## 1. Divergence de numérotation

Le contexte hérité nomme la séparation de configuration « P0-04 », tandis que la roadmap restaurée (`planning/03-roadmap-et-backlog-v3.md`) la nomme **P0-03**, réserve **P0-04** au client HTTP et nomme le modèle vidéo **P0-05**. Ce rapport suit la roadmap restaurée comme référence canonique :

- **P0-03 fonctionnel :** configuration externe et refus de démarrage sans configuration valide ;
- **P0-04 déjà présent dans la copie :** client HTTP défensif, normalisation des erreurs et cleanup testés par 6 cas ;
- **P0-05 partiellement implémenté :** modèle vidéo défensif et suppression des accès par indices dans la recherche et l’annonce de lien.

## 2. Modifications livrées

### Configuration

- Ajout de `Youtube-Link.conf.example`, complet et sans clé réelle.
- Ajout de `.gitignore` pour `Youtube-Link.conf` et les fichiers secrets.
- Ajout de `::YouTubeLink::LoadConfig`, résolu relativement au répertoire réel du script (et non au fichier appelant).
- Refus avant bind si le fichier est absent, si `API(Key)` est vide ou vaut `<YOUR_API_KEY>`, si les bornes numériques sont invalides ou si un template contient CR/LF.
- Les valeurs par défaut non sensibles restent sûres dans le code ; la clé API est vide dans le code et doit venir de la configuration locale.
- README mis à jour pour l’installation, les permissions et la migration.

### Modèle de données

Ajout de `::YouTubeLink::video::value` et `::YouTubeLink::video::fromApiItem`. Le modèle fournit toujours les champs suivants : `id`, `title`, `channel`, `published`, `duration`, `views`, `thumbnail` et `state`. Les champs absents prennent une valeur sûre (`N/A`, chaîne vide ou `0`) et les états `live`/`upcoming` sont conservés ; toute autre valeur devient `vod`.

La recherche transmet maintenant `type=video`, ne demande plus `maxResults + 1`, et lit `id.videoId` et `snippet.title` via dictionnaires défensifs. Le handler de lien passe par le modèle au lieu d’accéder aux détails par indices.

## 3. Vérifications exécutées

```bash
cd /home/ubuntu/TCL-Youtube-Link
for test in \
  tests/p0-01-date-regression.tcl \
  tests/p0-02-duration-regression.tcl \
  tests/p0-03-api-regression.tcl \
  tests/p0-04-config-model-regression.tcl; do
  tclsh "$test"
done
```

Résultat vérifié : **23 tests passés, 0 échec** (4 + 8 + 6 + 5), sous Tcl 8.6.14, sans réseau et sans clé réelle.

Le test de configuration vérifie :

1. fichier absent : `LoadConfig` retourne `0` et aucun bind n’est installé ;
2. placeholder : refus et absence du placeholder dans le journal ;
3. clé factice : chargement accepté ;
4. item API incomplet : modèle complet et sûr ;
5. état `live` : conservation dans le modèle.

## 4. Limites explicitement restantes

- La recherche effectue encore une requête `videos.list` par résultat lorsqu’un template demande les métadonnées enrichies. Le regroupement des IDs en une seule requête relève encore de la fin de P0-05/P0-06 et n’est pas déclaré livré ici.
- `Script:Unload` journalise toujours `unbind` sans exécuter la commande `unbind`. Ce risque de rehash doit être traité dans un chantier dédié avec un double Eggdrop réaliste.
- Le rendu utilise encore `subst` et les accès globaux `YTDB`; le renderer whitelisté, le cache TTL et l’isolation par utilisateur restent à traiter.
- Le dossier restauré n’est pas un dépôt Git. Les anciens rapports mentionnant des branches ou commits sont donc des informations héritées non vérifiables dans cette instance ; aucune publication GitHub ni clôture d’issue n’a été effectuée.

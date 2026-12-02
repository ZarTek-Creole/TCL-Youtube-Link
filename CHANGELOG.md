# Changelog

## Unreleased — modernisation v3

- Correction du formatage des dates et durées YouTube.
- Client HTTP/API défensif avec nettoyage garanti des tokens.
- Connexions HTTPS sans forçage de TLS 1.0, pour permettre la négociation TLS moderne.
- Configuration externe obligatoire et clé API absente du code.
- Modèle vidéo défensif pour les réponses API partielles.
- Nettoyage réel des bindings lors de l’unload.
- Journaux débarrassés des contrôles IRC.
- Unicode conservé dans les journaux et annonces ; seuls les contrôles C0/C1 sont supprimés.
- État de recherche isolé par utilisateur et salon, borné et expirant.
- Renderer IRC whitelisté, non évalué par Tcl et limité en octets.
- Payload IRC complet borné, préfixe compris, avec découpage UTF-8 sûr des résultats.
- Requêtes de détails vidéo regroupées pour réduire le quota.
- Extraction des formats `watch`, `youtu.be`, `shorts`, `embed` et `youtube-nocookie`.
- Suite de régression Tcl et workflow GitHub Actions hors réseau.

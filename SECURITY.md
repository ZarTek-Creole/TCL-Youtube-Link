# Politique de sécurité

## Signalement

Ne publiez pas de clé API, token, mot de passe ou donnée sensible dans une issue publique. Pour une vulnérabilité, contactez le mainteneur par un canal privé indiqué dans le profil du dépôt et fournissez une description reproductible, l’impact, les versions concernées et une proposition de mitigation.

## Secrets

La clé YouTube doit être stockée uniquement dans `Youtube-Link.conf`, avec des permissions restrictives :

```bash
chmod 600 Youtube-Link.conf
```

Le fichier réel est ignoré par Git. Utilisez exclusivement des valeurs factices dans les tests.

## Limites

Le script utilise uniquement l’API YouTube Data v3 pour rechercher et afficher des métadonnées. Il ne télécharge pas de contenu et ne fournit pas d’extraction audio.

Les connexions HTTPS ne forcent pas TLS 1.0 : le package Tcl `tls` négocie la version moderne disponible avec le serveur distant.

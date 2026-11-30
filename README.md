<span class="badge-opencollective"><a href="https://github.com/ZarTek-Creole/DONATE" title="Donate to this project"><img src="https://img.shields.io/badge/open%20collective-donate-yellow.svg" alt="Open Collective donate button" /></a></span>
[![GPL-2.0][license-shield]][license]

[license]: ./LICENSE
[license-shield]: https://img.shields.io/badge/License-GPL%202.0-blue.svg
- [Auteur](#auteur)
- [Pre-requis](#pre-requis)
- [Website](#website)
- [Support](#support)
- [Docs](#docs)
  - [Téléchargement](#téléchargement)
  - [Installation & Configuration](#installation--configuration)
- [Configuration des salons](#configuration-des-salons)
  - [Par Flags](#par-flags)
    - [Activation sur un salon spécifique](#activation-sur-un-salon-spécifique)
    - [Activation sur tous les salons](#activation-sur-tous-les-salons)
  - [Par liste de salon](#par-liste-de-salon)
    - [Activation sur certains salons](#activation-sur-certains-salons)
    - [Activation sur tous les salons](#activation-sur-tous-les-salons-1)
- [Donation](#donation)
- [Thank's](#thanks)
- [Contributeurs](#contributeurs)
- [Documentation du code](#documentation-du-code)

![image](https://user-images.githubusercontent.com/11725850/119846268-4699e100-bf0a-11eb-80f1-7cf5c7fbb5bc.png)

# Auteur
ZarTek-Creole @ github.com/ZarTek-Creole

# Pre-requis
* eggdrop min v1.9.x
* package tcl min v8.6
* package tls min v1.7.11
* package http min v2.8.9
* package json min v1.3
* package clock::iso8601 min v0.1

# Website
Site internet officiel du script TCL-Youtube
* github.com/ZarTek-Creole/TCL-Youtube-Link

# Support
Si vous avez des remarques, des suggestions, des idées, des bogues vous pouvez me les faire parvenir via le formulaire issue:
* github.com/ZarTek-Creole/TCL-Youtube-Link/issues

# Docs
## Téléchargement
Utiliser la methode git, elle vous permet par la suite de mettre a jour le script facilement
```
git clone https://github.com/ZarTek-Creole/TCL-Youtube-Link /home/<eggdrop>/scripts/
```
## Installation & Configuration
Verifier que le repertoire ce trouve bien dans le repertoire `scripts/` de votre eggdrop.

Copiez `Youtube-Link.conf.example` vers `Youtube-Link.conf`, puis éditez uniquement ce dernier fichier :

```
cp Youtube-Link.conf.example Youtube-Link.conf
chmod 600 Youtube-Link.conf
```

Renseignez `API(Key)` avec une clé dédiée obtenue depuis la console Google Cloud
(https://console.cloud.google.com/apis/api/youtube.googleapis.com/overview). Ne
commitez jamais `Youtube-Link.conf` : le script refuse de démarrer sans ce fichier
ou avec la valeur `<YOUR_API_KEY>`.

Ajouter dans votre fichier eggdrop.conf le script:

```
source scripts/TCL-Youtube-Link/Youtube-Link.tcl
```

Le fichier de configuration doit se trouver à côté de `Youtube-Link.tcl`. Après
une modification, rehashez ou redémarrez Eggdrop ; un fichier absent ou invalide
est refusé avant l'installation des binds.
# Configuration des salons
## Par Flags
### Activation sur un salon spécifique
```
.chanset #channel +youtube
```
### Activation sur tous les salons
```
.chanset * +youtube
```
## Par liste de salon

### Activation sur certains salons
```
set Channels(Allow)     "#channel1  #channel2"
```

### Activation sur tous les salons
```
set Channels(Allow)		"*"
```

Rehasher ou redemmarer votre eggdrop.

# Tests

Les tests sont hors réseau et n'utilisent aucune clé API réelle. Depuis la
racine du projet :

```
tests/run.sh
```

Le runner retourne un code non nul dès qu'un harnais échoue ou rapporte un
nombre de tests en échec différent de zéro. La même commande est exécutée par
GitHub Actions sur les push et les pull requests.

# Donation
Si le script ou le travail accompli vous plaît, vous pouvez faire une don pour encourager :
* https://ko-fi.com/zartek
* github.com/ZarTek-Creole/DONATE

# Thank's
Merci aux differentes personnes qui ont permis la realisation du script:

Nom | participation | url
---------|----------|---------
m00nie | base code | www.m00nie.com
Imhotep | ask and details	| www.eggdrop.fr
CrazyCat | community french and help of eggdrop | https://www.eggdrop.fr
MenzAgitat | tips/toolbox | https://www.boulets.oqp.me/

# Contributeurs
Toute contribution est la bienvenue

Voir [CONTRIBUTING.md](CONTRIBUTING.md) pour les tests et les pull requests.
Les signalements sensibles sont décrits dans [SECURITY.md](SECURITY.md).

# Documentation du code
https://zartek-creole.github.io/TCL-Youtube-Link/

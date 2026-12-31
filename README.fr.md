<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.

   Copyright (C) 2026  VD171
   SPDX-License-Identifier: Apache-2.0

   Licensed under the Apache License, Version 2.0; you may obtain a copy at
   http://www.apache.org/licenses/LICENSE-2.0

   Site           : https://vd171.ru
   Site           : https://vd.priv8.ru
   Site           : https://vd171.github.io/VD-Modules/
   Source         : https://github.com/VD171/VD-dropbear
   GitHub         : @VD171 https://github.com/VD171
   XDA-Developers : @VD171 https://xdaforums.com/m/vd171.4699873/
   XDA thread     : https://xdaforums.com/t/VD-Dropbear.4808524/
   Telegram       : @VD_Priv8 https://t.me/VD_Priv8
   Channel        : @Priv8_VD https://t.me/Priv8_VD
   Discord        : @VD.Priv8 https://discord.com/users/1296831918989639721
   E-mail         : vd.priv8@pm.me
  ======================================================================
-->

<p align="center">
  <img src="module/webroot/assets/logo-wordmark.svg" alt="VD Dropbear" width="320">
</p>

# VD Dropbear

<p align="center">
  <a href="https://github.com/VD171/VD-dropbear/releases/latest"><img src="https://img.shields.io/github/v/release/VD171/VD-dropbear?label=release&color=36e86a" alt="Release"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0-1a7f37" alt="License"></a>
  <a href="https://github.com/VD171/VD-dropbear/releases"><img src="https://img.shields.io/github/downloads/VD171/VD-dropbear/total?label=downloads&color=8250df" alt="Downloads"></a>
  <a href="https://github.com/VD171/VD-dropbear/stargazers"><img src="https://img.shields.io/github/stars/VD171/VD-dropbear?color=d29922" alt="Stars"></a>
</p>

<p align="center">
  <a href="https://github.com/VD171/VD-dropbear/releases">Releases</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/fr-Home">Wiki</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/fr-USER-GUIDE">Guide de l'utilisateur</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/fr-CONFIGURATION">Configuration</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/fr-ARCHITECTURE">Architecture</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/fr-AI-AGENTS">Agents IA</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="https://xdaforums.com/t/VD-Dropbear.4808524/">XDA thread</a>
</p>

> **Languages:** [English](README.md) · [العربية](README.ar.md) · [Čeština](README.cs.md) · [Deutsch](README.de.md) · [Español](README.es.md) · [فارسی](README.fa.md) · Français · [हिन्दी](README.hi.md) · [Bahasa Indonesia](README.id.md) · [Italiano](README.it.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Nederlands](README.nl.md) · [Polski](README.pl.md) · [Português](README.pt.md) · [Русский](README.ru.md) · [Svenska](README.sv.md) · [ไทย](README.th.md) · [Türkçe](README.tr.md) · [Українська](README.uk.md) · [Tiếng Việt](README.vi.md) · [中文](README.zh.md)

**Un serveur SSH [Dropbear](https://matt.ucc.asn.au/dropbear/) autonome et entièrement configurable**,
empaqueté comme module KernelSU / APatch / Magisk. Il démarre tout seul et ne dépend d'aucun autre module.

> ⚠️ **Par défaut, une connexion ouvre un shell ROOT complet.** Traitez cela comme les clés de
> l'appareil : préférez les clés publiques aux mots de passe, et gardez le port hors de l'Internet public.

## Captures d'écran

<p align="center">
  <img src="screenshots/status.png" width="24%" alt="Status"> <img src="screenshots/settings.png" width="24%" alt="Settings"> <img src="screenshots/keys.png" width="24%" alt="Keys"> <img src="screenshots/passwords.png" width="24%" alt="Passwords">
</p>

## Pourquoi

Le moyen intégré d'Android pour obtenir un shell sur son propre téléphone, c'est ADB (débogage USB),
et l'activer est intrusif et vous trahit. `adb_enabled` et `development_settings_enabled` sont des
réglages lisibles par tout le monde : n'importe quelle application, SDK ou bibliothèque antifraude /
RASP peut les lire, la connexion est journalisée, et il n'existe aucun moyen pris en charge de cacher
qu'ADB est, ou a déjà été, activé. Cette exposition vous suit même sur un téléphone d'origine et non
rooté : pour obtenir un shell, vous devez l'annoncer.

VD Dropbear est l'alternative privée. Sur un appareil rooté, il vous donne un vrai serveur SSH : shell
root, SFTP et rsync sur le réseau, sans le signe révélateur `adb_enabled`, sans drapeau de débogage
USB, avec une bannière qui masque la version, et avec des identifiants que vous contrôlez.
Votre accès reste le vôtre, au lieu d'un drapeau « je suis en cours de débogage » lisible globalement
que tout ce qui se trouve sur l'appareil peut lire.

## Fonctionnalités

- **Un seul démon, toujours.** Il démarre au boot et depuis le bouton **Action** du gestionnaire, et
  vous pouvez le **démarrer / arrêter / redémarrer** depuis la WebUI à tout moment, jamais plus d'une
  instance.
- **Tout est configurable** depuis la WebUI (ou `/data/adb/vddropbear/config`) :
  - le port, et le bind sur loopback / toutes / IPv4 / IPv6 / adresses précises
  - **démarrer avant le premier déverrouillage (BFU) ou seulement après (AFU)**, un unique
    interrupteur
  - authentification par clé publique et/ou mot de passe, nombre maximal de tentatives d'authentification
  - shell de connexion, `HOME`, environnement supplémentaire
  - délai d'inactivité, keepalive, fenêtre de réception
  - redirection de ports locale / distante et gateway ports (tout **désactivé** par défaut)
  - type de clé d'hôte (ed25519 / ecdsa)
- **Bannière de version masquée.** Le protocole SSH exige *une* bannière, elle ne peut donc pas être
  supprimée, mais VD Dropbear la remplace par une bannière qui n'indique ni le serveur ni sa
  version. L'échange de clés permet encore de reconnaître un Dropbear, cela masque donc la version, pas le
  logiciel.
- **Secrets stockés judicieusement** (voir [Modèle de sécurité](#modèle-de-sécurité)).
- **Apportez vos propres identifiants.** Ajoutez des clés autorisées et des comptes à mot de passe. Une
  connexion s'exécute en tant que le compte avec lequel vous vous authentifiez : **root** par défaut, ou un
  compte Android de moindre privilège (`shell`, `system`) avec un mot de passe. La connexion par clé ne fonctionne que pour root. La WebUI demande un mot de passe d'au moins 12 caractères
  et ne le stocke jamais en clair.
- **Transfert et synchronisation de fichiers intégrés.** Le paquet livre `sftp-server`, `scp` et
  `rsync`, de sorte que SFTP, sshfs, les clients graphiques et les sauvegardes fonctionnent tous par
  la même connexion.
- **SSH par USB, sans ADB.** Activez le partage de connexion USB et liez le démon à l'adresse USB : la même session par le câble, plus rapide et plus stable que le wifi pour les gros transferts.
- **Tout appareil et tout émulateur.** `arm64-v8a`, `armeabi-v7a`, `x86`, `x86_64`. Le démon est compilé pour Android 7.0 et versions ultérieures, les outils de transfert de fichiers pour Android 9.
- **WebUI localisée et personnalisable.** L'interface parle 22 langues (avec prise en charge de
  l'écriture de droite à gauche pour l'arabe et le persan), avec les thèmes **Système / Sombre /
  Clair** et une échelle d'interface réglable. Chaque choix est mémorisé sur l'appareil, le tout sous
  **Interface**, dans l'onglet **Paramètres**.

## Agents IA

Un point d'accès SSH permanent transforme votre téléphone en quelque chose qu'un **agent IA autonome
peut piloter directement**. Tout agent capable de conduire un shell ou une connexion SSH (Claude
Code, aider, un script avec un LLM dans la boucle, votre propre automatisation) obtient une vraie
session root sur l'appareil, par le réseau, sans câble USB et sans aucun des drapeaux de débogage
révélateurs d'ADB. L'agent voit un shell normal, à la manière de Linux, et peut :

- lire et modifier des fichiers, basculer des réglages et gérer modules, paquets et services ;
- trier des journaux, récupérer des artefacts et exécuter des diagnostics ou de l'analyse forensique à la demande ;
- déplacer et synchroniser des fichiers dans les deux sens via `scp` / `sftp` / `rsync`, pour des sauvegardes, migrations ou provisionnements ;
- piloter toute une flotte d'appareils rootés depuis un seul endroit, chacun joignable par sa propre clé.

Parce que le projet est conçu pour être **compatible avec l'IA** (un fichier de configuration
documenté, un [contrat d'environnement](patches/README.md) d'exécution explicite, des chemins
prévisibles et un état en texte clair), un agent peut découvrir comment l'utiliser sans deviner.

> **Root par défaut, alors traitez-le comme du root.** Une connexion par défaut arrive en root, et vous
> pouvez aussi vous connecter avec un compte de moindre privilège (`shell`, `system`), voir
> l'avertissement ci-dessous. Quand vous confiez l'accès à un agent, donnez-lui son propre identifiant
> (pas votre clé personnelle) et limitez les binds aux réseaux auxquels vous faites confiance (une adresse
> VPN, ou loopback quand l'agent tourne sur l'appareil lui-même, jamais l'internet ouvert). Pour limiter sa portée, pointez-le vers un compte de moindre privilège comme
> `shell`, qui exige la connexion par mot de passe. Sinon, laissez l'authentification par mot de passe
> désactivée. Retirer une clé bloque les nouvelles connexions, et **Arrêter** dans la WebUI ferme aussi toutes
> les sessions ouvertes.

## Installation

Flashez le zip du module dans le gestionnaire KernelSU, APatch ou Magisk (ou en ligne de commande avec
`ksud module install` / `apd module install`) et redémarrez, car c'est à ce moment que le gestionnaire l'active. Ouvrez
ensuite sa **WebUI**, réglez le port et ajoutez vos clés. Magisk n'a pas de WebUI propre : ouvrez la page avec une application qui
héberge les WebUI des modules, comme KsuWebUIStandalone ou WebUI X.

## Modèle de sécurité

### Où vivent les secrets : BFU vs AFU

`/data/adb` est un stockage **chiffré par appareil (DE)** : il est déchiffré *avant* que
l'utilisateur déverrouille le téléphone (Before First Unlock), donc tout ce qui s'y trouve est lisible
avant le déverrouillage. `/data/misc_ce` est **chiffré par identifiants (CE)** : Android le garde
chiffré jusqu'à ce que l'utilisateur déverrouille (After First Unlock).

- **Mode AFU (par défaut, `START_IN_BFU=0`) :** le démon attend le déverrouillage et lit sa clé
  d'hôte, `authorized_keys` et les hachages de mots de passe depuis le stockage CE. Protection
  maximale, SSH ne fonctionne qu'après que l'appareil a été déverrouillé une fois depuis le boot.
- **Mode BFU (`START_IN_BFU=1`) :** le démon démarre avant le déverrouillage pour que vous puissiez vous
  connecter en SSH tôt (par exemple, pour déverrouiller l'appareil à distance). Ses secrets vivent
  alors sur le stockage DE et sont lisibles avant le déverrouillage, un compromis délibéré et
  documenté. Ne l'activez que si vous avez besoin de SSH avant le déverrouillage.

Changer de mode dans la WebUI déplace les clés, les mots de passe et la clé d'hôte vers l'autre stockage, de
sorte que rien de lisible ne reste derrière. Si vous modifiez le fichier de configuration à la main, déplacez-les
vous-même.

Nous n'ajoutons délibérément **pas** notre propre chiffrement par-dessus CE : il est déjà chiffré avec
l'identifiant de l'utilisateur, et superposer un autre chiffrement nécessiterait une clé qui doit
vivre quelque part (sur DE elle serait exposée, la dériver de l'identifiant de l'utilisateur ne fait
que réimplémenter CE). Cela donnerait un faux sentiment de sécurité, pas une protection réelle.

### Mots de passe

La connexion par mot de passe est **désactivée par défaut**, car une connexion est root par défaut et les clés
sont bien plus sûres. Quand vous définissez malgré tout un mot de passe, la WebUI demande au moins 12 caractères
et ne stocke qu'un hachage, jamais de texte en clair.

## Compilation

Le binaire du serveur est compilé à partir de l'**upstream
[mkj/dropbear](https://github.com/mkj/dropbear)** avec un petit jeu de correctifs auditables (voir
[`patches/`](patches/)) : une chaîne d'identité neutre/configurable, des chemins pilotés par la
configuration pour `authorized_keys` et le fichier de mots de passe, un correctif de home de session
et de shell de connexion, `/system/bin/sh` accepté comme shell de connexion sur Android, et un guillemet
échappé dans un `command="..."` d'`authorized_keys` qui ne termine plus la liste d'options. En plus : le dossier des outils intégrés, remis comme descripteur ouvert à une session qui n'est pas root et ne peut pas entrer dans `/data/adb`. Les binaires sont recompilés localement avec `scripts/build.sh` et commités, avec
leur sha256 dans `module/bin/PROVENANCE.json`, que la CI vérifie avant d'assembler le zip. Voir [`.github/workflows/`](.github/workflows/) et
[`CONTRIBUTING.md`](CONTRIBUTING.md).

## Mises à jour incrémentielles (VDLU)

VD Dropbear embarque le moteur **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate) (VDLU)** (intégré dans `module/vdlu/`) : le module se met à jour lui-même en ne récupérant que les fichiers modifiés (blobs adressés par contenu + un `manifest.json` signé), au lieu de retélécharger tout le `.zip`. Profil **Hardened** : la signature ed25519 est obligatoire et les downgrades sont bloqués, le `.zip` complet reste valide comme solution de repli.

- **Activé par défaut :** il vérifie le flux signé et installe ce qui a changé au démarrage (en arrière-plan, sans jamais le bloquer) et quand vous ouvrez la WebUI. Les deux interrupteurs se trouvent dans l'onglet **Mises à jour**.
- **LIVE** (sans redémarrage) : les fichiers sont remplacés sur place. Un no-op quand aucun flux n'est joignable.
- **État** dans `/data/adb/vddropbear/vdlu/`, hors du module : les réglages et les téléchargements survivent à un reflash, une mise à jour en cours non.
- **WebUI :** un panneau **Mises à jour** avec un toast de progression et une annulation, une politique réseau et un mode silencieux.

## Documentation

<!-- vd-docs -->
- **[Wiki](https://github.com/VD171/VD-dropbear/wiki/fr-Home)** : la documentation complète, consultable en ligne.
- **[Guide de l'utilisateur](https://github.com/VD171/VD-dropbear/wiki/fr-USER-GUIDE)** : installation, clés, mots de passe, connexion, transfert de fichiers, BFU/AFU.
- **[Configuration](https://github.com/VD171/VD-dropbear/wiki/fr-CONFIGURATION)** : chaque réglage, avec ses valeurs par défaut.
- **[Architecture](https://github.com/VD171/VD-dropbear/wiki/fr-ARCHITECTURE)** et **[Structure des fichiers](https://github.com/VD171/VD-dropbear/wiki/fr-FILE-STRUCTURE)** : comment fonctionnent le module et le démon, et où se trouve chaque chose.
- **[Agents IA](https://github.com/VD171/VD-dropbear/wiki/fr-AI-AGENTS)** : utiliser un agent autonome par SSH, en toute sécurité.
- **[Compilation](https://github.com/VD171/VD-dropbear/wiki/fr-BUILDING)** : la compilation, et l'histoire du crypt()/compilation croisée sous Android.
- **[Contribuer](CONTRIBUTING.md)** et **[Sécurité](SECURITY.md)**.
- **[Changelog](CHANGELOG.md)** et **[Code de conduite](CODE_OF_CONDUCT.md)**.

Chaque page du wiki est aussi traduite dans chacune des langues du sélecteur ci-dessus, les mêmes sources se trouvent sous [`docs/`](docs/).
<!-- /vd-docs -->

## Voir aussi

- **[COPG-VD](https://github.com/VD171/COPG-VD)**: usurpation globale de l'empreinte de l'appareil, pour tout l'appareil avec une portée par application et une WebUI.
- **[VDBackup](https://github.com/VD171/VD-Backup)**: sauvegarde et restauration complètes des applications et des données en root, entièrement pilotées depuis une WebUI.
- **[VDGoogle](https://github.com/VD171/VD-Google)**: vos services Google (RCS, Wallet, attestations Play Integrity), lus sur votre appareil via root.
- **[VDInstaller](https://github.com/VD171/VD-Installer)**: un installateur root par sideload sans friction pour les APK uniques, par lots et scindés, avec un commutateur pour le vérificateur Play Protect et l'usurpation de la source d'installation.
- **[VDInfos](https://github.com/VD171/VD-Infos)**: un débogueur de méthodes pour l'appareil qui lit chaque élément via toutes les méthodes capables de le lire et les compare côte à côte.
- **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate)**: un moteur d'auto-mise à jour incrémentale et sans flash, intégré aux modules KernelSU, APatch et Magisk.
- **[VDModules](https://github.com/VD171/VD-Modules)**: le foyer et le catalogue de l'écosystème Android de VD171.
- **[@VictorGabriel7Dev/build.prop](https://github.com/VictorGabriel7Dev/build.prop)**: un jeu de données d'empreintes `build.prop` de Pixel (fork de [@T3SL4](https://github.com/0x11DFE)).
- **[@VictorGabriel7Dev/mtproto-store](https://github.com/VictorGabriel7Dev/mtproto-store)**: utilisez Telegram comme stockage d'objets depuis un petit CLI Go.

## Contacts

- https://vd171.ru
- https://vd.priv8.ru
- https://vd171.github.io/VD-Modules/
- **Telegram:** @VD_Priv8 https://t.me/VD_Priv8
- **Channel:** @Priv8_VD https://t.me/Priv8_VD
- **Discord:** @VD.Priv8 https://discord.com/users/1296831918989639721
- **E-mail:** vd.priv8@pm.me
- **XDA-Developers:** @VD171 https://xdaforums.com/m/vd171.4699873/
- **XDA thread:** https://xdaforums.com/t/VD-Dropbear.4808524/
- **GitHub:** @VD171 https://github.com/VD171

## Licence

Le code propre à VD Dropbear est sous **Apache-2.0**, voir [LICENSE](LICENSE). Le module embarque aussi
des binaires tiers : [Dropbear](https://matt.ucc.asn.au/dropbear/) (style MIT), les `sftp-server` et
`scp` d'OpenSSH (BSD), et `rsync` (GPL-3.0), chacun sous sa propre licence, voir
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md), y compris la manière dont nous respectons la GPL pour
rsync. Notre code Apache-2.0 n'en est pas affecté (le binaire GPL est simplement agrégé, pas lié).

## Marques

VD Dropbear est un projet indépendant et non officiel, ni affilié à un tiers ni approuvé par un tiers.
« Android » est une marque de Google LLC. « SSH » est une marque déposée de SSH Communications
Security. VD Dropbear s'exécute entièrement sur votre appareil.

## Étiquettes

`SSH` `Dropbear` `KernelSU` `Magisk` `APatch` `root` `sshd` `remote-access` `openssh-alternative` `Android` `BFU` `VD-dropbear`

---

📣 **Rejoignez le canal pour les mises à jour :** @Priv8_VD https://t.me/Priv8_VD

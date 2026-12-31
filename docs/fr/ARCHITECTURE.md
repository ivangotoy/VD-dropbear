<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   Architecture.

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

> **Languages:** [English](../ARCHITECTURE.md) · [العربية](../ar/ARCHITECTURE.md) · [Čeština](../cs/ARCHITECTURE.md) · [Deutsch](../de/ARCHITECTURE.md) · [Español](../es/ARCHITECTURE.md) · [فارسی](../fa/ARCHITECTURE.md) · Français · [हिन्दी](../hi/ARCHITECTURE.md) · [Bahasa Indonesia](../id/ARCHITECTURE.md) · [Italiano](../it/ARCHITECTURE.md) · [日本語](../ja/ARCHITECTURE.md) · [한국어](../ko/ARCHITECTURE.md) · [Nederlands](../nl/ARCHITECTURE.md) · [Polski](../pl/ARCHITECTURE.md) · [Português](../pt/ARCHITECTURE.md) · [Русский](../ru/ARCHITECTURE.md) · [Svenska](../sv/ARCHITECTURE.md) · [ไทย](../th/ARCHITECTURE.md) · [Türkçe](../tr/ARCHITECTURE.md) · [Українська](../uk/ARCHITECTURE.md) · [Tiếng Việt](../vi/ARCHITECTURE.md) · [中文](../zh/ARCHITECTURE.md)

---

# Architecture

VD Dropbear est un module KernelSU / APatch / Magisk qui exécute exactement un démon SSH Dropbear,
piloté entièrement par la configuration. Rien du serveur SSH n'est codé en dur pour un appareil précis ;
tout ce qui est spécifique est de la configuration à l'exécution ou un secret.

## Les pièces

- `module/common/vddropbear.sh`, la bibliothèque centrale : charger la configuration (avec des valeurs
  par défaut intégrées et sûres), résoudre le magasin de secrets, garantir une clé d'hôte, construire le
  vecteur d'arguments de Dropbear et gérer une unique instance du démon (start / stop / status /
  restart).
- `module/service.sh` : point d'entrée au démarrage. Respecte la politique de démarrage BFU/AFU, en
  mode AFU, il attend que le stockage chiffré par identifiants se déverrouille sans bloquer le démarrage.
- `module/action.sh`, le bouton **Action** du gestionnaire : démarrer le démon, ou indiquer son état s'il est déjà en marche. Il ne lit jamais
  stdin et détache le démon dans sa propre session, de sorte que le gestionnaire ne se fige pas.
- `module/common/vddb-webui.sh` + `module/webroot/index.html` : le backend et la page de la WebUI.
- `patches/` : de petits correctifs auditables appliqués à Dropbear upstream au moment de la compilation.
- `scripts/build.sh`, `scripts/build-bundles.sh` : la compilation. `.github/workflows/release.yml` : un
  déclenchement manuel qui recompile les binaires, prouve qu'ils correspondent à ceux qui sont commités, zippe
  l'arbre et publie la release. C'est la release de l'upstream ; celles de ce fork viennent de `.forgejo/module-ci.sh` et `.forgejo/module-ci.conf`, les workflows GitHub ne s'exécutent pas ici.

## Cycle de vie du démon (instance unique)

`vddb_start` charge la configuration, garantit l'existence d'une clé d'hôte, arrête tout
listener en cours, lance un unique démon et attend qu'il soit opérationnel. Chaque session ouverte est un fork du
listener portant le même nom de processus, le listener est donc identifié par son fichier pid. Un redémarrage ne
remplace que le listener et les sessions ouvertes survivent, tandis que `vddb_stop_all` (le bouton **Arrêter** de
la WebUI, ou `ENABLED=0`) les ferme aussi. Quand une configuration qui n'a jamais démarré échoue, le démon est relancé avec les réglages de lancement de la dernière qui a
fonctionné (`config.good`), aussi bien au démarrage que depuis Action et la WebUI. Le binaire est livré sous le nom `vddropbear`, de sorte que son nom de
processus correspond exactement à `pgrep -x` (le `mksh` d'Android n'a pas `exec -a`). Il est lancé avec
`setsid` pour se détacher du groupe de processus de l'appelant : c'est ce qui empêche l'Action du
gestionnaire de se bloquer.

`setsid` n'a jamais couvert les cgroups, et cette lacune était une vraie régression : le bouton Action
et la WebUI s'exécutent dans l'app du gestionnaire, de sorte qu'un démon lancé depuis l'un ou l'autre
héritait du freezer cgroup de l'app (`/apps/uid_<uid>/pid_<pid>`). Le `CachedAppOptimizer` d'Android
gèle ce cgroup dès qu'il met l'app en cache, et le démon est gelé avec lui alors qu'il tient encore
son socket d'écoute. Les connexions TCP continuent d'aboutir parce que le backlog vit dans le noyau,
mais rien n'appelle `accept()`, si bien que les clients restent bloqués sur
"Connection established ... Local version string" sans erreur d'aucun côté, et `/proc/<pid>/wchan`
indique `do_freezer_trap` au lieu de `do_select`. `vddb_escape_freezer` déplace désormais le shell qui
fait le spawn vers le cgroup racine (que le freezer ne touche jamais) avant le fork, de sorte que le
démon hérite de cette sortie. C'est un no-op au démarrage (déjà sur `/`) et sur les plateformes sans
freezer, ne "simplifiez" pas le spawn en un simple `setsid`.

Un lancement au démarrage de l'appareil qui échoue, ou qui laisse une adresse de `LISTEN_ADDRESSES` non liée, est retenté en arrière-plan, de moins en moins souvent, jusqu'à ce que toutes les adresses soient liées ou que quelqu'un arrête le démon. Les adresses IPv6 ne sont pas vérifiées. Les démarrages et les arrêts ne se chevauchent jamais : un seul verrou met en file la nouvelle tentative du démarrage, le bouton Action et la WebUI. Le journal du démon est ramené à sa partie la plus récente dès qu'il dépasse 1 MiB.

## Le magasin de secrets (CE vs DE, BFU vs AFU)

Les réglages ne sont pas secrets et résident dans un stockage chiffré par appareil
(`/data/adb/vddropbear`), lisible au démarrage. Les secrets (clé d'hôte, `authorized_keys`, hachages de
mots de passe) résident par défaut dans un stockage **chiffré par identifiants**
(`/data/misc_ce/0/vddropbear`), qui ne se déverrouille qu'après authentification de l'utilisateur.
Activer `START_IN_BFU` déplace les secrets vers le stockage chiffré par appareil afin que le démon puisse
s'exécuter avant le premier déverrouillage, au prix de secrets lisibles plus tôt. Quand la WebUI
modifie ce réglage, elle transfère les secrets vers le nouveau magasin et supprime l'ancienne copie.

## Le jeu de correctifs

Le serveur SSH reste Dropbear upstream, nos modifications se limitent à quelques correctifs relisibles
(voir [patches/README.md](../../patches/README.md)) :

- une bannière d'identité neutre, configurable à l'exécution ;
- `authorized_keys` lu depuis un chemin fixé par l'environnement (afin que les clés vivent dans le
  magasin de secrets) ;
- l'authentification par mot de passe contre un fichier de hachage PBKDF2 plutôt que la fonction
  `crypt()`/shadow du système, qui manque à Android (voir [BUILDING.md](BUILDING.md)) ;
- un correctif de home de session et de shell de connexion pour que `HOME_DIR` et `LOGIN_SHELL` prennent
  effet (bionic n'a pas de `/etc/passwd`, donc sans lui le home et le shell de root étaient figés) ;
- `/system/bin/sh` accepté comme shell de connexion sur Android, qui n'a pas de `/etc/shells` ;
- un `\"` échappé dans un `command="..."` d'`authorized_keys` ne termine plus la liste d'options;
- le dossier des outils intégrés, remis comme descripteur ouvert à une session qui n'est pas root et ne peut pas entrer dans `/data/adb`.

## La WebUI

Une page statique dans la WebUI du gestionnaire (KernelSU / APatch / WebUI-X). Elle pilote
`module/common/vddb-webui.sh` via le pont `ksu.exec` : état, start/stop/restart, lecture/écriture de la
configuration, et gestion des clés et des comptes avec mot de passe. Les données traversent le
pont encodées en base64 ou protégées par des guillemets shell, de sorte que le shell ne les interprète jamais, les hachages de mots de passe
sont calculés dans le navigateur avec WebCrypto, si bien que le mot de passe en clair ne quitte jamais la
page.

<!-- doc-footer -->

---

> _Cette documentation a été générée avec Claude (Anthropic) et est maintenue par VD171. Les corrections et améliorations sont les bienvenues, voir [CONTRIBUTING.md](CONTRIBUTING.md)._

<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   User guide.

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

> **Languages:** [English](../USER-GUIDE.md) · [العربية](../ar/USER-GUIDE.md) · [Čeština](../cs/USER-GUIDE.md) · [Deutsch](../de/USER-GUIDE.md) · [Español](../es/USER-GUIDE.md) · [فارسی](../fa/USER-GUIDE.md) · Français · [हिन्दी](../hi/USER-GUIDE.md) · [Bahasa Indonesia](../id/USER-GUIDE.md) · [Italiano](../it/USER-GUIDE.md) · [日本語](../ja/USER-GUIDE.md) · [한국어](../ko/USER-GUIDE.md) · [Nederlands](../nl/USER-GUIDE.md) · [Polski](../pl/USER-GUIDE.md) · [Português](../pt/USER-GUIDE.md) · [Русский](../ru/USER-GUIDE.md) · [Svenska](../sv/USER-GUIDE.md) · [ไทย](../th/USER-GUIDE.md) · [Türkçe](../tr/USER-GUIDE.md) · [Українська](../uk/USER-GUIDE.md) · [Tiếng Việt](../vi/USER-GUIDE.md) · [中文](../zh/USER-GUIDE.md)

---

# Guide de l'utilisateur

VD Dropbear donne à votre appareil rooté un serveur SSH privé. Ce guide vous mène de l'installation à une
connexion fonctionnelle, y compris le transfert de fichiers et le mode avant le premier déverrouillage
(BFU).

> **Une connexion est par défaut un shell root complet.** Préférez les clés aux mots de passe, faites le
> bind uniquement sur des réseaux de confiance, et n'exposez jamais le port à l'Internet ouvert sans
> raison.

## 1. Installer

Flashez le zip du module dans le gestionnaire **KernelSU**, **APatch** ou **Magisk** (ou depuis un shell
avec `ksud module install` / `apd module install`), puis ouvrez la **WebUI** du module.

## 2. Ajouter une clé (recommandé)

Dans la WebUI, sous **Clés autorisées**, collez votre clé publique (`ssh-ed25519 AAAA... you@host`) et
appuyez sur **Ajouter une clé**. Les clés sont la valeur par défaut et la façon la plus sûre d'entrer.

Pour générer une clé sur votre ordinateur, si vous n'en avez pas :

```sh
ssh-keygen -t ed25519 -C "you@host"
cat ~/.ssh/id_ed25519.pub     # paste this into the WebUI
```

## 3. Ou définir un mot de passe

La connexion par mot de passe est désactivée par défaut (une connexion est root par défaut, donc les clés sont
préférées). Pour l'activer, activez **Connexion par mot de passe** dans les réglages, puis sous **Comptes avec mot de passe**
définissez un mot de passe pour l'utilisateur de connexion. Le hachage est calculé dans votre navigateur
avec PBKDF2, le mot de passe lui-même ne quitte jamais la page.

## 4. Choisir un port et où écouter

Sous **Paramètres**, définissez le **Port** et choisissez les binds. Par défaut, VD Dropbear écoute
uniquement sur **loopback**, pour l'atteindre depuis votre LAN ou un VPN, activez les interfaces
voulues. Évitez **Écouter sur toutes les interfaces** sauf si vous comprenez l'exposition que cela implique.

Appuyez sur **Enregistrer et redémarrer** pour appliquer, puis sur **Démarrer** s'il n'est pas déjà en marche.

## 5. Se connecter

```sh
ssh -p 2222 root@<device-ip>
sftp -P 2222 root@<device-ip>
scp -P 2222 file root@<device-ip>:/sdcard/
rsync -e 'ssh -p 2222' -av ./dir/ root@<device-ip>:/sdcard/dir/
```

`sftp-server`, `scp` et `rsync` sont inclus, donc SFTP, `sshfs`, les clients graphiques et les
sauvegardes fonctionnent tous sur la même connexion.

### Se connecter par USB (sans wifi, sans ADB)

Pour des transferts plus rapides et plus stables, sans aucun réseau, atteignez le démon par le câble USB avec le **partage de connexion USB**, sans ADB ni débogage USB :

1. Branchez le câble, puis sur le téléphone activez le **partage de connexion USB** (Paramètres -> Réseau -> Point d'accès et partage de connexion).
2. Le téléphone rejoint un petit réseau USB uniquement, en général à `192.168.42.129`.
3. À l'étape 4 ci-dessus, ajoutez cette adresse à **Liaisons supplémentaires** (`LISTEN_ADDRESSES`) et laissez **toutes les interfaces** désactivé, pour que le démon ne réponde que par le câble.

Connectez-vous ensuite à l'adresse USB plutôt qu'à l'adresse sans fil :

```sh
ssh -p 2222 root@192.168.42.129
scp -P 2222 file root@192.168.42.129:/sdcard/
```

Si `192.168.42.129` n'est pas l'adresse sur votre appareil, vérifiez l'interface USB du téléphone avec `ip addr`.


## 6. Avant le premier déverrouillage (BFU)

Par défaut, le démon démarre uniquement **après** que vous avez déverrouillé l'appareil une fois (AFU),
car ses secrets résident sur un stockage chiffré par identifiants. Si vous avez besoin de SSH **avant**
le premier déverrouillage (par exemple pour déverrouiller un appareil à distance après un redémarrage),
activez **Démarrer avant le premier déverrouillage (BFU)**. Les secrets passent alors sur un stockage chiffré par
appareil, lisible avant le déverrouillage : un compromis délibéré et documenté. Voir
[Modèle de sécurité](../../README.fr.md#modèle-de-sécurité) dans le README.

## 7. Contrôler le démon

- **WebUI :** Démarrer / Arrêter / Redémarrer, et état en direct (en marche, PID, port, mode, empreinte de la host
  key).
- **Bouton Action du gestionnaire :** démarre le démon s'il est arrêté.
- Il démarre aussi automatiquement au boot (sauf si vous le désactivez).

## 8. Personnaliser l'interface

La section **Interface** de l'onglet **Paramètres** adapte la WebUI à vous, sans toucher au démon :

- **Langue.** Choisissez parmi 22 langues. La disposition suit automatiquement les écritures de droite
  à gauche (arabe, persan).
- **Thème.** Basculez entre **Système** (suit l'appareil), **Sombre** et **Clair**.
- **Échelle de l'interface.** Agrandissez ou réduisez toute l'interface pour l'adapter à votre écran.

Chaque choix est enregistré sur l'appareil et appliqué à la prochaine ouverture de la WebUI. Rien de
tout cela ne change la façon dont le démon SSH fonctionne.

## Dépannage

- **Il ne démarre pas.** Vérifiez `/data/adb/vddropbear/state/daemon.log`. Assurez-vous que **Activé au démarrage**
  est activé et qu'une host key a pu être générée.
- **Clé rejetée.** Confirmez que la ligne de la clé publique est exactement celle que propose votre
  client, et que vous vous connectez en tant que `root` : les clés ne connectent qu'en root (`shell` ou `system`
  nécessite un compte à mot de passe).
- **Impossible de se connecter depuis une autre machine.** Vous êtes probablement encore en bind
  uniquement sur loopback : activez l'interface voulue et redémarrez.
- **SFTP/scp échoue mais le shell fonctionne.** Assurez-vous que le `sftp-server` inclus a été livré pour
  votre ABI, l'état de la WebUI montre l'ABI détectée.

<!-- doc-footer -->

---

> _Cette documentation a été générée avec Claude (Anthropic) et est maintenue par VD171. Les corrections et améliorations sont les bienvenues, voir [CONTRIBUTING.md](CONTRIBUTING.md)._

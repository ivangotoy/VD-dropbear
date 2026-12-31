<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   AI agents on your device.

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

> **Languages:** [English](../AI-AGENTS.md) · [العربية](../ar/AI-AGENTS.md) · [Čeština](../cs/AI-AGENTS.md) · [Deutsch](../de/AI-AGENTS.md) · [Español](../es/AI-AGENTS.md) · [فارسی](../fa/AI-AGENTS.md) · Français · [हिन्दी](../hi/AI-AGENTS.md) · [Bahasa Indonesia](../id/AI-AGENTS.md) · [Italiano](../it/AI-AGENTS.md) · [日本語](../ja/AI-AGENTS.md) · [한국어](../ko/AI-AGENTS.md) · [Nederlands](../nl/AI-AGENTS.md) · [Polski](../pl/AI-AGENTS.md) · [Português](../pt/AI-AGENTS.md) · [Русский](../ru/AI-AGENTS.md) · [Svenska](../sv/AI-AGENTS.md) · [ไทย](../th/AI-AGENTS.md) · [Türkçe](../tr/AI-AGENTS.md) · [Українська](../uk/AI-AGENTS.md) · [Tiếng Việt](../vi/AI-AGENTS.md) · [中文](../zh/AI-AGENTS.md)

---

# Les agents IA sur votre appareil

Un point d'accès SSH permanent transforme votre téléphone en quelque chose qu'un **agent IA autonome
peut piloter directement**. Tout agent capable de piloter un shell ou une connexion SSH (Claude Code,
aider, un script avec un LLM dans la boucle, votre propre automatisation) obtient une véritable session
root sur l'appareil, par le réseau, sans câble USB et sans aucun des indicateurs de débogage d'ADB qui
se trahissent eux-mêmes.

Cette page développe l'idée présentée dans le README.

## Pourquoi SSH, et non ADB, pour les agents

ADB se signale lui-même : `adb_enabled` et `development_settings_enabled` sont lisibles par tous, la
connexion est journalisée, et il n'existe aucun moyen pris en charge de cacher que le débogage est (ou a
été) activé. Un agent qui travaille via ADB laisse cette trace sur l'appareil, lisible par n'importe
quelle application ou n'importe quel SDK antifraude. VD Dropbear est l'alternative privée : une connexion
SSH normale, avec des identifiants que vous contrôlez et une bannière qui masque la version.

## Ce qu'un agent peut faire

Au cours d'une seule connexion, un agent voit un shell normal de type Linux et peut :

- lire et modifier des fichiers, changer des réglages et gérer des modules, des paquets et des services ;
- trier les journaux, récupérer des artefacts et lancer des diagnostics ou des analyses forensiques à la demande ;
- déplacer et synchroniser des fichiers dans les deux sens via `scp` / `sftp` / `rsync` : sauvegardes, migrations, provisionnement ;
- piloter toute une flotte d'appareils rootés depuis un seul endroit, chacun accessible par sa propre clé.

Comme le projet est conçu pour être **compatible avec l'IA** (un fichier de configuration documenté, un
[contrat d'environnement](../../patches/README.md) explicite à l'exécution, des chemins prévisibles et un
état en texte clair), un agent peut découvrir comment l'utiliser sans deviner.

## Le faire en toute sécurité

C'est du root, alors traitez-le comme du root :

- donnez à l'agent son **propre identifiant**, pas le vôtre ;
- pour limiter sa portée, dirigez-le vers un compte à privilèges réduits (`shell`) : cela demande un compte avec mot de passe, la connexion par clé ne fonctionne que pour root ; une telle session démarre dans `/` et utilise des chemins complets;
- limitez les binds aux réseaux de confiance : une adresse VPN, ou loopback quand l'agent tourne sur l'appareil lui-même, jamais l'Internet ouvert
  (voir [Configuration](CONFIGURATION.md)) ;
- sinon, laissez l'authentification par mot de passe désactivée, une clé est révocable et ne se tape jamais ;
- retirer une clé bloque les nouvelles connexions, **Arrêter** dans la WebUI ferme aussi toutes les sessions ouvertes ;
- rappelez-vous qu'une connexion par défaut est une session root complète : ne donnez à l'agent que la portée dont il a besoin.

## Une configuration minimale

1. Générez une paire de clés rien que pour l'agent.
2. Ajoutez sa clé publique dans la WebUI (**Clés autorisées**).
3. Faites le bind uniquement sur l'adresse VPN de l'appareil (sur loopback si l'agent tourne sur l'appareil), sur un port non par défaut.
4. Pointez la configuration SSH de l'agent vers l'appareil et laissez-le travailler.

Par USB, sans ADB : activez le partage de connexion USB et liez le démon à son adresse USB pour un lien uniquement par câble, pratique pour un agent sur un portable connecté. Voir le guide de l'utilisateur.

<!-- doc-footer -->

---

> _Cette documentation a été générée avec Claude (Anthropic) et est maintenue par VD171. Les corrections et améliorations sont les bienvenues, voir [CONTRIBUTING.md](CONTRIBUTING.md)._

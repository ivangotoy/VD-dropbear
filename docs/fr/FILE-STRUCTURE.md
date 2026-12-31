<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   File structure.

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

> **Languages:** [English](../FILE-STRUCTURE.md) · [العربية](../ar/FILE-STRUCTURE.md) · [Čeština](../cs/FILE-STRUCTURE.md) · [Deutsch](../de/FILE-STRUCTURE.md) · [Español](../es/FILE-STRUCTURE.md) · [فارسی](../fa/FILE-STRUCTURE.md) · Français · [हिन्दी](../hi/FILE-STRUCTURE.md) · [Bahasa Indonesia](../id/FILE-STRUCTURE.md) · [Italiano](../it/FILE-STRUCTURE.md) · [日本語](../ja/FILE-STRUCTURE.md) · [한국어](../ko/FILE-STRUCTURE.md) · [Nederlands](../nl/FILE-STRUCTURE.md) · [Polski](../pl/FILE-STRUCTURE.md) · [Português](../pt/FILE-STRUCTURE.md) · [Русский](../ru/FILE-STRUCTURE.md) · [Svenska](../sv/FILE-STRUCTURE.md) · [ไทย](../th/FILE-STRUCTURE.md) · [Türkçe](../tr/FILE-STRUCTURE.md) · [Українська](../uk/FILE-STRUCTURE.md) · [Tiếng Việt](../vi/FILE-STRUCTURE.md) · [中文](../zh/FILE-STRUCTURE.md)

---

# Structure des fichiers

## Dans le dépôt

```
VD-dropbear/
├── module/                # le module installable
│   ├── module.prop        # id, nom, version
│   ├── service.sh         # entrée de démarrage (politique de lancement BFU/AFU)
│   ├── action.sh          # Action du gestionnaire : démarre le démon ou indique son état
│   ├── customize.sh       # configuration au moment de l'installation
│   ├── uninstall.sh       # arrête le démon à la suppression
│   ├── sepolicy.rule      # règles SELinux (aucune nécessaire, documenté)
│   ├── update.json        # informations de version pour la vérification des mises à jour du gestionnaire
│   ├── common/
│   │   ├── vddropbear.sh  # bibliothèque principale (configuration, magasin de secrets, démon, argv)
│   │   ├── vddb-webui.sh  # backend de la WebUI (les verbes que la page appelle)
│   │   └── config.default # configuration par défaut livrée (documentée)
│   ├── webroot/
│   │   ├── index.html     # la WebUI
│   │   ├── scripts.js     # logique de la page
│   │   ├── styles.css     # styles de la page
│   │   ├── lang/          # textes de l'interface, un fichier par langue
│   │   ├── vdlu-i18n/     # textes du panneau Mises à jour, un fichier par langue
│   │   └── assets/        # logos
│   ├── bin/<abi>/         # binaires SSH versionnés (la CI les recompile pour prouver la reproductibilité)
│   ├── vdlu/              # le moteur de mise à jour, son vérificateur et la clé de confiance
│   ├── licenses/          # licences des binaires intégrés
│   ├── .vd/               # contrôle d'intégrité exécuté au flashage du zip
│   └── META-INF/          # stub de l'installateur Magisk/KSU
├── patches/               # correctifs auditables par rapport au Dropbear upstream + localoptions.h
├── scripts/
│   ├── build.sh           # compiler le démon pour toutes les ABIs
│   ├── build-bundles.sh   # compiler sftp-server, scp, rsync pour toutes les ABIs
│   ├── preflight.sh       # contrôles à passer avant une release
│   └── repack-baseline.sh # empaquette et signe le manifeste de mise à jour
├── tools/
│   ├── webui-test.py      # tests de la WebUI dans le navigateur
│   ├── rollback-test.sh   # tests de la restauration des réglages et de la nouvelle tentative au démarrage
│   └── screenshots/       # générateur de captures d'écran de la WebUI
├── docs/                  # documentation (ce dossier) + sous-dossiers par langue
├── .forgejo/              # this fork's release (module-ci.sh, module-ci.conf), VDLU tools and feed
├── tests/run.sh           # this fork's test suite (POSIX sh)
├── .github/scripts/       # contrôles et générateurs utilisés par la CI
├── .github/workflows/     # ci.yml (lint+preflight), release.yml (dispatch -> publish), reproducible-binaries.yml, refresh-release-notes.yml, wiki-sync.yml
└── UPSTREAM_VERSION       # le tag figé de Dropbear upstream
```

## À l'exécution (sur l'appareil, pas dans le dépôt)

```
/data/adb/vddropbear/
├── config              # la configuration active que vous (ou la WebUI) modifiez
├── config.good         # la dernière configuration qui a démarré
├── config.failed       # la dernière qui a été refusée, mise de côté
├── bin/                # copies des outils intégrés pour cette ABI (vérifiées à chaque démarrage)
├── state/daemon.log    # le journal du démon
├── vdlu/               # réglages et état du programme de mise à jour
└── secret/             # secrets, UNIQUEMENT quand START_IN_BFU=1 (chiffrés par appareil)

/data/misc_ce/0/vddropbear/
└── secret/             # secrets par défaut (chiffrés par identifiants, AFU uniquement)
    ├── hostkey_<type>  # la clé d'hôte
    ├── authorized_keys # clés publiques
    └── passwd          # hachages de mot de passe (PBKDF2)
```

La configuration et les secrets à l'exécution sont volontairement conservés lors de la désinstallation,
de sorte qu'une réinstallation garde vos réglages et vos clés. Pour les effacer, supprimez ces
répertoires à la main. Le journal du démon et les fichiers de travail du programme de mise à jour (téléchargements, copies de restauration) sont supprimés. Les réglages du programme de mise à jour restent. Les copies des outils dans `bin/` sont supprimées aussi.

<!-- doc-footer -->

---

> _Cette documentation a été générée avec Claude (Anthropic) et est maintenue par VD171. Les corrections et améliorations sont les bienvenues, voir [CONTRIBUTING.md](CONTRIBUTING.md)._

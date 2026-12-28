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

> **Languages:** [English](../FILE-STRUCTURE.md) · [العربية](../ar/FILE-STRUCTURE.md) · [Čeština](../cs/FILE-STRUCTURE.md) · [Deutsch](../de/FILE-STRUCTURE.md) · Español · [فارسی](../fa/FILE-STRUCTURE.md) · [Français](../fr/FILE-STRUCTURE.md) · [हिन्दी](../hi/FILE-STRUCTURE.md) · [Bahasa Indonesia](../id/FILE-STRUCTURE.md) · [Italiano](../it/FILE-STRUCTURE.md) · [日本語](../ja/FILE-STRUCTURE.md) · [한국어](../ko/FILE-STRUCTURE.md) · [Nederlands](../nl/FILE-STRUCTURE.md) · [Polski](../pl/FILE-STRUCTURE.md) · [Português](../pt/FILE-STRUCTURE.md) · [Русский](../ru/FILE-STRUCTURE.md) · [Svenska](../sv/FILE-STRUCTURE.md) · [ไทย](../th/FILE-STRUCTURE.md) · [Türkçe](../tr/FILE-STRUCTURE.md) · [Українська](../uk/FILE-STRUCTURE.md) · [Tiếng Việt](../vi/FILE-STRUCTURE.md) · [中文](../zh/FILE-STRUCTURE.md)

---

# Estructura de archivos

## En el repositorio

```
module/                     the installable module
  module.prop               id, name, version
  service.sh                boot entry (BFU/AFU start policy)
  action.sh                 manager Action: start the daemon if stopped
  customize.sh              install-time setup
  uninstall.sh              stop the daemon on removal
  .vd/sha256-gate.sh        flash-time check of every file against its .sha256 companion
  common/
    vddropbear.sh           core library (config, secret store, daemon, argv)
    vddb-webui.sh           WebUI backend (the verbs the page drives)
    config.default          shipped default configuration (documented)
  webroot/
    index.html              the WebUI
    assets/                 logos
    vdlu.js, vdlu.css       the Updates panel (VDLU updater)
  bin/<abi>/                committed binaries (sha256 in bin/PROVENANCE.json)
  vdlu/                     VDLU flashless updater: update.sh (engine), vdlu-verify and verify/<abi>/
                            (signature check), keyring/ (trusted key), config.default (feed)
  META-INF/                 Magisk/KSU installer stub
patches/                    auditable patches vs upstream Dropbear + localoptions.h
scripts/
  build.sh                  build the daemon for all ABIs
  build-bundles.sh          build sftp-server, scp, rsync for all ABIs
docs/                       documentation (this folder) + per-language subdirs
.github/workflows/         ci.yml (lint+preflight), release.yml (dispatch -> publish), reproducible-binaries.yml, wiki-sync.yml
.forgejo/                   this fork's release: module-ci.sh + module-ci.conf (build, release, update.json)
tests/run.sh                this fork's test suite (POSIX sh)
UPSTREAM_VERSION            the pinned upstream Dropbear tag
```

## En tiempo de ejecución (en el dispositivo, no en el repositorio)

```
/data/adb/vddropbear/
├── config              # la configuración activa que editas tú (o la WebUI)
├── config.good         # la última configuración que arrancó
├── bin/                # enlaces a las herramientas incluidas para esta ABI
├── state/daemon.log    # el registro del daemon
├── vdlu/               # ajustes y estado del actualizador
└── secret/             # secretos, SOLO cuando START_IN_BFU=1 (cifrados por dispositivo)

/data/misc_ce/0/vddropbear/
└── secret/             # secretos por defecto (cifrados por credenciales, solo AFU)
    ├── hostkey_<type>  # la clave de host
    ├── authorized_keys # claves públicas
    └── passwd          # hashes de contraseña (PBKDF2)
```

La configuración y los secretos en tiempo de ejecución se conservan deliberadamente al desinstalar, de
modo que una reinstalación mantiene tus ajustes y tus claves. Para borrarlos, elimina esos directorios a
mano. El registro del daemon y los archivos de trabajo del actualizador (descargas, copias de restauración) se eliminan. Los ajustes del propio actualizador se conservan.

<!-- doc-footer -->

---

> _Esta documentación se generó con Claude (Anthropic) y la mantiene VD171. Las correcciones y mejoras son bienvenidas, consulta [CONTRIBUTING.md](CONTRIBUTING.md)._

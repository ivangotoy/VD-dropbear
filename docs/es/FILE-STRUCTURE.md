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
VD-dropbear/
├── module/                # el módulo instalable
│   ├── module.prop        # id, nombre, versión
│   ├── service.sh         # entrada de arranque (política de inicio BFU/AFU)
│   ├── action.sh          # Action del gestor: inicia el daemon o informa de su estado
│   ├── customize.sh       # configuración en el momento de la instalación
│   ├── uninstall.sh       # detiene el daemon al desinstalar
│   ├── sepolicy.rule      # reglas SELinux (no hace falta ninguna, documentado)
│   ├── update.json        # información de versión para la comprobación de actualizaciones del gestor
│   ├── common/
│   │   ├── vddropbear.sh  # biblioteca principal (configuración, almacén de secretos, daemon, argv)
│   │   ├── vddb-webui.sh  # backend de la WebUI (los verbos que la página invoca)
│   │   └── config.default # configuración predeterminada incluida (documentada)
│   ├── webroot/
│   │   ├── index.html     # la WebUI
│   │   ├── scripts.js     # lógica de la página
│   │   ├── styles.css     # estilos de la página
│   │   ├── lang/          # textos de la interfaz, un archivo por idioma
│   │   ├── vdlu-i18n/     # textos del panel Actualizaciones, un archivo por idioma
│   │   └── assets/        # logos
│   ├── bin/<abi>/         # binarios SSH incluidos en el repositorio (la CI los reconstruye para probar que son reproducibles)
│   ├── vdlu/              # el motor del actualizador, su verificador y la clave de confianza
│   ├── licenses/          # licencias de los binarios incluidos
│   ├── .vd/               # comprobación de integridad que se ejecuta al flashear el zip
│   └── META-INF/          # stub del instalador Magisk/KSU
├── patches/               # parches auditables frente a Dropbear upstream + localoptions.h
├── scripts/
│   ├── build.sh           # compilar el daemon para todas las ABIs
│   ├── build-bundles.sh   # compilar sftp-server, scp, rsync para todas las ABIs
│   ├── preflight.sh       # comprobaciones que hay que superar antes de una release
│   └── repack-baseline.sh # empaqueta y firma el manifiesto del actualizador
├── tools/
│   ├── webui-test.py      # pruebas de la WebUI en el navegador
│   ├── rollback-test.sh   # pruebas de la restauración de los ajustes y del reintento en el arranque
│   └── screenshots/       # generador de capturas de pantalla de la WebUI
├── docs/                  # documentación (esta carpeta) + subdirectorios por idioma
├── .forgejo/              # this fork's release (module-ci.sh, module-ci.conf), VDLU tools and feed
├── tests/run.sh           # this fork's test suite (POSIX sh)
├── .github/scripts/       # comprobaciones y generadores que usa la CI
├── .github/workflows/     # ci.yml (lint+preflight), release.yml (dispatch -> publish), reproducible-binaries.yml, refresh-release-notes.yml, wiki-sync.yml
└── UPSTREAM_VERSION       # la etiqueta fijada de Dropbear upstream
```

## En tiempo de ejecución (en el dispositivo, no en el repositorio)

```
/data/adb/vddropbear/
├── config              # la configuración activa que editas tú (o la WebUI)
├── config.good         # la última configuración que arrancó
├── config.failed       # la última que se rechazó, apartada
├── bin/                # copias de las herramientas incluidas para esta ABI (comprobadas en cada inicio)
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
mano. El registro del daemon y los archivos de trabajo del actualizador (descargas, copias de restauración) se eliminan. Los ajustes del propio actualizador se conservan. Las copias de las herramientas en `bin/` también se eliminan.

<!-- doc-footer -->

---

> _Esta documentación se generó con Claude (Anthropic) y la mantiene VD171. Las correcciones y mejoras son bienvenidas, consulta [CONTRIBUTING.md](CONTRIBUTING.md)._

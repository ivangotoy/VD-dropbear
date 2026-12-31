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

> **Languages:** [English](../FILE-STRUCTURE.md) · [العربية](../ar/FILE-STRUCTURE.md) · [Čeština](../cs/FILE-STRUCTURE.md) · [Deutsch](../de/FILE-STRUCTURE.md) · [Español](../es/FILE-STRUCTURE.md) · [فارسی](../fa/FILE-STRUCTURE.md) · [Français](../fr/FILE-STRUCTURE.md) · [हिन्दी](../hi/FILE-STRUCTURE.md) · [Bahasa Indonesia](../id/FILE-STRUCTURE.md) · [Italiano](../it/FILE-STRUCTURE.md) · [日本語](../ja/FILE-STRUCTURE.md) · [한국어](../ko/FILE-STRUCTURE.md) · [Nederlands](../nl/FILE-STRUCTURE.md) · [Polski](../pl/FILE-STRUCTURE.md) · Português · [Русский](../ru/FILE-STRUCTURE.md) · [Svenska](../sv/FILE-STRUCTURE.md) · [ไทย](../th/FILE-STRUCTURE.md) · [Türkçe](../tr/FILE-STRUCTURE.md) · [Українська](../uk/FILE-STRUCTURE.md) · [Tiếng Việt](../vi/FILE-STRUCTURE.md) · [中文](../zh/FILE-STRUCTURE.md)

---

# Estrutura de arquivos

## No repositório

```
VD-dropbear/
├── module/                # o módulo instalável
│   ├── module.prop        # id, nome, versão
│   ├── service.sh         # entrada de boot (política de início BFU/AFU)
│   ├── action.sh          # Action do manager: inicia o daemon ou informa o status
│   ├── customize.sh       # configuração no momento da instalação
│   ├── uninstall.sh       # encerra o daemon na remoção
│   ├── sepolicy.rule      # regras SELinux (nenhuma necessária, documentado)
│   ├── update.json        # informações de versão para a verificação de atualização do gerenciador
│   ├── common/
│   │   ├── vddropbear.sh  # biblioteca principal (config, cofre de segredos, daemon, argv)
│   │   ├── vddb-webui.sh  # backend da WebUI (os verbos que a página aciona)
│   │   └── config.default # configuração padrão incluída (documentada)
│   ├── webroot/
│   │   ├── index.html     # a WebUI
│   │   ├── scripts.js     # lógica da página
│   │   ├── styles.css     # estilos da página
│   │   ├── lang/          # textos da interface, um arquivo por idioma
│   │   ├── vdlu-i18n/     # textos do painel Atualizações, um arquivo por idioma
│   │   └── assets/        # logos
│   ├── bin/<abi>/         # binários SSH commitados (a CI recompila para provar que são reproduzíveis)
│   ├── vdlu/              # o motor do atualizador, seu verificador e a chave confiável
│   ├── licenses/          # licenças dos binários incluídos
│   ├── .vd/               # verificação de integridade executada quando o zip é instalado
│   └── META-INF/          # stub instalador Magisk/KSU
├── patches/               # patches auditáveis em relação ao Dropbear upstream + localoptions.h
├── scripts/
│   ├── build.sh           # compila o daemon para todas as ABIs
│   ├── build-bundles.sh   # compila sftp-server, scp, rsync para todas as ABIs
│   ├── preflight.sh       # verificações a passar antes de uma release
│   └── repack-baseline.sh # empacota e assina o manifesto do atualizador
├── tools/
│   ├── webui-test.py      # testes da WebUI no navegador
│   ├── rollback-test.sh   # testes da restauração das configurações e da nova tentativa no boot
│   └── screenshots/       # gerador de capturas de tela da WebUI
├── docs/                  # documentação (esta pasta) + subpastas por idioma
├── .forgejo/              # this fork's release (module-ci.sh, module-ci.conf), VDLU tools and feed
├── tests/run.sh           # this fork's test suite (POSIX sh)
├── .github/scripts/       # verificações e geradores usados pela CI
├── .github/workflows/     # ci.yml (lint+preflight), release.yml (dispatch -> publish), reproducible-binaries.yml, refresh-release-notes.yml, wiki-sync.yml
└── UPSTREAM_VERSION       # a tag fixada do Dropbear upstream
```

## Em tempo de execução (no dispositivo, não no repositório)

```
/data/adb/vddropbear/
├── config              # a configuração ativa que você (ou a WebUI) edita
├── config.good         # a última configuração que iniciou
├── config.failed       # a última que foi recusada, posta de lado
├── bin/                # cópias das ferramentas incluídas para esta ABI (verificadas a cada início)
├── state/daemon.log    # o log do daemon
├── vdlu/               # configurações e estado do atualizador
└── secret/             # segredos, SOMENTE quando START_IN_BFU=1 (criptografado por dispositivo)

/data/misc_ce/0/vddropbear/
└── secret/             # segredos por padrão (criptografado por credencial, apenas AFU)
    ├── hostkey_<type>  # a chave de host
    ├── authorized_keys # chaves públicas
    └── passwd          # hashes de senha (PBKDF2)
```

A configuração de execução e os segredos são mantidos de propósito quando você desinstala, então uma
reinstalação preserva suas configurações e chaves. Para apagá-los, remova esses diretórios à mão. O log do daemon e os arquivos de trabalho do atualizador (downloads, cópias de restauração) são removidos. As configurações do próprio atualizador ficam. As cópias das ferramentas em `bin/` também são removidas.

<!-- doc-footer -->

---

> _Esta documentação foi gerada com o Claude (Anthropic) e é mantida por VD171. Correções e melhorias são bem-vindas, veja [CONTRIBUTING.md](CONTRIBUTING.md)._

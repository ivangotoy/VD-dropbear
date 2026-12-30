<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   Contributing guide.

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

> **Languages:** [English](../../CONTRIBUTING.md) · [العربية](../ar/CONTRIBUTING.md) · [Čeština](../cs/CONTRIBUTING.md) · [Deutsch](../de/CONTRIBUTING.md) · [Español](../es/CONTRIBUTING.md) · [فارسی](../fa/CONTRIBUTING.md) · [Français](../fr/CONTRIBUTING.md) · [हिन्दी](../hi/CONTRIBUTING.md) · [Bahasa Indonesia](../id/CONTRIBUTING.md) · [Italiano](../it/CONTRIBUTING.md) · [日本語](../ja/CONTRIBUTING.md) · [한국어](../ko/CONTRIBUTING.md) · [Nederlands](../nl/CONTRIBUTING.md) · [Polski](../pl/CONTRIBUTING.md) · Português · [Русский](../ru/CONTRIBUTING.md) · [Svenska](../sv/CONTRIBUTING.md) · [ไทย](../th/CONTRIBUTING.md) · [Türkçe](../tr/CONTRIBUTING.md) · [Українська](../uk/CONTRIBUTING.md) · [Tiếng Việt](../vi/CONTRIBUTING.md) · [中文](../zh/CONTRIBUTING.md)

---

# Contribuindo com o VD Dropbear

Obrigado pelo seu interesse. Este é um projeto pequeno e sensível à segurança (ele distribui root),
então as mudanças são revisadas com isso em mente.

## Organização do repositório

```
module/     o módulo instalável para KernelSU / APatch / Magisk (scripts, WebUI, configuração, instalador)
patches/    o conjunto de patches aplicado sobre o Dropbear upstream (as únicas mudanças no servidor SSH)
build/      onde os scripts extraem os fontes do upstream para compilar (não commitado)
scripts/    auxiliares de compilação e manutenção
tools/      testes e ferramentas de desenvolvimento
.github/    workflows da CI e modelos de issue/PR
docs/       documentação (espelhada na wiki)
```

## Compilação

O binário é compilado a partir do **upstream [mkj/dropbear](https://github.com/mkj/dropbear)**
mais os patches em `patches/`, commitado em `module/bin/` e apenas verificado pelo CI com base em `module/bin/PROVENANCE.json`. Para compilar localmente você precisa do Android NDK:

```sh
scripts/build.sh            # baixa o upstream acompanhado, aplica os patches, compila as quatro ABIs
```

O conjunto de patches é intencionalmente mínimo e auditável: uma string de identidade
neutra/configurável, caminhos definidos por configuração para o `authorized_keys` e o arquivo de senha,
um patch de home de sessão e shell de login, `/system/bin/sh` aceito como shell de login, e uma aspa
escapada na lista de opções do `authorized_keys`. Por favor, mantenha os novos patches pequenos,
documentados e justificados no PR.

## Pull requests

- Uma mudança lógica por PR, descreva a motivação e o impacto na segurança.
- Siga o estilo de shell existente (POSIX `sh` / Android `mksh`, sem bashisms).
- Todo arquivo carrega o banner do projeto com a linha SPDX. Mantenha-o e copie-o para os arquivos novos.
- Se você mudar a WebUI ou a lógica de início, rode `python3 tools/webui-test.py` e `sh tools/rollback-test.sh`, e acrescente um caso para o que corrigiu.
- Atualize o [`CHANGELOG.md`](../../CHANGELOG.md) sob `[Unreleased]` para qualquer mudança real e visível ao usuário.
- Ao enviar um PR você concorda em licenciar sua contribuição sob a licença [Apache-2.0](../../LICENSE) do projeto.

## Traduções

O README e a documentação são mantidos em vários idiomas (`README.<lang>.md`). O inglês é a fonte da
verdade, as traduções o seguem. Se você melhorar uma tradução ou adicionar um idioma, mantenha a
estrutura e as âncoras de seção idênticas às da versão em inglês.

## Relatando bugs e problemas de segurança

Use os templates de issue para bugs e pedidos de recurso. Para qualquer coisa que possa comprometer um
dispositivo, siga o [`SECURITY.md`](SECURITY.md) e relate em privado em vez de abrir uma issue pública.

<!-- doc-footer -->

---

> _Esta documentação foi gerada com o Claude (Anthropic) e é mantida por VD171. Correções e melhorias são bem-vindas, veja [CONTRIBUTING.md](CONTRIBUTING.md)._

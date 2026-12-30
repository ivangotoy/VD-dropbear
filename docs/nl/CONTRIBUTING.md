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

> **Languages:** [English](../../CONTRIBUTING.md) · [العربية](../ar/CONTRIBUTING.md) · [Čeština](../cs/CONTRIBUTING.md) · [Deutsch](../de/CONTRIBUTING.md) · [Español](../es/CONTRIBUTING.md) · [فارسی](../fa/CONTRIBUTING.md) · [Français](../fr/CONTRIBUTING.md) · [हिन्दी](../hi/CONTRIBUTING.md) · [Bahasa Indonesia](../id/CONTRIBUTING.md) · [Italiano](../it/CONTRIBUTING.md) · [日本語](../ja/CONTRIBUTING.md) · [한국어](../ko/CONTRIBUTING.md) · Nederlands · [Polski](../pl/CONTRIBUTING.md) · [Português](../pt/CONTRIBUTING.md) · [Русский](../ru/CONTRIBUTING.md) · [Svenska](../sv/CONTRIBUTING.md) · [ไทย](../th/CONTRIBUTING.md) · [Türkçe](../tr/CONTRIBUTING.md) · [Українська](../uk/CONTRIBUTING.md) · [Tiếng Việt](../vi/CONTRIBUTING.md) · [中文](../zh/CONTRIBUTING.md)

---

# Bijdragen aan VD Dropbear

Bedankt voor je interesse. Dit is een klein, beveiligingsgevoelig project (het deelt root uit), dus wijzigingen worden met dat in gedachten beoordeeld.

## Indeling van de repository

```
module/     de installeerbare module voor KernelSU / APatch / Magisk (scripts, WebUI, configuratie, installer)
patches/    de patchset die boven op upstream Dropbear wordt toegepast (de enige wijzigingen aan de SSH-server)
build/      waar de scripts de upstream-broncode uitpakken om te bouwen (niet gecommit)
scripts/    hulpscripts voor bouwen en onderhoud
tools/      tests en ontwikkelaarstools
.github/    CI-workflows en issue-/PR-sjablonen
docs/       documentatie (gespiegeld naar de wiki)
```

## Bouwen

De binary wordt gebouwd vanuit **upstream [mkj/dropbear](https://github.com/mkj/dropbear)** plus de patches in `patches/`, gecommit onder `module/bin/` en door de CI alleen gecontroleerd aan de hand van `module/bin/PROVENANCE.json`. Om lokaal te bouwen heb je de Android NDK nodig:

```sh
scripts/build.sh            # haalt de gevolgde upstream op, past de patches toe, bouwt alle vier de ABI's
```

De patchset is bewust minimaal en controleerbaar: een neutrale/configureerbare identiteitsstring, configuratiegestuurde paden voor `authorized_keys` en het wachtwoordbestand, een patch voor de sessie-home en login-shell, `/system/bin/sh` als geaccepteerde login-shell, en een ge-escapet aanhalingsteken in de optielijst van `authorized_keys`. Houd nieuwe patches klein, gedocumenteerd, en in de PR onderbouwd.

## Pull requests

- Eén logische wijziging per PR, beschrijf de motivatie en de beveiligingsimpact.
- Sluit aan bij de bestaande shellstijl (POSIX `sh` / Android `mksh`, geen bashisms).
- Elk bestand draagt de projectbanner met de SPDX-regel. Behoud die en kopieer die naar nieuwe bestanden.
- Wijzig je de WebUI of de startlogica, voer dan `python3 tools/webui-test.py` en `sh tools/rollback-test.sh` uit en voeg een geval toe voor wat je hebt opgelost.
- Werk [`CHANGELOG.md`](../../CHANGELOG.md) bij onder `[Unreleased]` voor elke echte, voor gebruikers zichtbare wijziging.
- Door een PR in te dienen ga je ermee akkoord je bijdrage te licentiëren onder de [Apache-2.0](../../LICENSE)-licentie van het project.

## Vertalingen

De README en documentatie worden in veel talen onderhouden (`README.<lang>.md`). Engels is de bron van waarheid, vertalingen volgen die. Als je een vertaling verbetert of een taal toevoegt, houd dan de structuur en de sectieankers identiek aan de Engelse versie.

## Bugs en beveiligingsproblemen melden

Gebruik de issue-templates voor bugs en functieverzoeken. Voor alles wat een toestel in gevaar kan brengen, volg [`SECURITY.md`](SECURITY.md) en meld het privé in plaats van een openbare issue te openen.

<!-- doc-footer -->

---

> _Deze documentatie is gegenereerd met Claude (Anthropic) en wordt onderhouden door VD171. Correcties en verbeteringen zijn welkom, zie [CONTRIBUTING.md](CONTRIBUTING.md)._

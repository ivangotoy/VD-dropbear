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

> **Languages:** [English](../../CONTRIBUTING.md) · [العربية](../ar/CONTRIBUTING.md) · Čeština · [Deutsch](../de/CONTRIBUTING.md) · [Español](../es/CONTRIBUTING.md) · [فارسی](../fa/CONTRIBUTING.md) · [Français](../fr/CONTRIBUTING.md) · [हिन्दी](../hi/CONTRIBUTING.md) · [Bahasa Indonesia](../id/CONTRIBUTING.md) · [Italiano](../it/CONTRIBUTING.md) · [日本語](../ja/CONTRIBUTING.md) · [한국어](../ko/CONTRIBUTING.md) · [Nederlands](../nl/CONTRIBUTING.md) · [Polski](../pl/CONTRIBUTING.md) · [Português](../pt/CONTRIBUTING.md) · [Русский](../ru/CONTRIBUTING.md) · [Svenska](../sv/CONTRIBUTING.md) · [ไทย](../th/CONTRIBUTING.md) · [Türkçe](../tr/CONTRIBUTING.md) · [Українська](../uk/CONTRIBUTING.md) · [Tiếng Việt](../vi/CONTRIBUTING.md) · [中文](../zh/CONTRIBUTING.md)

---

# Přispívání do VD Dropbear

Díky za váš zájem. Tohle je malý projekt citlivý na bezpečnost (rozdává root), takže se změny
posuzují s ohledem na to.

## Rozvržení repozitáře

```
module/     instalovatelný modul pro KernelSU / APatch / Magisk (skripty, WebUI, konfigurace, instalátor)
patches/    sada záplat nad upstreamem Dropbear (jediné změny SSH serveru)
build/      sem skripty rozbalují zdrojové kódy upstreamu k sestavení (necommituje se)
scripts/    pomocné skripty pro sestavení a údržbu
tools/      testy a vývojářské nástroje
.github/    CI workflow a šablony issue/PR
docs/       dokumentace (zrcadlí se do wiki)
```

## Sestavení

Binárka se sestavuje z **upstreamového [mkj/dropbear](https://github.com/mkj/dropbear)** plus záplat
v `patches/`, je commitnutá pod `module/bin/` a CI ji jen kontroluje podle `module/bin/PROVENANCE.json`. Pro lokální sestavení potřebuješ Android NDK:

```sh
scripts/build.sh            # stáhne sledovaný upstream, použije záplaty, sestaví všechna čtyři ABI
```

Sada záplat je záměrně minimální a auditovatelná: neutrální/konfigurovatelný identifikační řetězec,
konfigurací řízené cesty pro `authorized_keys` a soubor s heslem, oprava domovského adresáře relace
a přihlašovacího shellu, `/system/bin/sh` přijímaný jako přihlašovací shell a escapovaná uvozovka v seznamu
voleb `authorized_keys`. Nové záplaty prosím udržuj malé, zdokumentované a v PR zdůvodněné.

## Pull requesty

- Jedna logická změna na jeden PR, popište motivaci a bezpečnostní dopad.
- Držte se stávajícího stylu shellu (POSIX `sh` / Android `mksh`, žádné bashismy).
- Každý soubor nese banner projektu s řádkem SPDX. Zachovejte ho a kopírujte ho do nových souborů.
- Pokud měníte WebUI nebo logiku spouštění, spusťte `python3 tools/webui-test.py` a `sh tools/rollback-test.sh` a přidejte případ pro to, co jste opravili.
- Aktualizujte [`CHANGELOG.md`](../../CHANGELOG.md) pod `[Unreleased]` u každé reálné změny viditelné pro uživatele.
- Odesláním PR souhlasíte s licencováním svého příspěvku pod licencí projektu [Apache-2.0](../../LICENSE).

## Překlady

README a dokumentace se udržují v mnoha jazycích (`README.<lang>.md`). Zdrojem pravdy je angličtina, překlady ji následují. Pokud vylepšíte překlad nebo přidáte jazyk, zachovejte strukturu a kotvy sekcí
shodné s anglickou verzí.

## Hlášení chyb a bezpečnostních problémů

Pro chyby a žádosti o funkce použijte šablony issue. U čehokoli, co by mohlo ohrozit zařízení, se řiďte
souborem [`SECURITY.md`](SECURITY.md) a nahlaste to soukromě místo otevření veřejného issue.

<!-- doc-footer -->

---

> _Tato dokumentace byla vytvořena pomocí Claude (Anthropic) a spravuje ji VD171. Opravy a vylepšení jsou vítány, viz [CONTRIBUTING.md](CONTRIBUTING.md)._

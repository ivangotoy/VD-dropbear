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

> **Languages:** [English](../AI-AGENTS.md) · [العربية](../ar/AI-AGENTS.md) · Čeština · [Deutsch](../de/AI-AGENTS.md) · [Español](../es/AI-AGENTS.md) · [فارسی](../fa/AI-AGENTS.md) · [Français](../fr/AI-AGENTS.md) · [हिन्दी](../hi/AI-AGENTS.md) · [Bahasa Indonesia](../id/AI-AGENTS.md) · [Italiano](../it/AI-AGENTS.md) · [日本語](../ja/AI-AGENTS.md) · [한국어](../ko/AI-AGENTS.md) · [Nederlands](../nl/AI-AGENTS.md) · [Polski](../pl/AI-AGENTS.md) · [Português](../pt/AI-AGENTS.md) · [Русский](../ru/AI-AGENTS.md) · [Svenska](../sv/AI-AGENTS.md) · [ไทย](../th/AI-AGENTS.md) · [Türkçe](../tr/AI-AGENTS.md) · [Українська](../uk/AI-AGENTS.md) · [Tiếng Việt](../vi/AI-AGENTS.md) · [中文](../zh/AI-AGENTS.md)

---

# Agenti umělé inteligence na vašem zařízení

Trvale běžící koncový bod SSH promění váš telefon v něco, co **může autonomní agent umělé
inteligence ovládat přímo**. Každý agent, který umí řídit shell nebo spojení SSH (Claude Code,
aider, skript s jazykovým modelem ve smyčce, vaše vlastní automatizace), získá na zařízení
skutečnou root relaci, přes síť, bez USB kabelu a bez ladicích příznaků ADB, které samy sebe
prozrazují.

Tato stránka rozvíjí myšlenku představenou v souboru README.

## Proč pro agenty SSH, a ne ADB

ADB se samo ohlašuje: hodnoty `adb_enabled` a `development_settings_enabled` jsou čitelné pro
kohokoli, spojení se zaznamenává a neexistuje podporovaný způsob, jak skrýt, že je (nebo bylo) ladění
zapnuté. Agent pracující přes ADB zanechává na zařízení tuto stopu, kterou si může přečíst jakákoli
aplikace nebo antipodvodové SDK. VD Dropbear je soukromá alternativa: běžné přihlášení přes SSH
s přihlašovacími údaji, které ovládáte vy, a s bannerem, který skrývá verzi.

## Co agent dokáže

Přes jediné spojení vidí agent běžný shell podobný Linuxu a může:

- číst a upravovat soubory, přepínat nastavení a spravovat moduly, balíčky a služby;
- třídit logy, stahovat artefakty a na vyžádání spouštět diagnostiku nebo forenzní analýzu;
- přesouvat a synchronizovat soubory oběma směry přes `scp` / `sftp` / `rsync`: zálohy, migrace, provisioning;
- řídit celou flotilu rootnutých zařízení z jednoho místa, každé dosažitelné vlastním klíčem.

Protože je projekt navržen tak, aby byl **přívětivý k umělé inteligenci** (zdokumentovaný
konfigurační soubor, explicitní [kontrakt běhového prostředí](../../patches/README.md), předvídatelné
cesty a stav v prostém textu), může agent zjistit, jak jej používat, bez hádání.

## Jak na to bezpečně

Tohle je root, tak s tím zacházejte jako s rootem:

- dejte agentovi **vlastní přihlašovací údaj**, ne ten svůj osobní;
- chcete-li omezit jeho dosah, nasměrujte ho na účet s nižšími oprávněními (`shell`): k tomu je potřeba účet s heslem, přihlášení klíčem funguje jen pro roota; taková relace začíná v `/` a používá úplné cesty;
- omezte vazby na sítě, kterým důvěřujete: adresa VPN, nebo loopback, když agent běží přímo na zařízení,
  nikdy otevřený internet
  (viz [Konfigurace](CONFIGURATION.md));
- jinak nechte ověřování heslem vypnuté, klíč lze odvolat a nikdy se nepíše;
- odebrání klíče zablokuje nová přihlášení, **Zastavit** ve WebUI navíc ukončí všechny otevřené relace;
- pamatujte, že výchozí spojení je plná root relace: dejte agentovi jen takový dosah, jaký potřebuje.

## Minimální nastavení

1. Vygenerujte pár klíčů jen pro agenta.
2. Přidejte jeho veřejný klíč ve WebUI (**Autorizované klíče**).
3. Nastavte vazbu jen na VPN adresu zařízení (na loopback, pokud agent běží přímo na zařízení), na jiném než výchozím portu.
4. Nasměrujte konfiguraci SSH agenta na zařízení a nechte ho pracovat.

Přes USB, bez ADB: zapněte USB tethering a nastavte vazbu na USB adresu pro spojení jen přes kabel, hodí se pro agenta na připojeném notebooku. Viz uživatelská příručka.

<!-- doc-footer -->

---

> _Tato dokumentace byla vytvořena pomocí Claude (Anthropic) a spravuje ji VD171. Opravy a vylepšení jsou vítány, viz [CONTRIBUTING.md](CONTRIBUTING.md)._

<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   Architecture.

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

> **Languages:** [English](../ARCHITECTURE.md) · [العربية](../ar/ARCHITECTURE.md) · [Čeština](../cs/ARCHITECTURE.md) · [Deutsch](../de/ARCHITECTURE.md) · [Español](../es/ARCHITECTURE.md) · [فارسی](../fa/ARCHITECTURE.md) · [Français](../fr/ARCHITECTURE.md) · [हिन्दी](../hi/ARCHITECTURE.md) · [Bahasa Indonesia](../id/ARCHITECTURE.md) · [Italiano](../it/ARCHITECTURE.md) · [日本語](../ja/ARCHITECTURE.md) · [한국어](../ko/ARCHITECTURE.md) · Nederlands · [Polski](../pl/ARCHITECTURE.md) · [Português](../pt/ARCHITECTURE.md) · [Русский](../ru/ARCHITECTURE.md) · [Svenska](../sv/ARCHITECTURE.md) · [ไทย](../th/ARCHITECTURE.md) · [Türkçe](../tr/ARCHITECTURE.md) · [Українська](../uk/ARCHITECTURE.md) · [Tiếng Việt](../vi/ARCHITECTURE.md) · [中文](../zh/ARCHITECTURE.md)

---

# Architectuur

VD Dropbear is een KernelSU / APatch / Magisk-module die precies één Dropbear SSH-daemon draait, volledig aangestuurd door configuratie. Niets aan de SSH-server is hardcoded op één toestel, alles wat specifiek is, is runtimeconfiguratie of een geheim.

## Onderdelen

- `module/common/vddropbear.sh`: de kernbibliotheek: config laden (met veilige ingebouwde standaardwaarden), de geheimenopslag bepalen, een hostsleutel verzekeren, de Dropbear-argumentvector opbouwen, en één enkele daemon-instantie beheren (start / stop / status / restart).
- `module/service.sh`: opstartingang. Respecteert het BFU/AFU-startbeleid, in AFU-modus wacht die op het ontgrendelen van credential-encrypted opslag zonder het opstarten op te houden.
- `module/action.sh`: de **Action**-knop van de manager: start de daemon, of meldt de status als die al draait. Die leest nooit stdin en maakt de daemon los in zijn eigen sessie, zodat de manager niet blijft hangen.
- `module/common/vddb-webui.sh` + `module/webroot/index.html`: de WebUI-backend en de pagina.
- `patches/`: kleine, controleerbare patches die bij het bouwen op upstream Dropbear worden toegepast.
- `scripts/build.sh`, `scripts/build-bundles.sh`: de build. `.github/workflows/release.yml`: een handmatige dispatch die de binaries herbouwt, bewijst dat ze overeenkomen met de gecommitte, de tree zipt en de release publiceert. Dat is de release van upstream; de releases van deze fork komen uit `.forgejo/module-ci.sh` en `.forgejo/module-ci.conf`, de GitHub-workflows draaien hier niet.

## Levenscyclus van de daemon (één instantie)

`vddb_start` laadt de config, verzekert dat er een hostsleutel bestaat, stopt een eventueel draaiende listener, start één daemon en wacht tot die actief is. Elke open sessie is een fork van de listener met dezelfde procesnaam, dus de listener wordt herkend aan zijn pid-bestand. Een herstart vervangt alleen de listener en open sessies blijven bestaan, terwijl `vddb_stop_all` (**Stoppen** in de WebUI, of `ENABLED=0`) ook die sluit. Als een configuratie die nog nooit is gestart mislukt, wordt de daemon opnieuw gestart met de startinstellingen van de laatste die werkte (`config.good`), zowel bij het opstarten als via Action en de WebUI. De binary wordt geleverd als `vddropbear`, zodat de procesnaam precies overeenkomt met `pgrep -x` (Android `mksh` heeft geen `exec -a`). Die wordt gestart met `setsid`, zodat die loskomt van de procesgroep van de aanroeper: dat is wat de Action van de manager niet laat blokkeren.

`setsid` dekte de cgroups nooit, en dat gat was een echte regressie: de Action-knop en de WebUI draaien binnen de manager-app, dus een daemon die vanuit een van beide werd gestart erfde de freezer cgroup van de app (`/apps/uid_<uid>/pid_<pid>`). Androids `CachedAppOptimizer` bevriest die cgroup zodra hij de app cachet, en de daemon wordt ermee bevroren terwijl die zijn luisterende socket nog vasthoudt. TCP-verbindingen blijven tot stand komen omdat de backlog in de kernel leeft, maar niets roept `accept()` aan, dus clients blijven hangen op "Connection established ... Local version string" zonder fout aan weerszijden, en `/proc/<pid>/wchan` toont `do_freezer_trap` in plaats van `do_select`. `vddb_escape_freezer` verplaatst nu de spawnende shell naar de root-cgroup (die de freezer nooit aanraakt) vóór de fork, zodat de daemon deze exit erft. Het is een no-op bij het opstarten (al op `/`) en op platforms zonder freezer, "vereenvoudig" de spawn niet terug naar een kale `setsid`.

Een start bij het opstarten die mislukt, of die een adres uit `LISTEN_ADDRESSES` ongebonden laat, wordt op de achtergrond steeds minder vaak opnieuw geprobeerd, tot elk adres gebonden is of iemand de daemon stopt. IPv6-adressen worden niet gecontroleerd. Starts en stops overlappen nooit: één vergrendeling zet de nieuwe poging bij het opstarten, de Action-knop en de WebUI achter elkaar. Het daemonlogboek wordt ingekort tot het nieuwste deel zodra het groter is dan 1 MiB.

## De geheimenopslag (CE versus DE, BFU versus AFU)

Instellingen zijn niet geheim en staan op device-encrypted opslag (`/data/adb/vddropbear`), leesbaar bij het opstarten. Geheimen (hostsleutel, `authorized_keys`, wachtwoordhashes) staan standaard op **credential-encrypted** opslag (`/data/misc_ce/0/vddropbear`), die pas ontgrendelt nadat de gebruiker zich heeft geauthenticeerd. Door `START_IN_BFU` aan te zetten verplaatsen de geheimen naar device-encrypted opslag, zodat de daemon kan draaien vóór de eerste ontgrendeling, ten koste van het feit dat die geheimen eerder leesbaar zijn. Wanneer de WebUI de instelling wijzigt, brengt die de geheimen over naar de nieuwe opslag en verwijdert de oude kopie.

## De patchset

De SSH-server blijft upstream Dropbear, onze wijzigingen zijn een paar controleerbare patches (zie [patches/README.md](../../patches/README.md)):

- een neutrale, tijdens runtime configureerbare identiteitsbanner;
- `authorized_keys` die wordt gelezen vanuit een via de omgeving ingesteld pad (zodat sleutels in de geheimenopslag staan);
- wachtwoordauthenticatie tegen een PBKDF2-hashbestand in plaats van de systeem-`crypt()`/shadow, die Android niet heeft (zie [BUILDING.md](BUILDING.md));
- een patch voor de sessie-home en login-shell zodat `HOME_DIR` en `LOGIN_SHELL` effect hebben (bionic heeft geen `/etc/passwd`, dus zonder deze patch lagen de home en shell van root vast);
- `/system/bin/sh` geaccepteerd als login-shell op Android, dat geen `/etc/shells` heeft;
- een ge-escapete `\"` in een `command="..."` van `authorized_keys` beëindigt de optielijst niet meer;
- de map met de meegeleverde tools, als open descriptor doorgegeven aan een sessie die niet root is en `/data/adb` niet in kan.

## De WebUI

Een statische pagina in de WebUI van de manager (KernelSU / APatch / WebUI-X). Die stuurt `module/common/vddb-webui.sh` aan via de `ksu.exec`-brug: status, start/stop/restart, config lezen/schrijven, en beheer van sleutels en wachtwoordaccounts. Data gaat base64-gecodeerd of met shell-aanhalingstekens over de brug, zodat de shell die nooit interpreteert, wachtwoordhashes worden in de browser berekend met WebCrypto, zodat het wachtwoord in platte tekst de pagina nooit verlaat.

<!-- doc-footer -->

---

> _Deze documentatie is gegenereerd met Claude (Anthropic) en wordt onderhouden door VD171. Correcties en verbeteringen zijn welkom, zie [CONTRIBUTING.md](CONTRIBUTING.md)._

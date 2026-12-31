<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.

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

<p align="center">
  <img src="module/webroot/assets/logo-wordmark.svg" alt="VD Dropbear" width="320">
</p>

# VD Dropbear

<p align="center">
  <a href="https://github.com/VD171/VD-dropbear/releases/latest"><img src="https://img.shields.io/github/v/release/VD171/VD-dropbear?label=release&color=36e86a" alt="Release"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0-1a7f37" alt="License"></a>
  <a href="https://github.com/VD171/VD-dropbear/releases"><img src="https://img.shields.io/github/downloads/VD171/VD-dropbear/total?label=downloads&color=8250df" alt="Downloads"></a>
  <a href="https://github.com/VD171/VD-dropbear/stargazers"><img src="https://img.shields.io/github/stars/VD171/VD-dropbear?color=d29922" alt="Stars"></a>
</p>

<p align="center">
  <a href="https://github.com/VD171/VD-dropbear/releases">Releases</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/sv-Home">Wiki</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/sv-USER-GUIDE">Användarguide</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/sv-CONFIGURATION">Konfiguration</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/sv-ARCHITECTURE">Arkitektur</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/sv-AI-AGENTS">AI-agenter</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="https://xdaforums.com/t/VD-Dropbear.4808524/">XDA thread</a>
</p>

> **Languages:** [English](README.md) · [العربية](README.ar.md) · [Čeština](README.cs.md) · [Deutsch](README.de.md) · [Español](README.es.md) · [فارسی](README.fa.md) · [Français](README.fr.md) · [हिन्दी](README.hi.md) · [Bahasa Indonesia](README.id.md) · [Italiano](README.it.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Nederlands](README.nl.md) · [Polski](README.pl.md) · [Português](README.pt.md) · [Русский](README.ru.md) · Svenska · [ไทย](README.th.md) · [Türkçe](README.tr.md) · [Українська](README.uk.md) · [Tiếng Việt](README.vi.md) · [中文](README.zh.md)

**En fristående, helt konfigurerbar [Dropbear](https://matt.ucc.asn.au/dropbear/) SSH-server**
paketerad som en KernelSU- / APatch- / Magisk-modul. Den startar på egen hand och är inte beroende av någon annan modul.

> ⚠️ **En inloggning ger som standard ett fullständigt ROOT-skal.** Behandla det som nycklarna till
> enheten: föredra publika nycklar framför lösenord och håll porten borta från det öppna internet.

## Skärmbilder

<p align="center">
  <img src="screenshots/status.png" width="24%" alt="Status"> <img src="screenshots/settings.png" width="24%" alt="Settings"> <img src="screenshots/keys.png" width="24%" alt="Keys"> <img src="screenshots/passwords.png" width="24%" alt="Passwords">
</p>

## Varför

Androids inbyggda sätt att få ett skal på din egen telefon är ADB (USB-felsökning), och att slå på
det är påträngande och avslöjar dig själv. `adb_enabled` och `development_settings_enabled` är
inställningar som alla kan läsa: vilken app, SDK eller antibedrägeri- / RASP-bibliotek som helst kan
läsa dem, anslutningen loggas, och det finns inget understött sätt att dölja att ADB är, eller
någonsin har varit, påslaget. Exponeringen följer med dig även på en orörd telefon utan root: för
att få ett skal måste du tillkännage det.

VD Dropbear är det privata alternativet. På en enhet med root ger den dig en riktig SSH-server:
root-skal, SFTP och rsync över nätverket, utan att `adb_enabled` avslöjar något, utan flagga för
USB-felsökning, med en banner som döljer versionen, och med inloggningsuppgifter som du
styr över. Din åtkomst förblir din, i stället för en globalt läsbar flagga av typen "jag felsöks"
som vad som helst på enheten kan läsa.

## Funktioner

- **En daemon, alltid.** Den startar vid uppstart och från hanterarens **Action**-knapp, och du
  kan när som helst **starta / stoppa / starta om** den från WebUI:et, aldrig mer än en instans.
- **Allt är konfigurerbart** från WebUI:et (eller `/data/adb/vddropbear/config`):
  - port, och bindning till loopback / alla / IPv4 / IPv6 / specifika adresser
  - **starta före första upplåsningen (BFU) eller först efter den (AFU)**, ett enda reglage
  - autentisering med publik nyckel och/eller lösenord, max antal autentiseringsförsök
  - inloggningsskal, `HOME`, extra miljövariabler
  - tidsgräns vid inaktivitet, keepalive, mottagningsfönster
  - lokal / fjärr-portvidarebefordran och gateway-portar (allt **avstängt** som standard)
  - typ av värdnyckel (ed25519 / ecdsa)
- **Dold versionsbanner.** SSH-protokollet kräver *en* banner, så den kan inte tas bort, men VD
  Dropbear byter ut den mot en som varken anger servern eller dess version. Nyckelutbytet avslöjar
  fortfarande att det är en Dropbear, så detta döljer versionen, inte programvaran.
- **Hemligheter lagras förnuftigt** (se [Säkerhetsmodell](#säkerhetsmodell)).
- **Ta med egna inloggningsuppgifter.** Lägg till auktoriserade nycklar och lösenordskonton. En
  inloggning körs som det konto du autentiserar dig som: **root** som standard, eller ett Android-konto
  med lägre behörighet (`shell`, `system`) med lösenord. Nyckelinloggning fungerar bara för root. WebUI:et kräver ett lösenord på minst 12 tecken och lagrar det aldrig i klartext.
- **Filöverföring och synkning inbyggt.** Paketet innehåller `sftp-server`, `scp` och `rsync`, så
  SFTP, sshfs, grafiska klienter och säkerhetskopior fungerar alla över samma anslutning.
- **SSH över USB, utan ADB.** Slå på USB-delning och bind daemonen till USB-adressen: samma session via kabeln, snabbare och stabilare än trådlöst för stora överföringar.
- **Varje enhet och emulator.** `arm64-v8a`, `armeabi-v7a`, `x86`, `x86_64`. Daemonen är byggd för Android 7.0 och senare, filöverföringsverktygen för Android 9.
- **Lokaliserat WebUI med teman.** Gränssnittet talar 22 språk (medvetet om höger-till-vänster för
  arabiska och persiska), med teman **System / Mörkt / Ljust** och en justerbar gränssnittsskala. Varje
  val sparas på enheten, allt under **Gränssnitt** på fliken **Inställningar**.

## AI-agenter

En ständigt aktiv SSH-slutpunkt gör din telefon till något som en **autonom AI-agent kan styra direkt**.
Vilken agent som helst som kan driva ett skal eller en SSH-anslutning (Claude Code, aider, ett
skript med en LLM i loopen, din egen automatisering) får en riktig root-session på enheten, över
nätverket, utan USB-sladd och utan ADB:s självavslöjande felsökningsflaggor. Agenten ser ett vanligt
Linux-liknande skal och kan:

- läsa och redigera filer, ändra inställningar och hantera moduler, paket och tjänster;
- sålla i loggar, hämta artefakter och köra diagnostik eller forensik på begäran;
- flytta och synka filer åt båda håll via `scp` / `sftp` / `rsync`, för säkerhetskopior, migreringar eller provisionering;
- styra en hel flotta av enheter med root från ett enda ställe, där var och en nås med sin egen nyckel.

Eftersom projektet är byggt för att vara **AI-vänligt** (en dokumenterad konfigurationsfil, ett
uttryckligt [miljökontrakt](patches/README.md) vid körning, förutsägbara sökvägar och status i
klartext), kan en agent själv komma underfund med hur den används, utan gissningar.

> **Root som standard, så behandla det som root.** En standardinloggning landar som root, och du kan
> även logga in med ett konto med lägre behörighet (`shell`, `system`), se
> varningen nedan. När du överlämnar åtkomst till en agent, ge den egna inloggningsuppgifter (inte din
> personliga nyckel) och begränsa bindningarna till de nätverk du litar på (en VPN-adress, eller loopback när agenten körs på
> själva enheten, aldrig det öppna internet). Om du vill begränsa dess räckvidd, peka den mot ett konto med lägre behörighet som `shell`, som
> kräver lösenordsinloggning. Håll annars lösenordsautentisering avstängd. Att ta bort en nyckel blockerar nya
> inloggningar, och **Stoppa** i WebUI:et stänger också alla öppna sessioner.

## Installation

Flasha modulens zip i KernelSU-, APatch- eller Magisk-hanteraren (eller från kommandoraden med
`ksud module install` / `apd module install`) och starta om enheten, för det är då hanteraren aktiverar modulen. Öppna sedan dess
**WebUI**, ställ in porten och lägg till dina nycklar. Magisk har inget eget WebUI: öppna sidan med en app som kan visa
modulers WebUI, till exempel KsuWebUIStandalone eller WebUI X.

## Säkerhetsmodell

### Var hemligheterna bor: BFU kontra AFU

`/data/adb` är **device-encrypted (DE)** lagring: den dekrypteras *innan* användaren låser upp
telefonen (Before First Unlock), så allt där är läsbart innan upplåsning. `/data/misc_ce` är
**credential-encrypted (CE)**: Android håller det krypterat tills användaren låser upp (After
First Unlock).

- **AFU-läge (standard, `START_IN_BFU=0`):** daemonen väntar på upplåsning och läser sin värdnyckel,
  `authorized_keys` och lösenordshashar från CE-lagringen. Maximalt skydd, SSH fungerar först efter
  att enheten har låsts upp en gång sedan uppstart.
- **BFU-läge (`START_IN_BFU=1`):** daemonen startar före upplåsning så att du kan ansluta via SSH
  tidigt (till exempel för att låsa upp enheten på distans). Dess hemligheter bor då på DE-lagringen
  och är läsbara innan upplåsning, en medveten och dokumenterad avvägning. Aktivera det bara om du
  behöver SSH innan upplåsning.

När du byter läge i WebUI:et flyttas nycklarna, lösenorden och värdnyckeln till det andra lagret, så att inget
läsbart blir kvar. Om du redigerar konfigurationsfilen för hand får du flytta dem själv.

Vi lägger medvetet **inte** till vår egen kryptering ovanpå CE: det är redan krypterat med
användarens inloggningsuppgift, och att lägga på ännu ett chiffer skulle kräva en nyckel som måste
bo någonstans (på DE skulle den vara exponerad, att härleda den ur användarens inloggningsuppgift är
bara att återimplementera CE). Det skulle ge en falsk känsla av säkerhet, inte verkligt skydd.

### Lösenord

Lösenordsinloggning är **avstängd som standard**, eftersom en inloggning som standard är root och nycklar är
långt mycket säkrare. När du väl sätter ett lösenord kräver WebUI:et minst 12 tecken och lagrar bara
en hash, aldrig klartext.

## Bygge

Serverbinären byggs från **upstream [mkj/dropbear](https://github.com/mkj/dropbear)** med en
liten, granskningsbar uppsättning patchar (se [`patches/`](patches/)): en neutral/konfigurerbar
identitetssträng, konfigurationsstyrda sökvägar för `authorized_keys` och lösenordsfilen,
en patch för sessionens hem och inloggningsskal, `/system/bin/sh` som godkänt inloggningsskal på Android samt
ett escapat citattecken i `command="..."` i `authorized_keys` som inte längre avslutar alternativlistan. Dessutom: mappen med de medföljande verktygen, som ges som en öppen deskriptor till en session som inte är root och inte kan gå in i `/data/adb`. Binärerna byggs om lokalt med `scripts/build.sh` och
committas, med sin sha256 i `module/bin/PROVENANCE.json`, som CI kontrollerar innan zip-filen sätts ihop. Se [`.github/workflows/`](.github/workflows/) och
[`CONTRIBUTING.md`](CONTRIBUTING.md).

## Inkrementella uppdateringar (VDLU)

VD Dropbear levererar motorn **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate) (VDLU)** (inbäddad i `module/vdlu/`): modulen uppdaterar sig själv genom att bara hämta de ändrade filerna (innehållsadresserade blobbar + en signerad `manifest.json`), i stället för att ladda ner hela `.zip` på nytt. **Hardened**-profil: ed25519-signaturen är obligatorisk och nedgraderingar blockeras, den fullständiga `.zip` förblir giltig som reserv.

- **På som standard:** motorn kontrollerar den signerade feeden och installerar det som ändrats vid uppstart (i bakgrunden, utan att någonsin blockera den) och när du öppnar WebUI:et. Båda reglagen finns på fliken **Uppdateringar**.
- **LIVE** (ingen omstart): filerna ersätts på plats. En no-op när ingen feed går att nå.
- **Tillstånd** i `/data/adb/vddropbear/vdlu/`, utanför modulen: inställningar och nedladdningar överlever en omflashning, en påbörjad uppdatering gör det inte.
- **WebUI:** en panel **Uppdateringar** med en förloppstoast och en avbrytknapp, en nätverkspolicy och ett tyst läge.

## Dokumentation

<!-- vd-docs -->
- **[Wiki](https://github.com/VD171/VD-dropbear/wiki/sv-Home)**: den fullständiga dokumentationen, att bläddra i online.
- **[Användarguide](https://github.com/VD171/VD-dropbear/wiki/sv-USER-GUIDE)**: installation, nycklar, lösenord, anslutning, filöverföring, BFU/AFU.
- **[Konfiguration](https://github.com/VD171/VD-dropbear/wiki/sv-CONFIGURATION)**: varje inställning, med standardvärden.
- **[Arkitektur](https://github.com/VD171/VD-dropbear/wiki/sv-ARCHITECTURE)** och **[Filstruktur](https://github.com/VD171/VD-dropbear/wiki/sv-FILE-STRUCTURE)**: hur modulen och daemonen fungerar, och var allt finns.
- **[AI-agenter](https://github.com/VD171/VD-dropbear/wiki/sv-AI-AGENTS)**: att använda en autonom agent över SSH, säkert.
- **[Bygge](https://github.com/VD171/VD-dropbear/wiki/sv-BUILDING)**: bygget och historien om crypt()/korskompilering på Android.
- **[Bidra](CONTRIBUTING.md)** och **[Säkerhet](SECURITY.md)**.
- **[Changelog](CHANGELOG.md)** och **[Uppförandekod](CODE_OF_CONDUCT.md)**.

Varje wiki-sida är också översatt till varje språk i språkväljaren ovan, samma källor finns under [`docs/`](docs/).
<!-- /vd-docs -->

## Se även

- **[COPG-VD](https://github.com/VD171/COPG-VD)**: global spoofing av enhetens fingeravtryck, för hela enheten med omfattning per app och ett WebUI.
- **[VDBackup](https://github.com/VD171/VD-Backup)**: fullständig säkerhetskopiering och återställning av appar och data som root, helt styrd från ett WebUI.
- **[VDGoogle](https://github.com/VD171/VD-Google)**: dina Google-tjänster (RCS, Wallet, Play Integrity-intyg), lästa på din enhet via root.
- **[VDInstaller](https://github.com/VD171/VD-Installer)**: en friktionsfri root-sideload-installerare för enstaka, batch- och delade APK:er, med en växel för Play Protect-verifieraren och spoofing av installationskällan.
- **[VDInfos](https://github.com/VD171/VD-Infos)**: en metoddebugger för enheten som läser varje post genom varje metod som kan läsa den och jämför dem sida vid sida.
- **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate)**: en flashlös, inkrementell självuppdateringsmotor inbäddad i KernelSU-, APatch- och Magisk-moduler.
- **[VDModules](https://github.com/VD171/VD-Modules)**: hemmet och katalogen för VD171:s Android-ekosystem.
- **[@VictorGabriel7Dev/build.prop](https://github.com/VictorGabriel7Dev/build.prop)**: en datauppsättning med Pixel-`build.prop`-fingeravtryck (fork av [@T3SL4](https://github.com/0x11DFE)).
- **[@VictorGabriel7Dev/mtproto-store](https://github.com/VictorGabriel7Dev/mtproto-store)**: använd Telegram som ett objektlager från ett litet Go-CLI.

## Kontakter

- https://vd171.ru
- https://vd.priv8.ru
- https://vd171.github.io/VD-Modules/
- **Telegram:** @VD_Priv8 https://t.me/VD_Priv8
- **Channel:** @Priv8_VD https://t.me/Priv8_VD
- **Discord:** @VD.Priv8 https://discord.com/users/1296831918989639721
- **E-mail:** vd.priv8@pm.me
- **XDA-Developers:** @VD171 https://xdaforums.com/m/vd171.4699873/
- **XDA thread:** https://xdaforums.com/t/VD-Dropbear.4808524/
- **GitHub:** @VD171 https://github.com/VD171

## Licens

VD Dropbears egen kod är **Apache-2.0**, se [LICENSE](LICENSE). Modulen paketerar även
tredjepartsbinärer: [Dropbear](https://matt.ucc.asn.au/dropbear/) (MIT-liknande), OpenSSH:s
`sftp-server` och `scp` (BSD), samt `rsync` (GPL-3.0), var och en under sin egen licens, se
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md), inklusive hur vi följer GPL för rsync. Vår
Apache-2.0-kod påverkas inte (GPL-binären är bara aggregerad, inte länkad).

## Varumärken

VD Dropbear är ett oberoende, inofficiellt projekt, inte knutet till eller godkänt av någon tredje
part. "Android" är ett varumärke som tillhör Google LLC. "SSH" är ett registrerat varumärke som
tillhör SSH Communications Security. VD Dropbear körs helt och hållet på din enhet.

## Taggar

`SSH` `Dropbear` `KernelSU` `Magisk` `APatch` `root` `sshd` `remote-access` `openssh-alternative` `Android` `BFU` `VD-dropbear`

---

📣 **Gå med i kanalen för uppdateringar:** @Priv8_VD https://t.me/Priv8_VD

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
  <a href="https://github.com/VD171/VD-dropbear/wiki/nl-Home">Wiki</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/nl-USER-GUIDE">Gebruikershandleiding</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/nl-CONFIGURATION">Configuratie</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/nl-ARCHITECTURE">Architectuur</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/nl-AI-AGENTS">AI-agents</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="https://xdaforums.com/t/VD-Dropbear.4808524/">XDA thread</a>
</p>

> **Languages:** [English](README.md) · [العربية](README.ar.md) · [Čeština](README.cs.md) · [Deutsch](README.de.md) · [Español](README.es.md) · [فارسی](README.fa.md) · [Français](README.fr.md) · [हिन्दी](README.hi.md) · [Bahasa Indonesia](README.id.md) · [Italiano](README.it.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · Nederlands · [Polski](README.pl.md) · [Português](README.pt.md) · [Русский](README.ru.md) · [Svenska](README.sv.md) · [ไทย](README.th.md) · [Türkçe](README.tr.md) · [Українська](README.uk.md) · [Tiếng Việt](README.vi.md) · [中文](README.zh.md)

Een **standalone, volledig configureerbare [Dropbear](https://matt.ucc.asn.au/dropbear/) SSH-server**,
verpakt als een KernelSU-/APatch-/Magisk-module. Hij start op eigen kracht en is van geen enkele andere module afhankelijk.

> ⚠️ **Een login geeft standaard een volledige ROOT-shell.** Behandel dit als de sleutels tot
> het toestel: geef de voorkeur aan publieke sleutels boven wachtwoorden en houd de poort weg van het publieke internet.

## Schermafbeeldingen

<p align="center">
  <img src="screenshots/status.png" width="24%" alt="Status"> <img src="screenshots/settings.png" width="24%" alt="Settings"> <img src="screenshots/keys.png" width="24%" alt="Keys"> <img src="screenshots/passwords.png" width="24%" alt="Passwords">
</p>

## Waarom

De ingebouwde manier van Android om een shell op je eigen telefoon te krijgen is ADB (USB-debugging), en
dat aanzetten is ingrijpend en verraadt je. `adb_enabled` en `development_settings_enabled` zijn instellingen
die iedereen kan lezen: elke app, SDK of antifraude-/RASP-bibliotheek kan ze uitlezen, de verbinding wordt
gelogd, en er is geen ondersteunde manier om te verbergen dat ADB aan is, of ooit aan is geweest. Die
blootstelling volgt je zelfs op een stock, niet-geroote telefoon: om een shell te krijgen moet je het aankondigen.

VD Dropbear is het private alternatief. Op een geroot toestel geeft het je een echte SSH-server: root-shell,
SFTP en rsync over het netwerk, zonder `adb_enabled`-spoor, zonder USB-debug-vlag, met een banner die
de versie verbergt en met inloggegevens die jij beheert. Jouw toegang blijft van jou, in plaats van een
voor iedereen leesbare "ik word gedebugd"-vlag die door alles op het toestel kan worden uitgelezen.

## Functies

- **Eén daemon, altijd.** Hij start bij het opstarten en vanaf de **Action**-knop van de manager, en je kunt
  hem op elk moment **starten / stoppen / herstarten** vanuit de WebUI, nooit meer dan één instantie.
- **Alles is configureerbaar** vanuit de WebUI (of `/data/adb/vddropbear/config`):
  - poort, en bind op loopback / alle / IPv4 / IPv6 / specifieke adressen
  - **starten vóór de eerste ontgrendeling (BFU) of pas erna (AFU)**, één enkele schakelaar
  - authenticatie met publieke sleutel en/of wachtwoord, maximaal aantal auth-pogingen
  - login-shell, `HOME`, extra omgevingsvariabelen
  - inactiviteitstime-out, keepalive, ontvangstvenster
  - lokale / remote port forwarding en gateway ports (allemaal standaard **uit**)
  - type hostsleutel (ed25519 / ecdsa)
- **Verborgen versiebanner.** Het SSH-protocol vereist *een* banner, dus die kan niet worden verwijderd, maar
  VD Dropbear vervangt hem door een die noch de server noch de versie noemt. Aan de sleuteluitwisseling is nog
  steeds te zien dat het een Dropbear is, dus dit verbergt de versie, niet de software.
- **Geheimen verstandig opgeslagen** (zie [Beveiligingsmodel](#beveiligingsmodel)).
- **Neem je eigen inloggegevens mee.** Voeg geautoriseerde sleutels en wachtwoordaccounts toe. Een login draait
  als het account waarmee je je authenticeert: standaard **root**, of een Android-account met minder rechten
  (`shell`, `system`) met een wachtwoord. Inloggen met een sleutel werkt alleen voor root. De WebUI vraagt een
  wachtwoord van minstens 12 tekens en bewaart het nooit in platte tekst.
- **Bestandsoverdracht en synchronisatie ingebouwd.** De bundel bevat `sftp-server`, `scp` en `rsync`, zodat
  SFTP, sshfs, GUI-clients en back-ups allemaal over dezelfde verbinding werken.
- **SSH via USB, zonder ADB.** Zet USB-tethering aan en bind de daemon aan het USB-adres: dezelfde sessie via de kabel, sneller en stabieler dan wifi voor grote overdrachten.
- **Elk toestel en elke emulator.** `arm64-v8a`, `armeabi-v7a`, `x86`, `x86_64`. De daemon is gebouwd voor Android 7.0 en nieuwer, de tools voor bestandsoverdracht voor Android 9.
- **Gelokaliseerde, thematiseerbare WebUI.** De interface spreekt 22 talen (herkent van rechts naar
  links geschreven schrift voor Arabisch en Perzisch), met de thema's **Systeem / Donker / Licht** en
  een aanpasbare interfaceschaal. Elke keuze wordt op het toestel onthouden, allemaal onder **Interface** in het tabblad **Instellingen**.

## AI-agents

Een permanent SSH-eindpunt maakt van je telefoon iets wat een **autonome AI-agent rechtstreeks kan bedienen**.
Elke agent die een shell of SSH-verbinding kan aansturen (Claude Code, aider, een script met een LLM in de lus,
je eigen automatisering) krijgt een echte root-sessie op het toestel, over het netwerk, zonder USB-kabel en
zonder een van ADB's zelfverradende debugvlaggen. De agent ziet een normale Linux-achtige shell en kan:

- bestanden lezen en bewerken, instellingen omzetten, en modules, pakketten en services beheren;
- logs triëren, artefacten ophalen en op aanvraag diagnostiek of forensisch onderzoek uitvoeren;
- bestanden beide kanten op verplaatsen en synchroniseren via `scp` / `sftp` / `rsync`, voor back-ups, migraties of provisioning;
- een hele vloot geroote toestellen vanaf één plek aansturen, elk bereikbaar met zijn eigen sleutel.

Omdat het project **AI-vriendelijk** is gebouwd (een gedocumenteerd configuratiebestand, een expliciet
runtime-[env-contract](patches/README.md), voorspelbare paden en status in platte tekst), kan een agent
ontdekken hoe hij het gebruikt zonder te gissen.

> **Standaard root, dus behandel het als root.** Een standaardlogin komt binnen als root, en je kunt je ook
> aanmelden met een account met minder rechten (`shell`, `system`), zie de
> waarschuwing hieronder. Wanneer je toegang aan een agent geeft, geef hem zijn eigen inloggegevens (niet je
> persoonlijke sleutel) en beperk de binds tot de netwerken die je vertrouwt (een VPN-adres, of loopback als de
> agent op het toestel zelf draait, nooit het open internet). Wil je zijn bereik beperken, wijs hem dan naar een account met minder rechten zoals `shell`,
> dat inloggen met een wachtwoord vereist. Houd wachtwoordauthenticatie anders uit. Een sleutel verwijderen
> blokkeert nieuwe logins, en **Stoppen** in de WebUI sluit ook alle open sessies.

## Installatie

Flash de module-zip in de KernelSU-, APatch- of Magisk-manager (of vanaf de opdrachtregel met
`ksud module install` / `apd module install`) en start het toestel opnieuw op, want pas dan activeert de manager de module. Open daarna
de **WebUI**, stel de poort in en voeg je sleutels toe. Magisk heeft geen eigen WebUI: open de pagina met een app die
WebUI's van modules kan tonen, zoals KsuWebUIStandalone of WebUI X.

## Beveiligingsmodel

### Waar geheimen leven: BFU vs AFU

`/data/adb` is **device-encrypted (DE)** opslag: het wordt ontsleuteld *voordat* de gebruiker de telefoon
ontgrendelt (Before First Unlock), dus alles daar is vóór ontgrendeling leesbaar. `/data/misc_ce` is
**credential-encrypted (CE)**: Android houdt het versleuteld totdat de gebruiker ontgrendelt (After First Unlock).

- **AFU-modus (standaard, `START_IN_BFU=0`):** de daemon wacht op ontgrendeling en leest zijn hostsleutel,
  `authorized_keys` en wachtwoord-hashes uit CE-opslag. Maximale bescherming, SSH werkt pas nadat het toestel
  sinds het opstarten één keer is ontgrendeld.
- **BFU-modus (`START_IN_BFU=1`):** de daemon start vóór ontgrendeling zodat je vroeg via SSH kunt inloggen
  (bijvoorbeeld om het toestel op afstand te ontgrendelen). Zijn geheimen staan dan op DE-opslag en zijn vóór
  ontgrendeling leesbaar, een bewuste en gedocumenteerde afweging. Schakel het alleen in als je SSH vóór
  ontgrendeling nodig hebt.

Als je in de WebUI van modus wisselt, verhuizen de sleutels, wachtwoorden en hostsleutel naar de andere opslag,
zodat er niets leesbaars achterblijft. Bewerk je het configuratiebestand met de hand, verplaats ze dan zelf.

We voegen bewust **geen** eigen versleuteling bovenop CE toe: het is al versleuteld met de inloggegevens van de
gebruiker, en er nog een versleuteling overheen leggen zou een sleutel vereisen die ergens moet staan (op DE zou die
worden blootgesteld, hem afleiden uit de inloggegevens van de gebruiker is slechts CE opnieuw implementeren). Dat
geeft een vals gevoel van veiligheid, geen echte bescherming.

### Wachtwoorden

Inloggen met wachtwoord staat **standaard uit**, omdat een login standaard root is en sleutels veel veiliger zijn. Wanneer
je wel een wachtwoord instelt, vraagt de WebUI minstens 12 tekens en bewaart alleen een hash, nooit platte tekst.

## Bouwen

De serverbinary wordt gebouwd uit **upstream [mkj/dropbear](https://github.com/mkj/dropbear)** met een
kleine, controleerbare set patches (zie [`patches/`](patches/)): een neutrale/configureerbare identiteitsstring,
config-gestuurde paden voor `authorized_keys` en het wachtwoordbestand, een patch voor de sessie-home
en login-shell, `/system/bin/sh` die op Android als login-shell wordt geaccepteerd, en een ge-escapet
aanhalingsteken in een `command="..."` van `authorized_keys` dat de optielijst niet meer beëindigt. Verder: de map met de meegeleverde tools, als open descriptor doorgegeven aan een sessie die niet root is en `/data/adb` niet in kan. De binaries worden lokaal opnieuw gebouwd met `scripts/build.sh` en gecommit, met hun sha256 in `module/bin/PROVENANCE.json`, die de CI controleert voordat ze de zip samenstelt. Zie
[`.github/workflows/`](.github/workflows/) en [`CONTRIBUTING.md`](CONTRIBUTING.md).

## Incrementele updates (VDLU)

VD Dropbear levert de **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate) (VDLU)**-engine mee (ingebed in `module/vdlu/`): de module werkt zichzelf bij door alleen de gewijzigde bestanden op te halen (inhoudsgeadresseerde blobs + een ondertekende `manifest.json`), in plaats van de hele `.zip` opnieuw te downloaden. **Hardened**-profiel: de ed25519-handtekening is verplicht en downgrades worden geblokkeerd, de volledige `.zip` blijft geldig als fallback.

- **Standaard aan:** de engine controleert de ondertekende feed en installeert wat er is gewijzigd bij het opstarten (op de achtergrond, zonder de boot ooit te blokkeren) en wanneer je de WebUI opent. Beide schakelaars staan in het tabblad **Updates**.
- **LIVE** (geen reboot): bestanden worden ter plekke vervangen. Een no-op wanneer geen enkele feed bereikbaar is.
- **Status** in `/data/adb/vddropbear/vdlu/`, buiten de module: instellingen en downloads overleven een reflash, een lopende update niet.
- **WebUI:** een **Updates**-paneel met een voortgangstoast en annuleren, een netwerkbeleid en een stille modus.

## Documentatie

<!-- vd-docs -->
- **[Wiki](https://github.com/VD171/VD-dropbear/wiki/nl-Home)**: de volledige documentatie, online te doorbladeren.
- **[Gebruikershandleiding](https://github.com/VD171/VD-dropbear/wiki/nl-USER-GUIDE)**: installatie, sleutels, wachtwoorden, verbinden, bestandsoverdracht, BFU/AFU.
- **[Configuratie](https://github.com/VD171/VD-dropbear/wiki/nl-CONFIGURATION)**: elke instelling, met standaardwaarden.
- **[Architectuur](https://github.com/VD171/VD-dropbear/wiki/nl-ARCHITECTURE)** en **[Bestandsstructuur](https://github.com/VD171/VD-dropbear/wiki/nl-FILE-STRUCTURE)**: hoe de module en de daemon werken, en waar alles staat.
- **[AI-agents](https://github.com/VD171/VD-dropbear/wiki/nl-AI-AGENTS)**: een autonome agent veilig gebruiken via SSH.
- **[Bouwen](https://github.com/VD171/VD-dropbear/wiki/nl-BUILDING)**: de build en het verhaal van crypt()/cross-compileren op Android.
- **[Bijdragen](CONTRIBUTING.md)** en **[Beveiliging](SECURITY.md)**.
- **[Changelog](CHANGELOG.md)** en **[Gedragscode](CODE_OF_CONDUCT.md)**.

Elke wikipagina is ook vertaald naar elke taal in de schakelaar hierboven, dezelfde bronnen staan onder [`docs/`](docs/).
<!-- /vd-docs -->

## Zie ook

- **[COPG-VD](https://github.com/VD171/COPG-VD)**: globale spoofing van de apparaatvingerafdruk, voor het hele apparaat met bereik per app en een WebUI.
- **[VDBackup](https://github.com/VD171/VD-Backup)**: volledige back-up en herstel van apps en gegevens als root, volledig aangestuurd vanuit een WebUI.
- **[VDGoogle](https://github.com/VD171/VD-Google)**: je Google-diensten (RCS, Wallet, Play Integrity-attestaties), op je apparaat gelezen via root.
- **[VDInstaller](https://github.com/VD171/VD-Installer)**: een moeiteloze root-sideload-installer voor losse, batch- en split-APK's, met een schakelaar voor de Play Protect-verifier en spoofing van de installatiebron.
- **[VDInfos](https://github.com/VD171/VD-Infos)**: een methode-debugger voor het apparaat die elk item leest via elke methode die het kan lezen en ze naast elkaar vergelijkt.
- **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate)**: een flashloze, incrementele zelfupdate-engine, ingebed in KernelSU-, APatch- en Magisk-modules.
- **[VDModules](https://github.com/VD171/VD-Modules)**: de thuisbasis en catalogus van het Android-ecosysteem van VD171.
- **[@VictorGabriel7Dev/build.prop](https://github.com/VictorGabriel7Dev/build.prop)**: een dataset met Pixel-`build.prop`-vingerafdrukken (fork van [@T3SL4](https://github.com/0x11DFE)).
- **[@VictorGabriel7Dev/mtproto-store](https://github.com/VictorGabriel7Dev/mtproto-store)**: gebruik Telegram als objectopslag vanuit een kleine Go-CLI.

## Contacten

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

## Licentie

De eigen code van VD Dropbear is **Apache-2.0**, zie [LICENSE](LICENSE). De module bundelt ook binaries van
derden: [Dropbear](https://matt.ucc.asn.au/dropbear/) (MIT-stijl), OpenSSH's `sftp-server` en `scp` (BSD), en
`rsync` (GPL-3.0), elk onder zijn eigen licentie, zie [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md), inclusief
hoe we voor rsync aan de GPL voldoen. Onze Apache-2.0-code blijft hierdoor onaangetast (de GPL-binary wordt enkel
geaggregeerd, niet gelinkt).

## Handelsmerken

VD Dropbear is een onafhankelijk, niet-officieel project, niet gelieerd aan of onderschreven door enige derde
partij. "Android" is een handelsmerk van Google LLC. "SSH" is een geregistreerd handelsmerk van SSH Communications
Security. VD Dropbear draait volledig op je toestel.

## Labels

`SSH` `Dropbear` `KernelSU` `Magisk` `APatch` `root` `sshd` `remote-access` `openssh-alternative` `Android` `BFU` `VD-dropbear`

---

📣 **Word lid van het kanaal voor updates:** @Priv8_VD https://t.me/Priv8_VD

<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   Configuration reference.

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

> **Languages:** [English](../CONFIGURATION.md) · [العربية](../ar/CONFIGURATION.md) · [Čeština](../cs/CONFIGURATION.md) · [Deutsch](../de/CONFIGURATION.md) · [Español](../es/CONFIGURATION.md) · [فارسی](../fa/CONFIGURATION.md) · [Français](../fr/CONFIGURATION.md) · [हिन्दी](../hi/CONFIGURATION.md) · [Bahasa Indonesia](../id/CONFIGURATION.md) · [Italiano](../it/CONFIGURATION.md) · [日本語](../ja/CONFIGURATION.md) · [한국어](../ko/CONFIGURATION.md) · Nederlands · [Polski](../pl/CONFIGURATION.md) · [Português](../pt/CONFIGURATION.md) · [Русский](../ru/CONFIGURATION.md) · [Svenska](../sv/CONFIGURATION.md) · [ไทย](../th/CONFIGURATION.md) · [Türkçe](../tr/CONFIGURATION.md) · [Українська](../uk/CONFIGURATION.md) · [Tiếng Việt](../vi/CONFIGURATION.md) · [中文](../zh/CONFIGURATION.md)

---

# Configuratie

Instellingen staan in `/data/adb/vddropbear/config` (bij de installatie aangemaakt vanuit `module/common/config.default`). De **WebUI** bewerkt dit bestand voor je, je kunt het ook met de hand bewerken. Het wordt als shell ingelezen, dus gebruik `KEY=value` zonder spaties rond `=`, en zet een waarde met spaties of `;` tussen aanhalingstekens. Instellingen zijn niet geheim en staan op device-encrypted opslag, geheimen (hostsleutels, geautoriseerde sleutels, wachtwoordhashes) staan in de geheimenopslag, nooit hier.

Pas wijzigingen toe door de daemon te herstarten (de **Opslaan en herstarten** van de WebUI doet dit). De laatste configuratie die echt is gestart, wordt bewaard in `config.good`: als een nieuwe niet kan starten, komen de poort, de binds, het ontvangstvenster, het type hostsleutel en `START_IN_BFU` daaruit terug. Die kunnen ruimer zijn dan de nieuwe, dus een login- of forwardingrecht blijft dan alleen aan als beide configuraties het toestaan.

## Algemeen

| Sleutel | Standaard | Betekenis |
|-----|---------|---------|
| `ENABLED` | `1` | Laat de daemon draaien. `0` blokkeert elke start (opstarten, Action, WebUI), en toepassen stopt een draaiende daemon en zijn sessies. |
| `START_IN_BFU` | `0` | `0`: start pas na de eerste ontgrendeling (AFU), geheimen blijven op credential-encrypted (CE) opslag. `1`: start ook vóór de eerste ontgrendeling (BFU), geheimen staan op device-encrypted (DE) opslag, leesbaar vóór ontgrendeling. Wijzigen in de WebUI verplaatst de geheimen, een bewerking met de hand niet. |
| `PORT` | `2222` | Standaard luisterpoort (poorten per bind kunnen die overschrijven in `LISTEN_ADDRESSES`). |

## Luisteren / binds (combineerbaar)

Elke combinatie is toegestaan, de gekozen binds worden samengevoegd. Als je alles leegmaakt, bindt VD Dropbear aan loopback in plaats van aan elke interface.

| Sleutel | Standaard | Betekenis |
|-----|---------|---------|
| `LISTEN_LOOPBACK` | `1` | Luister op `127.0.0.1` / `::1`. Met alleen dit aan kan geen andere machine verbinden, maar elke app op het toestel nog wel. |
| `LISTEN_ALL` | `0` | Luister op elke interface (`0.0.0.0` / `::`), stelt het toestel bloot. |
| `LISTEN_IPV4` | `1` | Neem IPv4-binds op. |
| `LISTEN_IPV6` | `1` | Neem IPv6-binds op. |
| `LISTEN_ADDRESSES` | `""` | Extra specifieke binds, door komma's gescheiden: `addr` (gebruikt `PORT`) of `addr:port`, IPv4 of IPv6. |

Bij het opstarten bindt de daemon een adres dat nog niet bestaat (de wifi verbindt bijvoorbeeld nog) zelf zodra het verschijnt, of de daemon er nu op wachtte om te starten of al op zijn andere adressen draaide. Na een handmatige start toont de status de adressen waarop hij niet kon luisteren: herstart de daemon zodra ze bestaan. Alleen IPv4-adressen worden gecontroleerd: zolang de daemon op een ander adres draait, wordt een ontbrekend IPv6-adres niet getoond en niet opnieuw geprobeerd.

> **SSH via USB (zonder wifi, zonder ADB).** Zet **USB-tethering** op de telefoon aan en voeg het USB-adres (bekijk het met `ip addr`, nieuwere Android-versies wijzigen het) toe aan `LISTEN_ADDRESSES`, met `LISTEN_ALL` uit. De daemon is dan alleen via de kabel bereikbaar, wat voor grote overdrachten meestal sneller en stabieler is dan draadloos. Het adres wordt gebonden wanneer de daemon start, dus zet eerst tethering aan en kies dan **Opslaan en herstarten**.

## Identiteit

| Sleutel | Standaard | Betekenis |
|-----|---------|---------|
| `HIDE_IDENT` | `1` | Gebruikt `IDENT_STRING` als die geldig is. In alle andere gevallen is de banner neutraal (`SSH-2.0-ssh`), ook `0` onthult de versie nooit. |
| `IDENT_STRING` | `""` | Een eigen identiteit: `SSH-2.0-` plus een naam, minder dan 64 tekens, zonder spatie of nog een `-`. Leeg of ongeldig gebruikt de neutrale standaard. |

## Authenticatie

Een login draait als het account waarmee je je authenticeert: standaard **root**, of een account met minder rechten (`shell`). Sleutels zijn de standaard en loggen alleen in als root, `shell` heeft een wachtwoord nodig. Wachtwoorden zijn opt-in.

| Sleutel | Standaard | Betekenis |
|-----|---------|---------|
| `PUBKEY_AUTH` | `1` | Sta login met publieke sleutel toe (leest de geautoriseerde sleutels in de geheimenopslag). |
| `PASSWORD_AUTH` | `0` | Sta wachtwoordlogin toe. Als dit uit staat, wordt de daemon gestart met wachtwoordauthenticatie uitgeschakeld. |
| `MAX_AUTH_TRIES` | `3` | Toegestane mislukte pogingen per verbinding. `0`, leeg of ongeldig betekent `3`. |

## Sessie / omgeving

| Sleutel | Standaard | Betekenis |
|-----|---------|---------|
| `LOGIN_SHELL` | `""` | Login-shell (absoluut pad). Leeg gebruikt de standaard van het account. |
| `HOME_DIR` | `/data/adb` | `HOME` en startmap van de sessie (absoluut pad). Leeg gebruikt de home van root (`/`). Alleen root kan de standaardmap openen. |
| `PASS_ENV` | `1` | Geeft de platformomgeving van de daemon (`BOOTCLASSPATH`, enz.) door aan loginsessies, nodig voor root-ops-tools die via SSH draaien en het Android-framework aanroepen (`am`, `content`, `pm`). |
| `EXTRA_ENV` | `""` | Extra omgevingsvariabelen, `'K=V;K2=V2'` (vereist `PASS_ENV` aan). Een item dat niet de vorm `NAME=value` heeft, wordt overgeslagen. Namen die met `DROPBEAR_` beginnen, worden genegeerd. |
| `IDLE_TIMEOUT` | `0` | Verbreek na N seconden inactiviteit. `0` schakelt dit uit. |
| `KEEPALIVE` | `0` | Stuur elke N seconden een keepalive. `0` schakelt dit uit. |
| `RECEIVE_WINDOW` | `""` | Grootte van het Dropbear-ontvangstvenster. Leeg gebruikt de standaard. |

## Forwarding (standaard uit)

| Sleutel | Standaard | Betekenis |
|-----|---------|---------|
| `ALLOW_LOCAL_FORWARD` | `0` | Sta lokale (`-L`) port forwarding toe. |
| `ALLOW_REMOTE_FORWARD` | `0` | Sta externe (`-R`) port forwarding toe. |
| `GATEWAY_PORTS` | `0` | Laat geforwarde externe poorten aan alle interfaces binden (vereist `ALLOW_REMOTE_FORWARD`). |

## Hostsleutel

| Sleutel | Standaard | Betekenis |
|-----|---------|---------|
| `HOSTKEY_TYPE` | `ed25519` | Type hostsleutel: `ed25519` of `ecdsa`. Wordt bij de eerste start in de geheimenopslag gegenereerd. |

> **RSA is als hostsleuteltype geschrapt**: de verouderde `ssh-rsa`-handtekeningen (SHA-1) zijn onveilig, en `ed25519` en `ECDSA` zijn modern, veel sterker en sneller.

> **Een `ecdsa`-hostsleutel die is gemaakt door een versie vóór v1.17** komt van een Dropbear met een fout in de manier waarop die
> werd gegenereerd (CVE-2026-146431). Verwijder `hostkey_ecdsa` uit de geheimenopslag en herstart om een nieuwe te krijgen.

## De geheimenopslag

Hier niet geconfigureerd, afgeleid van `START_IN_BFU`:

- **AFU (standaard):** `/data/misc_ce/0/vddropbear/secret`: credential-encrypted, alleen beschikbaar nadat je het toestel ontgrendelt.
- **BFU:** `/data/adb/vddropbear/secret`: device-encrypted, leesbaar vóór de eerste ontgrendeling.

Die bevat de hostsleutel, `authorized_keys`, en het `passwd`-hashbestand. Zie [BUILDING.md](BUILDING.md) voor het formaat van de wachtwoordhash.

## Updater

Het tabblad **Updates** bewaart zijn eigen instellingen in `/data/adb/vddropbear/vdlu/config`:

| Sleutel | Standaard | Betekenis |
|-----|---------|---------|
| `auto_on_webui_open` | `1` | Zoek naar updates, en installeer ze, wanneer de WebUI wordt geopend. |
| `auto_on_reboot` | `1` | Hetzelfde bij elke keer opstarten, ook als de daemon is uitgeschakeld. Met `0` wordt een update die al op een herstart wacht toch voltooid. |
| `silent_update` | `0` | Toon de herstartbalk niet. |
| `boot_retry_interval` | `30` | Seconden tussen pogingen bij het opstarten als er geen netwerk is, geen dat `net_policy` toestaat, of de verbinding wegvalt. Na elk mislukt verzoek verdubbelt de wachttijd, tot 15 minuten, zolang het netwerk er blijft. |
| `boot_retry_minutes` | `1440` | Hoe lang er geprobeerd blijft worden. `0` schakelt het opnieuw proberen uit. |
| `net_policy` | `any` | Toegestaan netwerk voor downloads: `any`, `wifi` of `mobile`. De kleine controle op een nieuwe versie gebeurt via elk netwerk. |
| `source` | de publieke feed | Waar de ondertekende feed vandaan komt. |
| `channel` | `stable` | Releasekanaal van de feed. Alleen `stable` bestaat. |
| `profile` | `hardened` | Handtekening verplicht en downgrades geblokkeerd. Laat dit zoals het is. |

De updater wijzigt nooit zijn eigen bestanden (de map `vdlu/` van de module): een nieuwe engine of ondertekensleutel komt alleen binnen door de `.zip` te installeren.
Een nieuwe daemonbinary wordt van kracht bij de volgende herstart van de daemon.

Zet beide `auto_`-sleutels op `0` en de module doet geen enkel netwerkverzoek, tenzij je op een knop drukt.

## Interfacevoorkeuren

De taal, het thema en de interfaceschaal van de WebUI maken **geen** deel uit van deze configuratie.
Het zijn persoonlijke weergave-instellingen, bewaard door de WebUI op het toestel en gekozen onder
**Interface** in het tabblad **Instellingen**, zonder effect op de daemon of het configuratiebestand. Zie de
[gebruikershandleiding](USER-GUIDE.md).

<!-- doc-footer -->

---

> _Deze documentatie is gegenereerd met Claude (Anthropic) en wordt onderhouden door VD171. Correcties en verbeteringen zijn welkom, zie [CONTRIBUTING.md](CONTRIBUTING.md)._

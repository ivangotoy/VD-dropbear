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

> **Languages:** [English](../CONFIGURATION.md) · [العربية](../ar/CONFIGURATION.md) · [Čeština](../cs/CONFIGURATION.md) · [Deutsch](../de/CONFIGURATION.md) · [Español](../es/CONFIGURATION.md) · [فارسی](../fa/CONFIGURATION.md) · [Français](../fr/CONFIGURATION.md) · [हिन्दी](../hi/CONFIGURATION.md) · [Bahasa Indonesia](../id/CONFIGURATION.md) · [Italiano](../it/CONFIGURATION.md) · [日本語](../ja/CONFIGURATION.md) · [한국어](../ko/CONFIGURATION.md) · [Nederlands](../nl/CONFIGURATION.md) · [Polski](../pl/CONFIGURATION.md) · [Português](../pt/CONFIGURATION.md) · [Русский](../ru/CONFIGURATION.md) · Svenska · [ไทย](../th/CONFIGURATION.md) · [Türkçe](../tr/CONFIGURATION.md) · [Українська](../uk/CONFIGURATION.md) · [Tiếng Việt](../vi/CONFIGURATION.md) · [中文](../zh/CONFIGURATION.md)

---

# Konfiguration

Inställningarna ligger i `/data/adb/vddropbear/config` (skapas från `module/common/config.default` vid
installationen). **WebUI:et** redigerar den här filen åt dig, du kan också redigera den för hand. Den
läses in som skal, så använd `KEY=value` utan mellanslag runt `=`, och sätt citattecken runt ett värde som
innehåller mellanslag eller `;`. Inställningar är inte hemliga och
ligger på device-encrypted lagring, hemligheter (värdnycklar, auktoriserade nycklar, lösenordshashar) ligger
i hemlighetslagret, aldrig här.

Tillämpa ändringar genom att starta om daemonen (WebUI:ets **Spara och starta om** gör detta). Den senaste
konfigurationen som verkligen startade sparas i `config.good`: när en ny inte kan starta hämtas port, bindningar,
mottagningsfönster, värdnyckeltyp och `START_IN_BFU` därifrån. De kan vara vidare än de nya, så en behörighet för
inloggning eller vidarebefordran förblir då på bara om båda konfigurationerna ger den.

## Allmänt

| Nyckel | Standard | Betydelse |
|-----|---------|---------|
| `ENABLED` | `1` | Tillåt att daemonen körs. `0` blockerar varje start (uppstart, Action, WebUI), och när det tillämpas stoppas en körande daemon och dess sessioner. |
| `START_IN_BFU` | `0` | `0`: starta först efter första upplåsningen (AFU), hemligheter stannar på credential-encrypted (CE) lagring. `1`: starta även före första upplåsningen (BFU), hemligheter ligger på device-encrypted (DE) lagring, läsbar före upplåsning. Att ändra det i WebUI:et flyttar hemligheterna, en ändring för hand gör det inte. |
| `PORT` | `2222` | Standardport att lyssna på (portar per bindning kan åsidosätta den i `LISTEN_ADDRESSES`). |

## Lyssning / bindningar (kombinerbara)

Vilken kombination som helst är tillåten, de valda bindningarna slås samman. Om du rensar allt binder
VD Dropbear till loopback i stället för till varje gränssnitt.

| Nyckel | Standard | Betydelse |
|-----|---------|---------|
| `LISTEN_LOOPBACK` | `1` | Lyssna på `127.0.0.1` / `::1`. Med bara detta på kan ingen annan dator ansluta, men alla appar på enheten kan det fortfarande. |
| `LISTEN_ALL` | `0` | Lyssna på varje gränssnitt (`0.0.0.0` / `::`), exponerar enheten. |
| `LISTEN_IPV4` | `1` | Inkludera IPv4-bindningar. |
| `LISTEN_IPV6` | `1` | Inkludera IPv6-bindningar. |
| `LISTEN_ADDRESSES` | `""` | Extra specifika bindningar, kommaseparerade: `addr` (använder `PORT`) eller `addr:port`, IPv4 eller IPv6. |

Vid uppstart binder daemonen själv en adress som inte finns ännu (Wi-Fi ansluter fortfarande, till exempel) så snart den dyker upp, oavsett om daemonen väntade på den för att starta eller redan kördes på sina andra adresser. Efter en manuell start visar statusen de adresser den inte kunde lyssna på: starta om daemonen när de finns. Bara IPv4-adresser kontrolleras: så länge daemonen körs på en annan adress varken visas en saknad IPv6-adress eller försöks igen.

> **SSH över USB (utan wifi, utan ADB).** Slå på telefonens **USB-delning** och lägg till dess USB-adress (se den med `ip addr`, nyare Android-versioner ändrar den) i `LISTEN_ADDRESSES`, med `LISTEN_ALL` av. Daemonen nås då bara via kabeln, vilket för stora överföringar oftast är snabbare och stabilare än trådlöst. Adressen binds när daemonen startar, så slå på USB-delningen först och välj sedan **Spara och starta om**.

## Identitet

| Nyckel | Standard | Betydelse |
|-----|---------|---------|
| `HIDE_IDENT` | `1` | Använd `IDENT_STRING` när den är giltig. I alla andra fall är bannern neutral (`SSH-2.0-ssh`), `0` avslöjar aldrig versionen. |
| `IDENT_STRING` | `""` | En egen identitet: `SSH-2.0-` plus ett namn, under 64 tecken, utan mellanslag eller fler `-`. Tom eller ogiltig använder det neutrala standardvärdet. |

## Autentisering

En inloggning körs som det konto du autentiserar dig som: **root** som standard, eller ett konto med lägre behörighet (`shell`). Nycklar är standard och loggar bara in som root, `shell` behöver ett lösenord. Lösenord är tillval.

| Nyckel | Standard | Betydelse |
|-----|---------|---------|
| `PUBKEY_AUTH` | `1` | Tillåt inloggning med publik nyckel (läser de auktoriserade nycklarna i hemlighetslagret). |
| `PASSWORD_AUTH` | `0` | Tillåt inloggning med lösenord. När den är av startas daemonen med lösenordsautentisering inaktiverad. |
| `MAX_AUTH_TRIES` | `3` | Tillåtna misslyckade försök per anslutning. `0`, tomt eller ogiltigt betyder `3`. |

## Session / miljö

| Nyckel | Standard | Betydelse |
|-----|---------|---------|
| `LOGIN_SHELL` | `""` | Inloggningsskal (absolut sökväg). Tom använder kontots standard. |
| `HOME_DIR` | `/data/adb` | Sessionens `HOME` och startkatalog (absolut sökväg). Tom använder roots hem (`/`). Bara root kan gå in i standardkatalogen. |
| `PASS_ENV` | `1` | Skicka daemonens plattformsmiljö (`BOOTCLASSPATH` osv.) till inloggningssessioner, behövs av root-verktyg som körs över SSH och anropar Androids ramverk (`am`, `content`, `pm`). |
| `EXTRA_ENV` | `""` | Extra miljö, `'K=V;K2=V2'` (kräver att `PASS_ENV` är på). En post som inte är `NAME=value` hoppas över. Namn som börjar med `DROPBEAR_` ignoreras. |
| `IDLE_TIMEOUT` | `0` | Koppla ner efter N sekunders inaktivitet. `0` inaktiverar. |
| `KEEPALIVE` | `0` | Skicka en keepalive var N:e sekund. `0` inaktiverar. |
| `RECEIVE_WINDOW` | `""` | Storlek på Dropbears mottagningsfönster. Tom använder standardvärdet. |

## Vidarebefordran (av som standard)

| Nyckel | Standard | Betydelse |
|-----|---------|---------|
| `ALLOW_LOCAL_FORWARD` | `0` | Tillåt lokal (`-L`) portvidarebefordran. |
| `ALLOW_REMOTE_FORWARD` | `0` | Tillåt fjärrportvidarebefordran (`-R`). |
| `GATEWAY_PORTS` | `0` | Låt vidarebefordrade fjärrportar binda till alla gränssnitt (kräver `ALLOW_REMOTE_FORWARD`). |

## Värdnyckel

| Nyckel | Standard | Betydelse |
|-----|---------|---------|
| `HOSTKEY_TYPE` | `ed25519` | Typ av värdnyckel: `ed25519` eller `ecdsa`. Genereras vid första starten till hemlighetslagret. |

> **RSA togs bort som värdnyckeltyp**: dess föråldrade `ssh-rsa`-signaturer (SHA-1) är osäkra, och `ed25519` och `ECDSA` är moderna, mycket starkare och snabbare.

> **En `ecdsa`-värdnyckel skapad av en version före v1.17** kommer från en Dropbear med ett fel i hur den genererade sådana nycklar
> (CVE-2026-146431). Ta bort `hostkey_ecdsa` från hemlighetslagret och starta om för att få en ny.

## Hemlighetslagret

Konfigureras inte här, löses upp utifrån `START_IN_BFU`:

- **AFU (standard):** `/data/misc_ce/0/vddropbear/secret`: credential-encrypted, tillgänglig först
  efter att du låst upp enheten.
- **BFU:** `/data/adb/vddropbear/secret`: device-encrypted, läsbar före första upplåsningen.

Det innehåller värdnyckeln, `authorized_keys` och `passwd`-hashfilen. Se
[BUILDING.md](BUILDING.md) för lösenordshashens format.

## Uppdateraren

Fliken **Uppdateringar** har sina egna inställningar i `/data/adb/vddropbear/vdlu/config`:

| Nyckel | Standard | Betydelse |
|-----|---------|---------|
| `auto_on_webui_open` | `1` | Sök efter uppdateringar, och installera dem, när WebUI:et öppnas. |
| `auto_on_reboot` | `1` | Samma sak vid varje uppstart, även när daemonen är inaktiverad. Med `0` slutförs ändå en uppdatering som redan väntar på en omstart. |
| `silent_update` | `0` | Visa inte omstartsfältet. |
| `boot_retry_interval` | `30` | Sekunder mellan försöken vid start när det inte finns något nät, inget som `net_policy` tillåter, eller anslutningen bryts. Efter varje misslyckad begäran fördubblas väntan, upp till 15 minuter, så länge nätet finns kvar. |
| `boot_retry_minutes` | `1440` | Hur länge försöken ska fortsätta. `0` inaktiverar nya försök. |
| `net_policy` | `any` | Tillåtet nätverk för nedladdningar: `any`, `wifi` eller `mobile`. Den lilla kontrollen av om det finns en ny version görs på alla nätverk. |
| `source` | den publika feeden | Varifrån den signerade feeden läses. |
| `channel` | `stable` | Feedens utgåvekanal. Bara `stable` finns. |
| `profile` | `hardened` | Signatur krävs och nedgraderingar blockeras. Låt den vara som den är. |

Uppdateraren ändrar aldrig sina egna filer (modulens mapp `vdlu/`): en ny motor eller signeringsnyckel kommer bara genom att installera `.zip`.
En ny daemonbinär börjar gälla vid nästa omstart av daemonen.

Sätt båda `auto_`-nycklarna till `0` så gör modulen inga nätverksanrop om du inte trycker på en knapp.

## Gränssnittsinställningar

WebUI:ets språk, tema och gränssnittsskala är **inte** en del av den här konfigurationen. De är
personliga visningsinställningar, som WebUI:et behåller på enheten och som väljs under
**Gränssnitt** på dess flik **Inställningar**, utan påverkan på daemonen eller konfigurationsfilen. Se
[användarguiden](USER-GUIDE.md).

<!-- doc-footer -->

---

> _Denna dokumentation genererades med Claude (Anthropic) och underhålls av VD171. Rättelser och förbättringar välkomnas, se [CONTRIBUTING.md](CONTRIBUTING.md)._

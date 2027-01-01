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

> **Languages:** [English](../CONFIGURATION.md) · [العربية](../ar/CONFIGURATION.md) · Čeština · [Deutsch](../de/CONFIGURATION.md) · [Español](../es/CONFIGURATION.md) · [فارسی](../fa/CONFIGURATION.md) · [Français](../fr/CONFIGURATION.md) · [हिन्दी](../hi/CONFIGURATION.md) · [Bahasa Indonesia](../id/CONFIGURATION.md) · [Italiano](../it/CONFIGURATION.md) · [日本語](../ja/CONFIGURATION.md) · [한국어](../ko/CONFIGURATION.md) · [Nederlands](../nl/CONFIGURATION.md) · [Polski](../pl/CONFIGURATION.md) · [Português](../pt/CONFIGURATION.md) · [Русский](../ru/CONFIGURATION.md) · [Svenska](../sv/CONFIGURATION.md) · [ไทย](../th/CONFIGURATION.md) · [Türkçe](../tr/CONFIGURATION.md) · [Українська](../uk/CONFIGURATION.md) · [Tiếng Việt](../vi/CONFIGURATION.md) · [中文](../zh/CONFIGURATION.md)

---

# Konfigurace

Nastavení jsou v `/data/adb/vddropbear/config` (při instalaci naplněna z
`module/common/config.default`). **WebUI** tento soubor upravuje za vás, můžete jej upravit i ručně.
Načítá se jako shell, takže používejte `KEY=value` bez mezer kolem `=` a hodnotu obsahující mezery nebo `;`
uzavřete do uvozovek. Nastavení nejsou tajná a leží na
úložišti šifrovaném zařízením, tajemství (hostitelské klíče, autorizované klíče, hashe hesel) leží
v úložišti tajemství, nikdy ne tady.

Změny uplatníte restartem démona (dělá to tlačítko **Uložit a restartovat** ve WebUI). Poslední konfigurace, která
skutečně naběhla, se uchovává v `config.good`: když nová naběhnout nemůže, vrátí se odtud její port, vazby, přijímací okno,
typ hostitelského klíče a `START_IN_BFU`. Ty mohou být širší než nové,
takže oprávnění k přihlášení nebo přesměrování pak zůstane zapnuté jen tehdy, když je povolují obě konfigurace.

## Obecné

| Klíč | Výchozí | Význam |
|-----|---------|---------|
| `ENABLED` | `1` | Povolí démonovi běžet. `0` zablokuje každé spuštění (při startu, přes Action i z WebUI) a po uplatnění zastaví běžícího démona i jeho relace. |
| `START_IN_BFU` | `0` | `0`: spustit až po prvním odemčení (AFU), tajemství zůstanou na úložišti šifrovaném přihlašovacími údaji (CE). `1`: spustit i před prvním odemčením (BFU), tajemství leží na úložišti šifrovaném zařízením (DE), čitelném před odemčením. Změna ve WebUI tajemství přesune, ruční úprava ne. |
| `PORT` | `2222` | Výchozí port pro naslouchání (porty jednotlivých vazeb jej mohou přepsat v `LISTEN_ADDRESSES`). |

## Naslouchání / vazby (skládatelné)

Povolena je libovolná kombinace, vybrané vazby se sloučí. Pokud vše vymažete, VD Dropbear naváže na loopback místo na všechna rozhraní.

| Klíč | Výchozí | Význam |
|-----|---------|---------|
| `LISTEN_LOOPBACK` | `1` | Naslouchat na `127.0.0.1` / `::1`. Je-li zapnuté jen toto, žádný jiný počítač se nepřipojí, ale každá aplikace v zařízení ano. |
| `LISTEN_ALL` | `0` | Naslouchat na každém rozhraní (`0.0.0.0` / `::`), vystaví zařízení. |
| `LISTEN_IPV4` | `1` | Zahrnout vazby IPv4. |
| `LISTEN_IPV6` | `1` | Zahrnout vazby IPv6. |
| `LISTEN_ADDRESSES` | `""` | Další konkrétní vazby oddělené čárkami: `addr` (použije `PORT`) nebo `addr:port`, IPv4 nebo IPv6. |

Při startu systému naváže démon adresu, která ještě neexistuje (například se Wi-Fi teprve připojuje), sám, jakmile se objeví, ať už na ni čekal se spuštěním, nebo už běžel na ostatních adresách. Po ručním spuštění ukazuje stav adresy, na kterých nemohl naslouchat: až budou existovat, restartujte démona. Kontrolují se jen adresy IPv4: dokud démon běží na jiné adrese, chybějící adresa IPv6 se neukáže ani se nezkouší znovu.

> **SSH přes USB (bez wifi, bez ADB).** Zapněte v telefonu **USB tethering** a přidejte jeho USB adresu (zjistíte ji pomocí `ip addr`, novější verze Androidu ji mění) do `LISTEN_ADDRESSES` s vypnutým `LISTEN_ALL`. Démon je pak dostupný jen přes kabel, což bývá u velkých přenosů rychlejší a stabilnější než bezdrátově. Adresa se naváže při startu démona, takže nejdřív zapněte tethering a potom použijte **Uložit a restartovat**.

## Identita

| Klíč | Výchozí | Význam |
|-----|---------|---------|
| `HIDE_IDENT` | `1` | Použít `IDENT_STRING`, pokud je platný. Ve všech ostatních případech je banner neutrální (`SSH-2.0-ssh`), `0` nikdy neprozradí verzi. |
| `IDENT_STRING` | `""` | Vlastní identita: `SSH-2.0-` a název, méně než 64 znaků, bez mezery a bez dalšího `-`. Prázdná nebo neplatná hodnota použije neutrální výchozí. |

## Ověřování

Přihlášení běží pod účtem, kterým se ověříte: ve výchozím nastavení **root**, nebo účet s nižšími oprávněními (`shell`). Klíče jsou výchozí a přihlašují jen jako root, `shell` potřebuje heslo. Hesla jsou volitelná.

| Klíč | Výchozí | Význam |
|-----|---------|---------|
| `PUBKEY_AUTH` | `1` | Povolit přihlášení veřejným klíčem (čte autorizované klíče v úložišti tajemství). |
| `PASSWORD_AUTH` | `0` | Povolit přihlášení heslem. Když je vypnuto, démon se spouští s vypnutým ověřováním heslem. |
| `MAX_AUTH_TRIES` | `3` | Povolený počet neúspěšných pokusů na jedno spojení. `0`, prázdná nebo neplatná hodnota znamená `3`. |

## Relace / prostředí

| Klíč | Výchozí | Význam |
|-----|---------|---------|
| `LOGIN_SHELL` | `""` | Přihlašovací shell (absolutní cesta). Prázdná hodnota použije výchozí účtu. |
| `HOME_DIR` | `/data/adb` | `HOME` a počáteční adresář relace (absolutní cesta). Prázdná hodnota použije domovský adresář roota (`/`). Do výchozího adresáře má přístup jen root. |
| `PASS_ENV` | `1` | Relace zdědí platformové prostředí démona (`BOOTCLASSPATH` atd.). Nutné pro root-ops nástroje spouštěné přes SSH, které volají Android framework (`am`, `content`, `pm`). |
| `EXTRA_ENV` | `""` | Další prostředí, `'K=V;K2=V2'` (vyžaduje zapnuté `PASS_ENV`). Položka, která nemá tvar `NAME=value`, se přeskočí. Názvy začínající na `DROPBEAR_` se ignorují. |
| `IDLE_TIMEOUT` | `0` | Odpojit po N sekundách nečinnosti. `0` vypíná. |
| `KEEPALIVE` | `0` | Posílat keepalive každých N sekund. `0` vypíná. |
| `RECEIVE_WINDOW` | `""` | Velikost přijímacího okna Dropbearu. Prázdná hodnota použije výchozí. |

## Přesměrování (ve výchozím stavu vypnuto)

| Klíč | Výchozí | Význam |
|-----|---------|---------|
| `ALLOW_LOCAL_FORWARD` | `0` | Povolit místní (`-L`) přesměrování portů. |
| `ALLOW_REMOTE_FORWARD` | `0` | Povolit vzdálené (`-R`) přesměrování portů. |
| `GATEWAY_PORTS` | `0` | Umožnit přesměrovaným vzdáleným portům navázat na všechna rozhraní (vyžaduje `ALLOW_REMOTE_FORWARD`). |

## Hostitelský klíč

| Klíč | Výchozí | Význam |
|-----|---------|---------|
| `HOSTKEY_TYPE` | `ed25519` | Typ hostitelského klíče: `ed25519` nebo `ecdsa`. Vygeneruje se při prvním spuštění do úložiště tajemství. |

> **RSA byl vyřazen jako typ hostitelského klíče**: jeho zastaralé podpisy `ssh-rsa` (SHA-1) jsou nebezpečné, zatímco `ed25519` a `ECDSA` jsou moderní, mnohem silnější a rychlejší.

> **Hostitelský klíč `ecdsa` vytvořený verzí starší než v1.17** pochází z Dropbearu s chybou v generování těchto klíčů
> (CVE-2026-146431). Smažte `hostkey_ecdsa` z úložiště tajemství a restartujte démona, tím získáte nový.

## Úložiště tajemství

Nekonfiguruje se zde, určuje se z `START_IN_BFU`:

- **AFU (výchozí):** `/data/misc_ce/0/vddropbear/secret`: šifrováno přihlašovacími údaji, dostupné
  až po odemčení zařízení.
- **BFU:** `/data/adb/vddropbear/secret`: šifrováno zařízením, čitelné před prvním odemčením.

Obsahuje hostitelský klíč, `authorized_keys` a soubor hashů `passwd`. Formát hashe hesla viz
[BUILDING.md](BUILDING.md).

## Aktualizátor

Karta **Aktualizace** má vlastní nastavení v `/data/adb/vddropbear/vdlu/config`:

| Klíč | Výchozí | Význam |
|-----|---------|---------|
| `auto_on_webui_open` | `1` | Zkontrolovat aktualizace a nainstalovat je při otevření WebUI. |
| `auto_on_reboot` | `1` | Totéž při každém startu, i když je démon vypnutý. Při `0` se aktualizace, která už čeká na restart, přesto dokončí. |
| `silent_update` | `0` | Nezobrazovat lištu restartu. |
| `boot_retry_interval` | `30` | Počet sekund mezi pokusy při startu, když není síť, žádná povolená v `net_policy`, nebo se spojení přeruší. Po každém neúspěšném požadavku se čekání zdvojnásobí, až na 15 minut, dokud je síť k dispozici. |
| `boot_retry_minutes` | `1440` | Jak dlouho to zkoušet. `0` opakování vypne. |
| `net_policy` | `any` | Síť povolená pro stahování: `any`, `wifi` nebo `mobile`. Drobná kontrola nové verze probíhá na jakékoli síti. |
| `source` | veřejný kanál | Odkud se čte podepsaný kanál. |
| `channel` | `stable` | Kanál vydání, ze kterého aktualizace pocházejí. Existuje jen `stable`. |
| `profile` | `hardened` | Podpis je povinný a downgrady jsou blokovány. Ponechte, jak je. |

Aktualizátor nikdy nemění vlastní soubory (složka `vdlu/` modulu): nový engine nebo podpisový klíč přijde jen instalací `.zip`.
Nová binárka démona se projeví při příštím restartu démona.

Nastavte oba klíče `auto_` na `0` a modul neprovede žádný síťový požadavek, dokud nestisknete tlačítko.

## Předvolby rozhraní

Jazyk, motiv a měřítko rozhraní WebUI **nejsou** součástí této konfigurace. Jsou to osobní nastavení
zobrazení, která si WebUI drží na zařízení a volí se v sekci **Rozhraní** na jeho kartě **Nastavení**, bez vlivu na démona
nebo konfigurační soubor. Viz [uživatelská příručka](USER-GUIDE.md).

<!-- doc-footer -->

---

> _Tato dokumentace byla vytvořena pomocí Claude (Anthropic) a spravuje ji VD171. Opravy a vylepšení jsou vítány, viz [CONTRIBUTING.md](CONTRIBUTING.md)._

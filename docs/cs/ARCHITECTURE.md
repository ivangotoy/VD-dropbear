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

> **Languages:** [English](../ARCHITECTURE.md) · [العربية](../ar/ARCHITECTURE.md) · Čeština · [Deutsch](../de/ARCHITECTURE.md) · [Español](../es/ARCHITECTURE.md) · [فارسی](../fa/ARCHITECTURE.md) · [Français](../fr/ARCHITECTURE.md) · [हिन्दी](../hi/ARCHITECTURE.md) · [Bahasa Indonesia](../id/ARCHITECTURE.md) · [Italiano](../it/ARCHITECTURE.md) · [日本語](../ja/ARCHITECTURE.md) · [한국어](../ko/ARCHITECTURE.md) · [Nederlands](../nl/ARCHITECTURE.md) · [Polski](../pl/ARCHITECTURE.md) · [Português](../pt/ARCHITECTURE.md) · [Русский](../ru/ARCHITECTURE.md) · [Svenska](../sv/ARCHITECTURE.md) · [ไทย](../th/ARCHITECTURE.md) · [Türkçe](../tr/ARCHITECTURE.md) · [Українська](../uk/ARCHITECTURE.md) · [Tiếng Việt](../vi/ARCHITECTURE.md) · [中文](../zh/ARCHITECTURE.md)

---

# Architektura

VD Dropbear je modul pro KernelSU / APatch / Magisk, který spouští právě jednoho démona Dropbear SSH, řízeného výhradně konfigurací. Na serveru SSH není nic napevno svázáno s jedním zařízením, vše
specifické je buď běhová konfigurace, nebo tajemství.

## Součásti

- `module/common/vddropbear.sh`, základní knihovna: načte konfiguraci (s bezpečnými vestavěnými
  výchozími hodnotami), určí úložiště tajemství, zajistí hostitelský klíč, sestaví vektor argumentů
  Dropbearu a spravuje jedinou instanci démona (start / stop / stav / restart).
- `module/service.sh`: vstupní bod při startu. Respektuje politiku spuštění BFU/AFU, v režimu AFU
  čeká na odemčení úložiště šifrovaného přihlašovacími údaji, aniž by blokoval start.
- `module/action.sh`, tlačítko **Action** ve správci: spustí démona, nebo ohlásí jeho stav, pokud už běží. Nikdy nečte stdin
  a odpojí démona do vlastní relace, takže se správce nezasekne.
- `module/common/vddb-webui.sh` + `module/webroot/index.html`: backend WebUI a jeho stránka.
- `patches/`: malé, auditovatelné záplaty aplikované na upstreamový Dropbear při sestavení.
- `scripts/build.sh`, `scripts/build-bundles.sh`: sestavení. `.github/workflows/release.yml`: ruční
  dispatch, který znovu sestaví binárky, prokáže, že se shodují s commitnutými, zazipuje strom a publikuje
  vydání. To je release upstreamu; releasy tohoto forku vznikají pomocí `.forgejo/module-ci.sh` a `.forgejo/module-ci.conf`, workflow GitHubu tu neběží.

## Životní cyklus démona (jediná instance)

`vddb_start` načte konfiguraci, zajistí existenci hostitelského klíče, zastaví případný běžící naslouchající
proces, spustí jednoho démona a počká, až naběhne. Každá otevřená relace je forkem naslouchajícího procesu se
stejným názvem, proto se naslouchající proces určuje podle souboru pid. Restart vymění jen naslouchající proces
a otevřené relace přežijí, kdežto `vddb_stop_all` (**Zastavit** ve WebUI nebo `ENABLED=0`) ukončí i je.
Konfigurace, která nikdy nenaběhla a selže, se spustí znovu se spouštěcím nastavením poslední funkční
(`config.good`), a to při startu, přes Action i z WebUI. Binárka se dodává jako `vddropbear`, takže název jejího procesu
přesně odpovídá `pgrep -x` (Android `mksh` nemá `exec -a`). Spouští se přes `setsid`, aby se odpojila
od skupiny procesů volajícího: právě to brání tomu, aby se tlačítko Action ve správci zablokovalo.

`setsid` nikdy nepokrýval cgroups a ta mezera byla skutečná regrese: tlačítko Action i WebUI běží
uvnitř aplikace správce, takže démon spuštěný z kteréhokoli z nich zdědil freezer cgroup aplikace
(`/apps/uid_<uid>/pid_<pid>`). Android `CachedAppOptimizer` tuto cgroup zmrazí, jakmile aplikaci uloží
do mezipaměti, a démon je zmražen s ní, přestože stále drží svůj naslouchající soket. TCP spojení se dál navazují, protože backlog žije v jádře, ale nic nevolá `accept()`, takže klienti uvíznou na
"Connection established ... Local version string" bez chyby na kterékoli straně a `/proc/<pid>/wchan`
ukazuje `do_freezer_trap` místo `do_select`. `vddb_escape_freezer` nyní před forkem přesune spouštěcí
shell do kořenové cgroup (které se freezer nikdy nedotkne), takže démon zdědí tento odchod. Při startu
jde o no-op (už je na `/`) i na platformách bez freezeru, nezjednodušujte spouštění zpět na holý
`setsid`.

Spuštění při startu systému, které selže nebo nechá některou adresu z `LISTEN_ADDRESSES` nenavázanou, se na pozadí opakuje stále méně často, dokud nejsou navázané všechny adresy nebo dokud někdo démona nezastaví. Adresy IPv6 se nekontrolují. Spuštění a zastavení se nikdy nepřekrývají: jediný zámek řadí za sebe opakování při startu systému, tlačítko Action a WebUI. Log démona se zkrátí na nejnovější část, jakmile překročí 1 MiB.

## Úložiště tajemství (CE vs DE, BFU vs AFU)

Nastavení nejsou tajná a leží na úložišti šifrovaném zařízením (`/data/adb/vddropbear`), čitelném při
startu. Tajemství (hostitelský klíč, `authorized_keys`, hashe hesel) jsou ve výchozím nastavení na
úložišti **šifrovaném přihlašovacími údaji** (`/data/misc_ce/0/vddropbear`), které se odemkne až po
ověření uživatele. Zapnutí `START_IN_BFU` přesune tajemství na úložiště šifrované zařízením, aby mohl
démon běžet před prvním odemčením, za cenu toho, že jsou tato tajemství čitelná dříve. Když nastavení změní
WebUI, přenese tajemství do nového úložiště a starou kopii odstraní.

## Sada záplat

Server SSH zůstává upstreamovým Dropbearem, naše změny jsou jen několik přezkoumatelných záplat (viz
[patches/README.md](../../patches/README.md)):

- neutrální banner identity konfigurovatelný za běhu;
- `authorized_keys` čtené z cesty nastavené prostředím (aby klíče ležely v úložišti tajemství);
- ověřování heslem proti souboru hashů PBKDF2 místo systémového `crypt()`/shadow, který Androidu
  chybí (viz [BUILDING.md](BUILDING.md));
- oprava domovského adresáře relace a přihlašovacího shellu, aby `HOME_DIR` a `LOGIN_SHELL` měly
  účinek (bionic nemá `/etc/passwd`, takže bez ní byly domov a shell roota napevno dané);
- `/system/bin/sh` se na Androidu přijímá jako přihlašovací shell, protože tam není `/etc/shells`;
- escapovaná `\"` uvnitř `command="..."` v `authorized_keys` už neukončí seznam voleb;
- složka přibalených nástrojů, předaná jako otevřený deskriptor relaci, která není root a do `/data/adb` nemůže vstoupit.

## WebUI

Statická stránka ve WebUI správce (KernelSU / APatch / WebUI-X). Řídí
`module/common/vddb-webui.sh` přes most `ksu.exec`: stav, start/stop/restart, čtení/zápis konfigurace
a správu klíčů a účtů s heslem. Data procházejí mostem zakódovaná v base64 nebo v uvozovkách shellu, takže je shell
nikdy neinterpretuje, hashe hesel se počítají v prohlížeči pomocí WebCrypto, takže heslo v čitelné
podobě nikdy stránku neopustí.

<!-- doc-footer -->

---

> _Tato dokumentace byla vytvořena pomocí Claude (Anthropic) a spravuje ji VD171. Opravy a vylepšení jsou vítány, viz [CONTRIBUTING.md](CONTRIBUTING.md)._

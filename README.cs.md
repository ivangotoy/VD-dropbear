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
  <a href="https://github.com/VD171/VD-dropbear/wiki/cs-Home">Wiki</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/cs-USER-GUIDE">Uživatelská příručka</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/cs-CONFIGURATION">Konfigurace</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/cs-ARCHITECTURE">Architektura</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/cs-AI-AGENTS">AI agenti</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="https://xdaforums.com/t/VD-Dropbear.4808524/">XDA thread</a>
</p>

> **Languages:** [English](README.md) · [العربية](README.ar.md) · Čeština · [Deutsch](README.de.md) · [Español](README.es.md) · [فارسی](README.fa.md) · [Français](README.fr.md) · [हिन्दी](README.hi.md) · [Bahasa Indonesia](README.id.md) · [Italiano](README.it.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Nederlands](README.nl.md) · [Polski](README.pl.md) · [Português](README.pt.md) · [Русский](README.ru.md) · [Svenska](README.sv.md) · [ไทย](README.th.md) · [Türkçe](README.tr.md) · [Українська](README.uk.md) · [Tiếng Việt](README.vi.md) · [中文](README.zh.md)

**Samostatný, plně konfigurovatelný SSH server [Dropbear](https://matt.ucc.asn.au/dropbear/)**
zabalený jako modul pro KernelSU / APatch / Magisk. Spouští se sám a nezávisí na žádném jiném modulu.

> ⚠️ **Přihlášení ve výchozím nastavení dává plný ROOT shell.** Berte to jako klíče od zařízení:
> dávejte přednost veřejným klíčům před hesly a nenechávejte port vystavený do veřejného internetu.

## Snímky obrazovky

<p align="center">
  <img src="screenshots/status.png" width="24%" alt="Status"> <img src="screenshots/settings.png" width="24%" alt="Settings"> <img src="screenshots/keys.png" width="24%" alt="Keys"> <img src="screenshots/passwords.png" width="24%" alt="Passwords">
</p>

## Proč

Vestavěný způsob, jak v Androidu získat shell na vlastním telefonu, je ADB (ladění přes USB), a jeho
zapnutí je invazivní a samo vás prozradí. Nastavení `adb_enabled` a `development_settings_enabled`
jsou čitelná pro kohokoli: může je přečíst jakákoli aplikace, SDK nebo protipodvodová / RASP
knihovna, připojení se loguje a neexistuje podporovaný způsob, jak skrýt, že ADB je nebo někdy bylo
zapnuté. Toto odhalení vás pronásleduje i na továrním, nerootnutém telefonu: abyste získali shell, musíte
to oznámit.

VD Dropbear je soukromá alternativa. Na rootnutém zařízení vám dá skutečný SSH server: root shell,
SFTP a rsync přes síť, bez prozrazujícího `adb_enabled`, bez příznaku ladění přes USB, s bannerem, který skrývá verzi, a s přihlašovacími údaji, které máte pod kontrolou. Váš přístup
zůstává váš, místo globálně čitelného příznaku „jsem laděn“, který může přečíst cokoli na zařízení.

## Funkce

- **Jeden démon, vždy.** Spouští se při startu a tlačítkem **Action** ve správci a kdykoli jej můžete
  **spustit / zastavit / restartovat** z WebUI, nikdy neběží víc než jedna instance.
- **Vše je konfigurovatelné** z WebUI (nebo `/data/adb/vddropbear/config`):
  - port a vazba na loopback / vše / IPv4 / IPv6 / konkrétní adresy
  - **start před prvním odemčením (BFU), nebo až po něm (AFU)**, jediný přepínač
  - ověřování veřejným klíčem a/nebo heslem, maximální počet pokusů o ověření
  - přihlašovací shell, `HOME`, další proměnné prostředí
  - časový limit nečinnosti, keepalive, přijímací okno
  - místní / vzdálené přesměrování portů a porty brány (vše ve výchozím stavu **vypnuto**)
  - typ hostitelského klíče (ed25519 / ecdsa)
- **Skrytý verzový banner.** Protokol SSH vyžaduje *nějaký* banner, takže jej nelze odstranit, ale VD
  Dropbear jej nahradí takovým, který neuvádí ani server, ani jeho verzi. Z výměny klíčů se stále dá poznat,
  že jde o Dropbear, takže se skrývá verze, ne samotný software.
- **Tajemství uložená rozumně** (viz [Bezpečnostní model](#bezpečnostní-model)).
- **Přineste si vlastní přihlašovací údaje.** Přidejte autorizované klíče a účty s heslem. Přihlášení běží
  jako účet, pod kterým se ověříte: ve výchozím nastavení **root**, nebo s heslem účet Androidu s nižšími
  oprávněními (`shell`, `system`). Přihlášení klíčem funguje jen pro roota. WebUI
  vyžaduje heslo o délce alespoň 12 znaků a nikdy ho neukládá v otevřené podobě.
- **Přenos souborů a synchronizace vestavěné.** Balíček obsahuje `sftp-server`, `scp` a `rsync`,
  takže SFTP, sshfs, grafičtí klienti i zálohy fungují přes totéž připojení.
- **SSH přes USB, bez ADB.** Zapněte USB tethering a navažte démona na USB adresu: stejná relace přes kabel, rychlejší a stabilnější než wifi u velkých přenosů.
- **Každé zařízení i emulátor.** `arm64-v8a`, `armeabi-v7a`, `x86`, `x86_64`. Démon je sestaven pro Android 7.0 a novější, nástroje pro přenos souborů pro Android 9.
- **Lokalizované WebUI s volitelnými motivy.** Rozhraní mluví 22 jazyky (s ohledem na psaní zprava
  doleva pro arabštinu a perštinu), s motivy **Systém / Tmavý / Světlý** a nastavitelným měřítkem
  rozhraní. Každá volba se pamatuje na zařízení, vše v sekci **Rozhraní** na kartě **Nastavení**.

## AI agenti

Stálý SSH endpoint promění váš telefon v něco, co může **autonomní AI agent řídit přímo**. Jakýkoli
agent schopný ovládat shell nebo SSH připojení (Claude Code, aider, skript se smyčkou LLM, vaše
vlastní automatizace) získá skutečnou root relaci na zařízení, přes síť, bez USB kabelu a bez
jakýchkoli prozrazujících ladicích příznaků ADB. Agent vidí běžný shell podobný Linuxu a může:

- číst a upravovat soubory, přepínat nastavení a spravovat moduly, balíčky a služby;
- třídit logy, stahovat artefakty a na vyžádání spouštět diagnostiku či forenzní analýzu;
- přesouvat a synchronizovat soubory oběma směry přes `scp` / `sftp` / `rsync`, pro zálohy, migrace nebo nasazení;
- řídit celou flotilu rootnutých zařízení z jednoho místa, každé dostupné svým vlastním klíčem.

Protože je projekt postavený tak, aby byl **přátelský k AI** (zdokumentovaný konfigurační soubor,
explicitní [kontrakt prostředí](patches/README.md) za běhu, předvídatelné cesty a stav v otevřeném
textu), agent dokáže zjistit, jak jej používat, bez dohadů.

> **Ve výchozím nastavení root, tak s tím zacházejte jako s rootem.** Výchozí přihlášení přistane jako
> root, ale přihlásit se můžete i pod účtem s nižšími oprávněními (`shell`, `system`), viz varování
> níže. Když předáváte přístup agentovi, dejte mu vlastní přihlašovací údaje (ne svůj osobní klíč) a omezte
> vazby na sítě, kterým důvěřujete (adresa VPN, nebo loopback, když agent běží přímo na zařízení, nikdy otevřený internet). Chcete-li omezit jeho
> dosah, nasměrujte ho na účet s nižšími oprávněními, například `shell`, který vyžaduje přihlášení heslem,
> jinak nechte ověřování heslem vypnuté. Odebrání klíče zablokuje nová přihlášení a **Zastavit** ve WebUI
> navíc ukončí všechny otevřené relace.

## Instalace

Nahrajte zip modulu ve správci KernelSU, APatch nebo Magisk (nebo z příkazové řádky pomocí
`ksud module install` / `apd module install`) a restartujte zařízení, teprve tehdy správce modul aktivuje. Pak otevřete jeho **WebUI**,
nastavte port a přidejte své klíče. Magisk vlastní WebUI nemá: otevřete stránku v aplikaci, která
zobrazuje WebUI modulů, například KsuWebUIStandalone nebo WebUI X.

## Bezpečnostní model

### Kde leží tajemství: BFU vs AFU

`/data/adb` je úložiště **šifrované zařízením (DE)**: dešifruje se *dříve*, než uživatel
telefon odemkne (Before First Unlock), takže cokoli tam je čitelné před odemčením. `/data/misc_ce`
je **šifrované přihlašovacími údaji (CE)**: Android jej drží zašifrované, dokud uživatel neodemkne
(After First Unlock).

- **Režim AFU (výchozí, `START_IN_BFU=0`):** démon počká na odemčení a svůj hostitelský klíč,
  `authorized_keys` a hashe hesel načte z úložiště CE. Maximální ochrana, SSH funguje až poté, co bylo
  zařízení od startu alespoň jednou odemčeno.
- **Režim BFU (`START_IN_BFU=1`):** démon se spustí před odemčením, abyste se mohli připojit přes SSH
  brzy (například abyste zařízení odemkli na dálku). Jeho tajemství pak leží na úložišti DE a jsou
  čitelné před odemčením, což je záměrný a zdokumentovaný kompromis. Zapněte jej jen tehdy, když SSH
  před odemčením potřebujete.

Přepnutí režimu ve WebUI přesune klíče, hesla i hostitelský klíč do druhého úložiště, takže po nich nezůstane nic
čitelného. Pokud konfigurační soubor upravíte ručně, přesuňte je sami.

Záměrně **nepřidáváme** vlastní šifrování nad CE: to už je zašifrované uživatelovým přihlašovacím
údajem a přidání další šifry by vyžadovalo klíč, který musí někde žít (na DE by byl odhalený, odvozování z uživatelského přihlašovacího údaje jen znovu implementuje CE). To by přineslo falešný
pocit bezpečí, ne skutečnou ochranu.

### Hesla

Přihlášení heslem je **ve výchozím stavu vypnuté**, protože přihlášení je ve výchozím nastavení root a klíče jsou
mnohem bezpečnější. Když už heslo nastavíte, WebUI vyžaduje alespoň 12 znaků a uloží jen hash, nikdy
otevřený text.

## Sestavení

Binárka serveru se sestavuje z **upstreamu [mkj/dropbear](https://github.com/mkj/dropbear)** s malou,
auditovatelnou sadou patchů (viz [`patches/`](patches/)): neutrální/konfigurovatelný identifikační
řetězec, cesty řízené konfigurací pro `authorized_keys` a soubor s hesly, oprava domovského adresáře
relace a přihlašovacího shellu, `/system/bin/sh` přijímaný na Androidu jako přihlašovací shell a escapovaná
uvozovka v `command="..."` v `authorized_keys`, která už neukončí seznam voleb. Dále: složka přibalených nástrojů, předaná jako otevřený deskriptor relaci, která není root a do `/data/adb` nemůže vstoupit. Binárky se sestavují lokálně pomocí `scripts/build.sh` a commitují se i se svými sha256 v
`module/bin/PROVENANCE.json`, které CI ověří před sestavením zipu. Viz [`.github/workflows/`](.github/workflows/) a [`CONTRIBUTING.md`](CONTRIBUTING.md).

## Přírůstkové aktualizace (VDLU)

VD Dropbear dodává engine **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate) (VDLU)** (vestavěný v `module/vdlu/`): modul se aktualizuje sám tím, že stahuje jen změněné soubory (obsahově adresované bloby + podepsaný `manifest.json`), místo opětovného stažení celého `.zip`. Profil **Hardened**: podpis ed25519 je povinný a downgrady jsou blokovány, úplný `.zip` zůstává platný jako záloha.

- **Ve výchozím stavu zapnuto:** engine kontroluje podepsaný kanál a instaluje to, co se změnilo, při startu (na pozadí, nikdy jej neblokuje) a při otevření WebUI. Oba přepínače jsou na kartě **Aktualizace**.
- **LIVE** (bez restartu): soubory se nahrazují na místě. No-op, když není dostupný žádný kanál.
- **Stav** v `/data/adb/vddropbear/vdlu/`, mimo modul: nastavení a stažené soubory reflash přežijí, rozpracovaná aktualizace ne.
- **WebUI:** panel **Aktualizace** s toastem průběhu a zrušením, síťovou politikou a tichým režimem.

## Dokumentace

<!-- vd-docs -->
- **[Wiki](https://github.com/VD171/VD-dropbear/wiki/cs-Home)**: kompletní dokumentace, k procházení online.
- **[Uživatelská příručka](https://github.com/VD171/VD-dropbear/wiki/cs-USER-GUIDE)**: instalace, klíče, hesla, připojení, přenos souborů, BFU/AFU.
- **[Konfigurace](https://github.com/VD171/VD-dropbear/wiki/cs-CONFIGURATION)**: každé nastavení, s výchozími hodnotami.
- **[Architektura](https://github.com/VD171/VD-dropbear/wiki/cs-ARCHITECTURE)** a **[Struktura souborů](https://github.com/VD171/VD-dropbear/wiki/cs-FILE-STRUCTURE)**: jak modul a démon fungují a kde se co nachází.
- **[AI agenti](https://github.com/VD171/VD-dropbear/wiki/cs-AI-AGENTS)**: bezpečné používání autonomního agenta přes SSH.
- **[Sestavení](https://github.com/VD171/VD-dropbear/wiki/cs-BUILDING)**: sestavení a příběh crypt()/cross-compile na Androidu.
- **[Přispívání](CONTRIBUTING.md)** a **[Zabezpečení](SECURITY.md)**.
- **[Changelog](CHANGELOG.md)** a **[Kodex chování](CODE_OF_CONDUCT.md)**.

Každá stránka wiki je také přeložena do každého jazyka v přepínači výše, tytéž zdroje jsou ve složce [`docs/`](docs/).
<!-- /vd-docs -->

## Viz také

- **[COPG-VD](https://github.com/VD171/COPG-VD)**: globální falšování otisku zařízení, pro celé zařízení s rozsahem pro jednotlivé aplikace a s WebUI.
- **[VDBackup](https://github.com/VD171/VD-Backup)**: úplné zálohování a obnovení aplikací a dat pomocí root, ovládané výhradně z WebUI.
- **[VDGoogle](https://github.com/VD171/VD-Google)**: vaše služby Google (RCS, Wallet, atestace Play Integrity), čtené v zařízení přes root.
- **[VDInstaller](https://github.com/VD171/VD-Installer)**: bezproblémový rootový instalátor pro sideload jednotlivých, dávkových a rozdělených APK, s přepínačem ověřování Play Protect a falšováním zdroje instalace.
- **[VDInfos](https://github.com/VD171/VD-Infos)**: ladicí nástroj metod zařízení, který čte každou položku všemi metodami, jež ji umí přečíst, a porovnává je vedle sebe.
- **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate)**: přírůstkový engine pro samoaktualizaci bez flashování, vložený do modulů KernelSU, APatch a Magisk.
- **[VDModules](https://github.com/VD171/VD-Modules)**: domov a katalog ekosystému Androidu od VD171.
- **[@VictorGabriel7Dev/build.prop](https://github.com/VictorGabriel7Dev/build.prop)**: datová sada otisků `build.prop` z Pixelu (fork od [@T3SL4](https://github.com/0x11DFE)).
- **[@VictorGabriel7Dev/mtproto-store](https://github.com/VictorGabriel7Dev/mtproto-store)**: použijte Telegram jako úložiště objektů z drobného Go CLI.

## Kontakty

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

## Licence

Vlastní kód VD Dropbear je pod **Apache-2.0**, viz [LICENSE](LICENSE). Modul rovněž přibaluje binárky
třetích stran: [Dropbear](https://matt.ucc.asn.au/dropbear/) (styl MIT), `sftp-server` a `scp` z
OpenSSH (BSD) a `rsync` (GPL-3.0), každou pod vlastní licencí, viz
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md), včetně toho, jak u rsync dodržujeme GPL. Náš kód pod
Apache-2.0 tím není dotčen (binárka pod GPL je jen agregovaná, nikoli linkovaná).

## Ochranné známky

VD Dropbear je nezávislý, neoficiální projekt, nijak nespojený s žádnou třetí stranou ani jí
podporovaný. „Android“ je ochranná známka společnosti Google LLC. „SSH“ je registrovaná ochranná
známka společnosti SSH Communications Security. VD Dropbear běží zcela na vašem zařízení.

## Štítky

`SSH` `Dropbear` `KernelSU` `Magisk` `APatch` `root` `sshd` `remote-access` `openssh-alternative` `Android` `BFU` `VD-dropbear`

---

📣 **Připojte se ke kanálu pro aktualizace:** @Priv8_VD https://t.me/Priv8_VD

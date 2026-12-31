<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   User guide.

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

> **Languages:** [English](../USER-GUIDE.md) · [العربية](../ar/USER-GUIDE.md) · Čeština · [Deutsch](../de/USER-GUIDE.md) · [Español](../es/USER-GUIDE.md) · [فارسی](../fa/USER-GUIDE.md) · [Français](../fr/USER-GUIDE.md) · [हिन्दी](../hi/USER-GUIDE.md) · [Bahasa Indonesia](../id/USER-GUIDE.md) · [Italiano](../it/USER-GUIDE.md) · [日本語](../ja/USER-GUIDE.md) · [한국어](../ko/USER-GUIDE.md) · [Nederlands](../nl/USER-GUIDE.md) · [Polski](../pl/USER-GUIDE.md) · [Português](../pt/USER-GUIDE.md) · [Русский](../ru/USER-GUIDE.md) · [Svenska](../sv/USER-GUIDE.md) · [ไทย](../th/USER-GUIDE.md) · [Türkçe](../tr/USER-GUIDE.md) · [Українська](../uk/USER-GUIDE.md) · [Tiếng Việt](../vi/USER-GUIDE.md) · [中文](../zh/USER-GUIDE.md)

---

# Uživatelská příručka

VD Dropbear dává vašemu rootnutému zařízení soukromý server SSH. Tato příručka vás provede od instalace
po funkční spojení, včetně přenosu souborů a režimu před prvním odemčením (BFU).

> **Přihlášení je ve výchozím nastavení plný root shell.** Upřednostňujte klíče před hesly, navažte jen na sítě,
> kterým důvěřujete, a nikdy nevystavujte port do otevřeného internetu bez důvodu.

## 1. Instalace

Nahrajte zip modulu ve správci **KernelSU**, **APatch** nebo **Magisk** (nebo z shellu pomocí
`ksud module install` / `apd module install`) a restartujte zařízení, teprve tehdy správce modul aktivuje. Potom
otevřete **WebUI** modulu. Magisk vlastní WebUI nemá: otevřete stránku v aplikaci, která zobrazuje WebUI
modulů, například KsuWebUIStandalone nebo WebUI X.

## 2. Přidejte klíč (doporučeno)

Ve WebUI pod **Autorizované klíče** vložte svůj veřejný klíč (`ssh-ed25519 AAAA... you@host`) a stiskněte
**Přidat klíč**. Klíče jsou výchozí a nejbezpečnější způsob vstupu.

Pokud na svém počítači žádný nemáte, klíč vygenerujete takto:

```sh
ssh-keygen -t ed25519 -C "you@host"
cat ~/.ssh/id_ed25519.pub     # vložte toto do WebUI
```

## 3. Nebo nastavte heslo

Přihlášení heslem je ve výchozím stavu vypnuté (přihlášení je ve výchozím nastavení root, takže se upřednostňují
klíče). Chcete-li jej zapnout, zapněte v nastavení **Přihlášení heslem** a poté pod **Účty s heslem**
nastavte heslo pro přihlašovacího uživatele. Hash se počítá ve vašem prohlížeči pomocí PBKDF2, samotné
heslo nikdy stránku neopustí.

## 4. Zvolte port a kde naslouchat

Na kartě **Nastavení** nastavte **Port** a vyberte vazby. VD Dropbear ve výchozím stavu naslouchá jen na
**loopbacku**, kam se žádný jiný počítač nedostane. Pro LAN nebo VPN přidejte adresu zařízení v dané síti do pole
**Další adresy pro naslouchání**. Vyhněte se volbě **Naslouchat na všech rozhraních**, pokud nerozumíte tomu, co tím vystavujete.

Stiskněte **Uložit a restartovat** pro uplatnění. Otevřené relace SSH restart přežijí. Pokud démon s novým portem
nebo adresami nemůže naběhnout, začne znovu naslouchat na posledních funkčních, s přísnějšími ze starých a nových
možností hesla a přesměrování, a WebUI to oznámí.

## 5. Připojte se

```sh
ssh -p 2222 root@<device-ip>
sftp -P 2222 root@<device-ip>
scp -P 2222 file root@<device-ip>:/sdcard/
rsync -e 'ssh -p 2222' -av ./dir/ root@<device-ip>:/sdcard/dir/
```

`sftp-server`, `scp` a `rsync` jsou přibaleny, takže SFTP, `sshfs`, grafičtí klienti i zálohy fungují
přes totéž spojení.

### Připojení přes USB (bez wifi, bez ADB)

Pro rychlejší a stabilnější přenosy úplně bez sítě se k démonovi dostanete přes USB kabel pomocí **USB tetheringu**, bez ADB i ladění USB:

1. Zapojte kabel a v telefonu zapněte **USB tethering** (Nastavení -> Síť -> Hotspot a tethering).
2. Telefon se připojí do malé čistě USB sítě. Jeho adresu zjistíte pomocí `ip addr`: starší verze Androidu vždy používají
   `192.168.42.129`, novější pokaždé zvolí jinou.
3. S tetheringem stále zapnutým přidejte v kroku 4 výše tuto adresu do pole **Další adresy pro naslouchání** (`LISTEN_ADDRESSES`) a **všechna rozhraní** nechte vypnutá, aby démon odpovídal jen přes kabel.

Pak se připojte na USB adresu místo bezdrátové:

```sh
ssh -p 2222 root@192.168.42.129
scp -P 2222 file root@192.168.42.129:/sdcard/
```

Nahraďte `192.168.42.129` adresou, kterou ukazuje vaše zařízení.


## 6. Před prvním odemčením (BFU)

Ve výchozím stavu démon startuje až **poté**, co jednou odemknete zařízení (AFU), protože jeho
tajemství leží na úložišti šifrovaném přihlašovacími údaji. Tato ochrana vyžaduje PIN, gesto nebo heslo na
zamykací obrazovce. Pokud potřebujete SSH **před** prvním
odemčením (například abyste zařízení po restartu odemkli na dálku), zapněte
**Spustit před prvním odemčením (BFU)**. WebUI pak přesune klíče, hesla a hostitelský klíč na úložiště
šifrované zařízením, čitelné před odemčením: záměrný, zdokumentovaný kompromis. Vypnutím se přesunou zpět. Viz [Bezpečnostní model](../../README.cs.md#bezpečnostní-model) v README.

## 7. Ovládání démona

- **WebUI:** **Spustit**, **Restartovat** (otevřené relace přežijí), **Zastavit** (ukončí i je) a živý stav (běží, PID, port, režim, otisk hostitelského klíče).
- **Tlačítko Action ve správci:** spustí démona, nebo ohlásí jeho stav, pokud už běží.
- Startuje také automaticky při bootu (pokud jej nevypnete).

## 8. Přizpůsobte si rozhraní

Sekce **Rozhraní**, nahoře na kartě **Nastavení**, přizpůsobí WebUI vám, aniž by se dotkla démona:

- **Jazyk.** Vyberte z 22 jazyků. Rozvržení automaticky následuje písma psaná zprava doleva (arabština,
  perština).
- **Motiv.** Přepínejte mezi **Systém** (řídí se zařízením), **Tmavý** a **Světlý**.
- **Měřítko rozhraní.** Zvětšete nebo zmenšete celé rozhraní, aby sedělo vaší obrazovce.

Každá volba se ukládá na zařízení a použije se, až příště otevřete WebUI. Nic z toho nemění, jak běží
SSH démon.

## 9. Aktualizace

Modul se aktualizuje sám z podepsaného kanálu a je to **ve výchozím stavu zapnuté**: kontroluje a instaluje při startu
a při otevření WebUI. Karta **Aktualizace** obsahuje oba přepínače, ruční kontrolu, síťovou
politiku (libovolná, jen Wi-Fi, jen mobilní data) a tichý režim. Všechny klíče popisuje
[Konfigurace](CONFIGURATION.md).

## Řešení potíží

- **Nechce nastartovat.** Zkontrolujte `/data/adb/vddropbear/state/daemon.log`. Ujistěte se, že je
  **Povoleno** zapnuté a že se podařilo vygenerovat hostitelský klíč. Pokud adresy, na kterých naslouchá, při startu systému ještě neexistují, spustí se sám, jakmile se některá objeví.
- **Klíč odmítnut.** Ověřte, že řádek veřejného klíče je přesně takový, jaký nabízí váš klient, a že
  uživatelské jméno je `root`: přihlášení klíčem funguje jen pro roota.
- **Nejde se připojit z jiného stroje.** Nejspíš jste stále navázáni jen na loopback. Přidejte adresu
  zařízení do pole **Další adresy pro naslouchání** a stiskněte **Uložit a restartovat**.
- **SFTP/scp selhává, ale shell funguje.** Nástroje pro přenos souborů jsou sestavené pro Android 9 a novější. Fungují i pro `shell` a `system`: taková relace začíná v `/` a používá úplné cesty. Stav ve WebUI ukazuje zjištěnou ABI.

<!-- doc-footer -->

---

> _Tato dokumentace byla vytvořena pomocí Claude (Anthropic) a spravuje ji VD171. Opravy a vylepšení jsou vítány, viz [CONTRIBUTING.md](CONTRIBUTING.md)._

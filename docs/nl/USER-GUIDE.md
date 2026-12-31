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

> **Languages:** [English](../USER-GUIDE.md) · [العربية](../ar/USER-GUIDE.md) · [Čeština](../cs/USER-GUIDE.md) · [Deutsch](../de/USER-GUIDE.md) · [Español](../es/USER-GUIDE.md) · [فارسی](../fa/USER-GUIDE.md) · [Français](../fr/USER-GUIDE.md) · [हिन्दी](../hi/USER-GUIDE.md) · [Bahasa Indonesia](../id/USER-GUIDE.md) · [Italiano](../it/USER-GUIDE.md) · [日本語](../ja/USER-GUIDE.md) · [한국어](../ko/USER-GUIDE.md) · Nederlands · [Polski](../pl/USER-GUIDE.md) · [Português](../pt/USER-GUIDE.md) · [Русский](../ru/USER-GUIDE.md) · [Svenska](../sv/USER-GUIDE.md) · [ไทย](../th/USER-GUIDE.md) · [Türkçe](../tr/USER-GUIDE.md) · [Українська](../uk/USER-GUIDE.md) · [Tiếng Việt](../vi/USER-GUIDE.md) · [中文](../zh/USER-GUIDE.md)

---

# Gebruikershandleiding

VD Dropbear geeft je geroote toestel een private SSH-server. Deze handleiding neemt je mee van installatie tot een werkende verbinding, inclusief bestandsoverdracht en de modus vóór de eerste ontgrendeling (BFU).

> **Een login geeft standaard een volledige root-shell.** Geef de voorkeur aan sleutels boven wachtwoorden, bind alleen aan netwerken die je vertrouwt, en stel de poort nooit zonder reden bloot aan het open internet.

## 1. Installeren

Flash de module-zip in de **KernelSU**-, **APatch**- of **Magisk**-manager (of vanuit een shell met `ksud module install` / `apd module install`) en start het toestel opnieuw op, want pas dan activeert de manager de module. Open daarna de **WebUI** van de module. Magisk heeft geen eigen WebUI: open de pagina met een app die WebUI's van modules kan tonen, zoals KsuWebUIStandalone of WebUI X.

## 2. Een sleutel toevoegen (aanbevolen)

Plak in de WebUI, onder **Geautoriseerde sleutels**, je publieke sleutel (`ssh-ed25519 AAAA... you@host`) en druk op **Sleutel toevoegen**. Sleutels zijn de standaard en de veiligste manier naar binnen.

Om op je computer een sleutel te genereren, als je er nog geen hebt:

```sh
ssh-keygen -t ed25519 -C "you@host"
cat ~/.ssh/id_ed25519.pub     # plak dit in de WebUI
```

## 3. Of stel een wachtwoord in

Wachtwoordlogin staat standaard uit (een login is standaard root, dus sleutels verdienen de voorkeur). Om het aan te zetten, zet **Login met wachtwoord** aan in de instellingen, en stel dan onder **Wachtwoordaccounts** een wachtwoord in voor de logingebruiker. De hash wordt in je browser berekend met PBKDF2, het wachtwoord zelf verlaat de pagina nooit.

## 4. Kies een poort en waar te luisteren

Stel onder **Instellingen** de **Poort** in en kies de binds. Standaard luistert VD Dropbear alleen op **loopback**, dat geen enkele andere machine kan bereiken. Voeg voor je LAN of een VPN het adres dat het toestel daar heeft toe aan **Extra bindings**. Vermijd **Luisteren op alle interfaces** tenzij je de blootstelling begrijpt.

Druk op **Opslaan en herstarten** om toe te passen. Open SSH-sessies overleven een herstart van de daemon. Als de daemon niet kan starten met de nieuwe poort of adressen, luistert hij weer op de laatste die werkten, met de strengste van de oude en nieuwe wachtwoord- en forwardingopties, en de WebUI meldt dat.

## 5. Verbinden

```sh
ssh -p 2222 root@<device-ip>
sftp -P 2222 root@<device-ip>
scp -P 2222 file root@<device-ip>:/sdcard/
rsync -e 'ssh -p 2222' -av ./dir/ root@<device-ip>:/sdcard/dir/
```

`sftp-server`, `scp` en `rsync` zijn meegeleverd, zodat SFTP, `sshfs`, GUI-clients en back-ups allemaal over dezelfde verbinding werken.

### Verbinden via USB (zonder wifi, zonder ADB)

Voor snellere, stabielere overdrachten zonder netwerk ertussen bereik je de daemon via de USB-kabel met **USB-tethering**, zonder ADB of USB-foutopsporing:

1. Sluit de kabel aan en zet op de telefoon **USB-tethering** aan (Instellingen -> Netwerk -> Hotspot en tethering).
2. De telefoon komt in een klein USB-only netwerk. Zoek het adres op met `ip addr`: oudere Android-versies gebruiken altijd `192.168.42.129`, nieuwere kiezen elke keer een ander.
3. Voeg dat adres, met tethering nog steeds aan, bij stap 4 hierboven toe aan het veld **Extra bindings** (`LISTEN_ADDRESSES`) en laat **alle interfaces** uit, zodat de daemon alleen via de kabel antwoordt.

Maak dan verbinding met het USB-adres in plaats van het draadloze:

```sh
ssh -p 2222 root@192.168.42.129
scp -P 2222 file root@192.168.42.129:/sdcard/
```

Vervang `192.168.42.129` door het adres dat jouw apparaat toont.


## 6. Vóór de eerste ontgrendeling (BFU)

Standaard start de daemon pas **nadat** je het toestel één keer ontgrendelt (AFU), omdat de geheimen op credential-encrypted opslag staan. Die bescherming vereist een pincode, patroon of wachtwoord op het vergrendelscherm. Als je SSH **voor** de eerste ontgrendeling nodig hebt (bijvoorbeeld om een toestel na een herstart op afstand te ontgrendelen) zet dan **Starten vóór eerste ontgrendeling (BFU)** aan. De WebUI verplaatst de sleutels, wachtwoorden en hostsleutel dan naar device-encrypted opslag, die leesbaar is vóór ontgrendeling: een bewuste, gedocumenteerde afweging. Zet je het uit, dan verhuizen ze terug. Zie [Beveiligingsmodel](../../README.nl.md#beveiligingsmodel) in de README.

## 7. De daemon besturen

- **WebUI:** **Starten**, **Herstarten** (open sessies blijven bestaan), **Stoppen** (sluit ook die), en live status (draait, PID, poort, modus, vingerafdruk van de hostsleutel).
- **Action-knop van de manager:** start de daemon, of meldt de status als die al draait.
- Die start ook automatisch bij het opstarten (tenzij je het uitschakelt).

## 8. Personaliseer de interface

De sectie **Interface**, bovenaan **Instellingen**, stemt de WebUI op jou af zonder de daemon aan te raken:

- **Taal.** Kies uit 22 talen. De lay-out volgt automatisch van rechts naar links geschreven schrift
  (Arabisch, Perzisch).
- **Thema.** Schakel tussen **Systeem** (volgt het toestel), **Donker** en **Licht**.
- **Interfaceschaal.** Maak de hele interface groter of kleiner zodat die bij je scherm past.

Elke keuze wordt op het toestel bewaard en toegepast de volgende keer dat je de WebUI opent. Niets
daarvan verandert hoe de SSH-daemon draait.

## 9. Updates

De module werkt zichzelf bij vanuit een ondertekende feed, en dat staat **standaard aan**: hij controleert en installeert bij het opstarten en wanneer je de WebUI opent. Het tabblad **Updates** bevat beide schakelaars, een handmatige controle, een netwerkbeleid (alles, alleen Wi-Fi, alleen mobiel) en een stille modus. Zie [Configuratie](CONFIGURATION.md) voor alle sleutels.

## Problemen oplossen

- **Het start niet.** Controleer `/data/adb/vddropbear/state/daemon.log`. Zorg dat **Ingeschakeld** aan staat en dat er een hostsleutel gegenereerd kon worden. Bestaan de adressen waarop hij luistert bij het opstarten nog niet, dan start hij vanzelf zodra er een verschijnt.
- **Sleutel geweigerd.** Bevestig dat de regel met de publieke sleutel exact is zoals je client die aanbiedt, en dat de gebruikersnaam `root` is: inloggen met een sleutel werkt alleen voor root.
- **Kan niet verbinden vanaf een andere machine.** Je bent waarschijnlijk nog alleen aan loopback gebonden. Voeg het adres van het toestel toe aan **Extra bindings** en druk op **Opslaan en herstarten**.
- **SFTP/scp mislukt maar de shell werkt.** De tools voor bestandsoverdracht zijn gebouwd voor Android 9 en nieuwer. Ze werken ook voor `shell` en `system`: zo'n sessie begint in `/` en gebruikt volledige paden. De WebUI-status toont de gedetecteerde ABI.

<!-- doc-footer -->

---

> _Deze documentatie is gegenereerd met Claude (Anthropic) en wordt onderhouden door VD171. Correcties en verbeteringen zijn welkom, zie [CONTRIBUTING.md](CONTRIBUTING.md)._

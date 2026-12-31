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

> **Languages:** [English](../USER-GUIDE.md) · [العربية](../ar/USER-GUIDE.md) · [Čeština](../cs/USER-GUIDE.md) · [Deutsch](../de/USER-GUIDE.md) · [Español](../es/USER-GUIDE.md) · [فارسی](../fa/USER-GUIDE.md) · [Français](../fr/USER-GUIDE.md) · [हिन्दी](../hi/USER-GUIDE.md) · [Bahasa Indonesia](../id/USER-GUIDE.md) · [Italiano](../it/USER-GUIDE.md) · [日本語](../ja/USER-GUIDE.md) · [한국어](../ko/USER-GUIDE.md) · [Nederlands](../nl/USER-GUIDE.md) · [Polski](../pl/USER-GUIDE.md) · [Português](../pt/USER-GUIDE.md) · [Русский](../ru/USER-GUIDE.md) · Svenska · [ไทย](../th/USER-GUIDE.md) · [Türkçe](../tr/USER-GUIDE.md) · [Українська](../uk/USER-GUIDE.md) · [Tiếng Việt](../vi/USER-GUIDE.md) · [中文](../zh/USER-GUIDE.md)

---

# Användarguide

VD Dropbear ger din root-enhet en privat SSH-server. Den här guiden tar dig från installation till en
fungerande anslutning, inklusive filöverföring och läget före första upplåsning (BFU).

> **En inloggning ger som standard ett fullständigt root-skal.** Föredra nycklar framför lösenord, bind bara till
> nätverk du litar på, och exponera aldrig porten mot det öppna internet utan skäl.

## 1. Installera

Flasha modulens zip i **KernelSU**-, **APatch**- eller **Magisk**-hanteraren (eller från ett skal med
`ksud module install` / `apd module install`) och starta om enheten, för det är då hanteraren aktiverar modulen. Öppna
sedan modulens **WebUI**. Magisk har inget eget WebUI: öppna sidan med en app som kan visa modulers WebUI, till exempel
KsuWebUIStandalone eller WebUI X.

## 2. Lägg till en nyckel (rekommenderas)

I WebUI:et, under **Auktoriserade nycklar**, klistra in din publika nyckel (`ssh-ed25519 AAAA... you@host`) och
tryck på **Lägg till nyckel**. Nycklar är standard och det säkraste sättet in.

Så här genererar du en nyckel på din dator, om du inte har någon:

```sh
ssh-keygen -t ed25519 -C "you@host"
cat ~/.ssh/id_ed25519.pub     # klistra in detta i WebUI:et
```

## 3. Eller ange ett lösenord

Lösenordsinloggning är av som standard (en inloggning är som standard root, så nycklar är att föredra). För att
aktivera den, slå på **Inloggning med lösenord** i inställningarna, ange sedan under **Lösenordskonton** ett
lösenord för inloggningsanvändaren. Hashen beräknas i din webbläsare med PBKDF2, själva lösenordet
lämnar aldrig sidan.

## 4. Välj en port och var du vill lyssna

Under **Inställningar**, ange **Port** och välj bindningarna. Som standard lyssnar VD Dropbear bara på
**loopback**, som ingen annan dator kan nå. För ditt LAN eller ett VPN lägger du till enhetens adress där i **Extra bindningar**. Undvik
**Lyssna på alla gränssnitt** om du inte förstår exponeringen.

Tryck på **Spara och starta om** för att tillämpa. Öppna SSH-sessioner överlever en omstart av daemonen. Om
daemonen inte kan starta med den nya porten eller de nya adresserna lyssnar den åter på de senaste som fungerade, med de
strängaste av de gamla och nya alternativen för lösenord och vidarebefordran, och WebUI:et talar om det.

## 5. Anslut

```sh
ssh -p 2222 root@<device-ip>
sftp -P 2222 root@<device-ip>
scp -P 2222 file root@<device-ip>:/sdcard/
rsync -e 'ssh -p 2222' -av ./dir/ root@<device-ip>:/sdcard/dir/
```

`sftp-server`, `scp` och `rsync` är medföljande, så SFTP, `sshfs`, GUI-klienter och säkerhetskopior
fungerar alla över samma anslutning.

### Anslut via USB (utan wifi, utan ADB)

För snabbare och stabilare överföringar helt utan nätverk når du daemonen över USB-kabeln med **USB-delning (tethering)**, utan ADB eller USB-felsökning:

1. Anslut kabeln och slå på **USB-delning** på telefonen (Inställningar -> Nätverk -> Surfzon och internetdelning).
2. Telefonen hamnar i ett litet nätverk enbart över USB. Ta reda på dess adress med `ip addr`: äldre Android-versioner använder alltid `192.168.42.129`, nyare väljer en annan varje gång.
3. Med USB-delningen fortfarande på går du tillbaka till steg 4 ovan, lägger till den adressen i fältet **Extra bindningar** (`LISTEN_ADDRESSES`) och lämnar **alla gränssnitt** avstängt, så att daemonen bara svarar via kabeln.

Anslut sedan till USB-adressen i stället för den trådlösa:

```sh
ssh -p 2222 root@192.168.42.129
scp -P 2222 file root@192.168.42.129:/sdcard/
```

Byt ut `192.168.42.129` mot adressen som din enhet visar.


## 6. Före första upplåsning (BFU)

Som standard startar daemonen först **efter** att du har låst upp enheten en gång (AFU), eftersom dess
hemligheter ligger på credential-encrypted lagring. Det skyddet kräver en PIN-kod, ett mönster eller ett lösenord på låsskärmen. Om du behöver SSH **före** första upplåsningen
(till exempel för att låsa upp en enhet på distans efter en omstart) slå på **Starta före första upplåsningen (BFU)**. WebUI:et flyttar då nycklarna, lösenorden och
värdnyckeln till device-encrypted lagring, som är läsbar före upplåsning: en medveten, dokumenterad avvägning.
Stänger du av det flyttas de tillbaka. Se [Säkerhetsmodell](../../README.sv.md#säkerhetsmodell) i README.

## 7. Styra daemonen

- **WebUI:** **Starta**, **Starta om** (öppna sessioner överlever), **Stoppa** (stänger även dem), och status i realtid (körs, PID, port, läge, värdnyckelns fingeravtryck).
- **Hanterarens Action-knapp:** startar daemonen, eller rapporterar dess status om den redan körs.
- Den startar också automatiskt vid uppstart (om du inte inaktiverar den).

## 8. Anpassa gränssnittet

Avsnittet **Gränssnitt**, överst i **Inställningar**, skräddarsyr WebUI:et efter dig utan att röra daemonen:

- **Språk.** Välj bland 22 språk. Layouten följer höger-till-vänster-skript (arabiska, persiska)
  automatiskt.
- **Tema.** Växla mellan **System** (följer enheten), **Mörkt** och **Ljust**.
- **Gränssnittsskala.** Gör hela gränssnittet större eller mindre så att det passar din skärm.

Varje val lagras på enheten och tillämpas nästa gång du öppnar WebUI:et. Inget av det ändrar hur
SSH-daemonen körs.

## 9. Uppdateringar

Modulen uppdaterar sig själv från en signerad feed, och det är **på som standard**: den kontrollerar och installerar
vid uppstart och när du öppnar WebUI:et. Fliken **Uppdateringar** har båda reglagen, en manuell kontroll, en
nätverkspolicy (alla, endast Wi-Fi, endast mobilt) och ett tyst läge. Se
[Konfiguration](CONFIGURATION.md) för alla nycklar.

## Felsökning

- **Den startar inte.** Kontrollera `/data/adb/vddropbear/state/daemon.log`. Se till att **Aktiverad** är
  på och att en värdnyckel kunde genereras. Om adresserna den lyssnar på inte finns ännu vid uppstart startar den av sig själv så snart en dyker upp.
- **Nyckel avvisad.** Bekräfta att raden med den publika nyckeln är exakt som din klient erbjuder den,
  och att användarnamnet är `root`: nyckelinloggning fungerar bara för root.
- **Kan inte ansluta från en annan dator.** Du är troligen fortfarande bunden endast till loopback.
  Lägg till enhetens adress i **Extra bindningar** och tryck på **Spara och starta om**.
- **SFTP/scp misslyckas men skalet fungerar.** Filöverföringsverktygen är byggda för Android 9 och senare. De fungerar även för `shell` och `system`: en sådan session börjar i `/` och använder fullständiga sökvägar. WebUI:ets status visar den upptäckta ABI:n.

<!-- doc-footer -->

---

> _Denna dokumentation genererades med Claude (Anthropic) och underhålls av VD171. Rättelser och förbättringar välkomnas, se [CONTRIBUTING.md](CONTRIBUTING.md)._

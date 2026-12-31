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

> **Languages:** [English](../USER-GUIDE.md) · [العربية](../ar/USER-GUIDE.md) · [Čeština](../cs/USER-GUIDE.md) · Deutsch · [Español](../es/USER-GUIDE.md) · [فارسی](../fa/USER-GUIDE.md) · [Français](../fr/USER-GUIDE.md) · [हिन्दी](../hi/USER-GUIDE.md) · [Bahasa Indonesia](../id/USER-GUIDE.md) · [Italiano](../it/USER-GUIDE.md) · [日本語](../ja/USER-GUIDE.md) · [한국어](../ko/USER-GUIDE.md) · [Nederlands](../nl/USER-GUIDE.md) · [Polski](../pl/USER-GUIDE.md) · [Português](../pt/USER-GUIDE.md) · [Русский](../ru/USER-GUIDE.md) · [Svenska](../sv/USER-GUIDE.md) · [ไทย](../th/USER-GUIDE.md) · [Türkçe](../tr/USER-GUIDE.md) · [Українська](../uk/USER-GUIDE.md) · [Tiếng Việt](../vi/USER-GUIDE.md) · [中文](../zh/USER-GUIDE.md)

---

# Benutzerhandbuch

VD Dropbear gibt deinem gerooteten Gerät einen privaten SSH-Server. Dieses Handbuch führt dich von
der Installation bis zu einer funktionierenden Verbindung, einschließlich Dateiübertragung und des
Modus vor der ersten Entsperrung (BFU).

> **Eine Anmeldung ist standardmäßig eine vollständige Root-Shell.** Bevorzuge Schlüssel gegenüber
> Passwörtern, binde nur an Netzwerke, denen du vertraust, und gib den Port niemals ohne Grund ins
> offene Internet frei.

## 1. Installieren

Flashe das Modul-Zip im **KernelSU**-, **APatch**- oder **Magisk**-Manager (oder aus einer Shell mit
`ksud module install` / `apd module install`) und starte das Gerät neu, denn erst dann aktiviert der Manager das Modul. Öffne danach
die **WebUI** des Moduls. Magisk hat keine eigene WebUI: Öffne die Seite mit einer App, die Modul-WebUIs anzeigt, etwa
KsuWebUIStandalone oder WebUI X.

## 2. Einen Schlüssel hinzufügen (empfohlen)

Füge in der WebUI unter **Autorisierte Schlüssel** deinen öffentlichen Schlüssel ein
(`ssh-ed25519 AAAA... you@host`) und drücke **Schlüssel hinzufügen**. Schlüssel sind der Standard und der sicherste
Weg hinein.

So erzeugst du auf deinem Computer einen Schlüssel, falls du keinen hast:

```sh
ssh-keygen -t ed25519 -C "you@host"
cat ~/.ssh/id_ed25519.pub     # dies in die WebUI einfügen
```

## 3. Oder ein Passwort setzen

Die Passwortanmeldung ist standardmäßig aus (eine Anmeldung ist standardmäßig root, daher werden Schlüssel
bevorzugt). Zum Aktivieren schalte in den Einstellungen **Anmeldung per Passwort** ein und setze dann unter
**Passwort-Konten** ein Passwort für den Anmeldebenutzer. Der Hash wird in deinem Browser mit
PBKDF2 berechnet, das Passwort selbst verlässt die Seite nie.

## 4. Einen Port und das Lauschziel wählen

Setze unter **Einstellungen** den **Port** und wähle die Bindungen. Standardmäßig lauscht VD Dropbear nur
auf **Loopback**, das kein anderer Rechner erreichen kann. Für dein LAN oder ein VPN füge die dortige Adresse des Geräts
unter **Zusätzliche Bindungen** hinzu. Vermeide **Auf allen Schnittstellen lauschen**, es sei denn, du verstehst die damit
verbundene Exponierung.

Drücke **Speichern & neu starten** zum Anwenden. Offene SSH-Sitzungen überstehen einen Neustart des Daemons. Kann der
Daemon mit dem neuen Port oder den neuen Adressen nicht starten, lauscht er wieder auf den letzten funktionierenden, mit
den jeweils strengeren Passwort- und Weiterleitungsoptionen aus alter und neuer Konfiguration, und die WebUI weist darauf hin.

## 5. Verbinden

```sh
ssh -p 2222 root@<device-ip>
sftp -P 2222 root@<device-ip>
scp -P 2222 file root@<device-ip>:/sdcard/
rsync -e 'ssh -p 2222' -av ./dir/ root@<device-ip>:/sdcard/dir/
```

`sftp-server`, `scp` und `rsync` sind mitgeliefert, sodass SFTP, `sshfs`, GUI-Clients und Backups
alle über dieselbe Verbindung funktionieren.

### Über USB verbinden (ohne WLAN, ohne ADB)

Für schnellere, stabilere Übertragungen ganz ohne Netzwerk erreichst du den Daemon über das USB-Kabel per **USB-Tethering**, ohne ADB oder USB-Debugging:

1. Kabel einstecken, dann am Telefon **USB-Tethering** einschalten (Einstellungen -> Netzwerk -> Hotspot und Tethering).
2. Das Telefon ist dann in einem kleinen reinen USB-Netzwerk. Seine Adresse findest du mit `ip addr`: Ältere Android-Versionen verwenden immer `192.168.42.129`, neuere wählen jedes Mal eine andere.
3. Füge diese Adresse bei weiterhin aktivem Tethering in Schritt 4 oben im Feld **Zusätzliche Bindungen** (`LISTEN_ADDRESSES`) hinzu und lass **alle Schnittstellen** aus, damit der Daemon nur über das Kabel antwortet.

Verbinde dich dann mit der USB-Adresse statt der drahtlosen:

```sh
ssh -p 2222 root@192.168.42.129
scp -P 2222 file root@192.168.42.129:/sdcard/
```

Ersetze `192.168.42.129` durch die Adresse, die dein Gerät anzeigt.


## 6. Vor der ersten Entsperrung (BFU)

Standardmäßig startet der Daemon erst, **nachdem** du das Gerät einmal entsperrt hast (AFU), weil
seine Geheimnisse auf mit Zugangsdaten verschlüsseltem Speicher liegen. Dieser Schutz setzt eine PIN, ein Muster oder ein Passwort auf dem Sperrbildschirm voraus. Wenn du SSH **vor** der ersten
Entsperrung brauchst (zum Beispiel, um ein Gerät nach einem Neustart aus der Ferne zu entsperren),
schalte **Vor dem ersten Entsperren starten (BFU)** ein. Die WebUI verschiebt dann die Schlüssel, die
Passwörter und den Host-Schlüssel auf geräteverschlüsselten Speicher, der vor der Entsperrung lesbar ist: ein
bewusster, dokumentierter Kompromiss. Beim Ausschalten wandern sie zurück. Siehe [Sicherheitsmodell](../../README.de.md#sicherheitsmodell) in der README.

## 7. Den Daemon steuern

- **WebUI:** **Starten**, **Neu starten** (offene Sitzungen bleiben bestehen), **Stoppen** (schließt auch sie) und Live-Status (läuft, PID, Port, Modus, Host-Schlüssel-Fingerprint).
- **Action-Schaltfläche des Managers:** startet den Daemon oder meldet seinen Status, falls er bereits läuft.
- Er startet außerdem automatisch beim Booten (sofern du ihn nicht deaktivierst).

## 8. Die Oberfläche anpassen

Der Abschnitt **Oberfläche** ganz oben in **Einstellungen** passt die WebUI an dich an, ohne den Daemon anzurühren:

- **Sprache.** Wähle aus 22 Sprachen. Das Layout folgt automatisch von rechts nach links
  geschriebenen Schriften (Arabisch, Persisch).
- **Design.** Wechsle zwischen **System** (folgt dem Gerät), **Dunkel** und **Hell**.
- **Oberflächenskalierung.** Mach die ganze Oberfläche größer oder kleiner, passend zu deinem
  Bildschirm.

Jede Wahl wird auf dem Gerät gespeichert und beim nächsten Öffnen der WebUI angewendet. Nichts davon
ändert, wie der SSH-Daemon läuft.

## 9. Aktualisierungen

Das Modul aktualisiert sich selbst aus einem signierten Feed, und das ist **standardmäßig aktiv**: Es prüft und
installiert beim Booten und wenn du die WebUI öffnest. Der Tab **Aktualisierungen** enthält beide Schalter, eine
manuelle Prüfung, eine Netzwerkrichtlinie (beliebig, nur WLAN, nur Mobilfunk) und einen stillen Modus. Alle
Schlüssel stehen in der [Konfiguration](CONFIGURATION.md).

## Fehlerbehebung

- **Er startet nicht.** Prüfe `/data/adb/vddropbear/state/daemon.log`. Stelle sicher, dass
  **Aktiviert** an ist und ein Host-Schlüssel erzeugt werden konnte. Existieren die Adressen, auf denen er lauscht, beim Booten noch nicht, startet er von selbst, sobald eine erscheint.
- **Schlüssel abgelehnt.** Vergewissere dich, dass die Zeile des öffentlichen Schlüssels genau so
  ist, wie dein Client sie anbietet, und dass der Benutzername `root` ist: Die Anmeldung per Schlüssel funktioniert nur für root.
- **Keine Verbindung von einem anderen Rechner.** Wahrscheinlich bist du noch nur an Loopback
  gebunden: Füge die Adresse des Geräts unter **Zusätzliche Bindungen** hinzu und drücke **Speichern & neu starten**.
- **SFTP/scp schlägt fehl, aber die Shell funktioniert.** Die Dateiübertragungs-Tools sind für Android 9 und
  neuer gebaut. Sie funktionieren auch für `shell` und `system`: eine solche Sitzung startet in `/` und verwendet vollständige Pfade. Der WebUI-Status zeigt die erkannte ABI.

<!-- doc-footer -->

---

> _Diese Dokumentation wurde mit Claude (Anthropic) erstellt und wird von VD171 gepflegt. Korrekturen und Verbesserungen sind willkommen, siehe [CONTRIBUTING.md](CONTRIBUTING.md)._

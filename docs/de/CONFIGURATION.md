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

> **Languages:** [English](../CONFIGURATION.md) · [العربية](../ar/CONFIGURATION.md) · [Čeština](../cs/CONFIGURATION.md) · Deutsch · [Español](../es/CONFIGURATION.md) · [فارسی](../fa/CONFIGURATION.md) · [Français](../fr/CONFIGURATION.md) · [हिन्दी](../hi/CONFIGURATION.md) · [Bahasa Indonesia](../id/CONFIGURATION.md) · [Italiano](../it/CONFIGURATION.md) · [日本語](../ja/CONFIGURATION.md) · [한국어](../ko/CONFIGURATION.md) · [Nederlands](../nl/CONFIGURATION.md) · [Polski](../pl/CONFIGURATION.md) · [Português](../pt/CONFIGURATION.md) · [Русский](../ru/CONFIGURATION.md) · [Svenska](../sv/CONFIGURATION.md) · [ไทย](../th/CONFIGURATION.md) · [Türkçe](../tr/CONFIGURATION.md) · [Українська](../uk/CONFIGURATION.md) · [Tiếng Việt](../vi/CONFIGURATION.md) · [中文](../zh/CONFIGURATION.md)

---

# Konfiguration

Einstellungen liegen in `/data/adb/vddropbear/config` (bei der Installation aus
`module/common/config.default` befüllt). Die **WebUI** bearbeitet diese Datei für dich, du kannst sie
auch von Hand bearbeiten. Sie wird als Shell eingelesen, verwende also `KEY=value` ohne Leerzeichen um
`=` und setze einen Wert mit Leerzeichen oder `;` in Anführungszeichen. Einstellungen sind nicht geheim und liegen auf geräteverschlüsseltem Speicher, Geheimnisse
(Host-Schlüssel, autorisierte Schlüssel, Passwort-Hashes) liegen im Geheimnisspeicher, nie hier.

Änderungen werden durch einen Neustart des Daemons wirksam (das **Speichern & neu starten** der WebUI erledigt
das). Die letzte Konfiguration, die wirklich gestartet ist, wird in `config.good` aufbewahrt: Kann eine neue nicht
starten, werden Port, Bindungen, Empfangsfenster, Host-Schlüsseltyp und `START_IN_BFU` von dort übernommen. Diese
können weiter gefasst sein als die neuen, daher bleibt eine Anmelde- oder Weiterleitungserlaubnis nur aktiv, wenn
beide Konfigurationen sie gewähren.

## Allgemein

| Schlüssel | Standard | Bedeutung |
|-----|---------|---------|
| `ENABLED` | `1` | Erlaubt dem Daemon zu laufen. `0` blockiert jeden Start (Booten, Action, WebUI), und beim Anwenden werden ein laufender Daemon und seine Sitzungen beendet. |
| `START_IN_BFU` | `0` | `0`: erst nach der ersten Entsperrung starten (AFU), Geheimnisse bleiben auf mit Zugangsdaten verschlüsseltem (CE) Speicher. `1`: auch vor der ersten Entsperrung starten (BFU), Geheimnisse liegen auf geräteverschlüsseltem (DE) Speicher, lesbar vor der Entsperrung. Eine Änderung in der WebUI verschiebt die Geheimnisse, eine Bearbeitung von Hand nicht. |
| `PORT` | `2222` | Standard-Lauschport (Ports einzelner Bindungen können ihn in `LISTEN_ADDRESSES` überschreiben). |

## Lauschen / Bindungen (kombinierbar)

Jede Kombination ist erlaubt, die ausgewählten Bindungen werden zusammengeführt. Wenn du alles
leerst, bindet VD Dropbear an Loopback statt an jede Schnittstelle.

| Schlüssel | Standard | Bedeutung |
|-----|---------|---------|
| `LISTEN_LOOPBACK` | `1` | Auf `127.0.0.1` / `::1` lauschen. Ist nur das aktiv, kann sich kein anderer Rechner verbinden, jede App auf dem Gerät aber weiterhin. |
| `LISTEN_ALL` | `0` | Auf jeder Schnittstelle lauschen (`0.0.0.0` / `::`), macht das Gerät in jedem Netzwerk erreichbar. |
| `LISTEN_IPV4` | `1` | IPv4-Bindungen einbeziehen. |
| `LISTEN_IPV6` | `1` | IPv6-Bindungen einbeziehen. |
| `LISTEN_ADDRESSES` | `""` | Zusätzliche konkrete Bindungen, durch Kommas getrennt: `addr` (nutzt `PORT`) oder `addr:port`, IPv4 oder IPv6. |

Beim Booten bindet der Daemon eine Adresse, die es noch nicht gibt (etwa weil das WLAN noch verbindet), von selbst, sobald sie erscheint, egal ob er zum Starten auf sie gewartet hat oder schon auf seinen anderen Adressen lief. Nach einem Start von Hand zeigt der Status die Adressen, auf denen er nicht lauschen konnte: Starte den Daemon neu, sobald es sie gibt. Geprüft werden nur IPv4-Adressen: Solange der Daemon auf einer anderen Adresse läuft, wird eine fehlende IPv6-Adresse weder angezeigt noch erneut versucht.

> **SSH über USB (ohne WLAN, ohne ADB).** Schalte am Telefon **USB-Tethering** ein und füge seine USB-Adresse (mit `ip addr` ablesbar, neuere Android-Versionen ändern sie) zu `LISTEN_ADDRESSES` hinzu, mit `LISTEN_ALL` aus. Der Daemon ist dann nur über das Kabel erreichbar, was bei großen Übertragungen meist schneller und stabiler ist als drahtlos. Die Adresse wird beim Start des Daemons gebunden, schalte also zuerst das Tethering ein und wähle dann **Speichern & neu starten**.

## Identität

| Schlüssel | Standard | Bedeutung |
|-----|---------|---------|
| `HIDE_IDENT` | `1` | Nutzt `IDENT_STRING`, wenn der Wert gültig ist. In allen anderen Fällen ist das Banner neutral (`SSH-2.0-ssh`), auch `0` verrät nie die Version. |
| `IDENT_STRING` | `""` | Eine eigene Identität: `SSH-2.0-` plus ein Name, unter 64 Zeichen, ohne Leerzeichen und ohne weiteres `-`. Leer oder ungültig nutzt den neutralen Standard. |

## Authentifizierung

Eine Anmeldung läuft unter dem Konto, mit dem du dich authentifizierst: standardmäßig **root**, oder ein Konto mit geringeren Rechten (`shell`). Schlüssel sind der Standard und melden nur als root an, `shell` braucht ein Passwort. Passwörter sind optional.

| Schlüssel | Standard | Bedeutung |
|-----|---------|---------|
| `PUBKEY_AUTH` | `1` | Anmeldung per öffentlichem Schlüssel erlauben (liest die autorisierten Schlüssel im Geheimnisspeicher). |
| `PASSWORD_AUTH` | `0` | Anmeldung per Passwort erlauben. Wenn aus, wird der Daemon mit deaktivierter Passwort-Authentifizierung gestartet. |
| `MAX_AUTH_TRIES` | `3` | Erlaubte Fehlversuche pro Verbindung. `0`, leer oder ungültig bedeutet `3`. |

## Sitzung / Umgebung

| Schlüssel | Standard | Bedeutung |
|-----|---------|---------|
| `LOGIN_SHELL` | `""` | Login-Shell (absoluter Pfad). Leer nutzt den Standard des Kontos. |
| `HOME_DIR` | `/data/adb` | `HOME` und Startverzeichnis der Sitzung (absoluter Pfad). Leer nutzt das Home von root (`/`). Das Standardverzeichnis kann nur root betreten. |
| `PASS_ENV` | `1` | Gibt die Plattformumgebung des Daemons (`BOOTCLASSPATH` usw.) an Login-Sitzungen weiter, nötig für Root-Ops-Tools, die über SSH laufen und auf das Android-Framework zugreifen (`am`, `content`, `pm`). |
| `EXTRA_ENV` | `""` | Zusätzliche Umgebung, `'K=V;K2=V2'` (benötigt aktives `PASS_ENV`). Ein Eintrag, der nicht `NAME=value` entspricht, wird übersprungen. Namen, die mit `DROPBEAR_` beginnen, werden ignoriert. |
| `IDLE_TIMEOUT` | `0` | Nach N Leerlaufsekunden trennen. `0` deaktiviert. |
| `KEEPALIVE` | `0` | Alle N Sekunden ein Keepalive senden. `0` deaktiviert. |
| `RECEIVE_WINDOW` | `""` | Größe des Dropbear-Empfangsfensters. Leer nutzt den Standard. |

## Weiterleitung (standardmäßig aus)

| Schlüssel | Standard | Bedeutung |
|-----|---------|---------|
| `ALLOW_LOCAL_FORWARD` | `0` | Lokale (`-L`) Portweiterleitung erlauben. |
| `ALLOW_REMOTE_FORWARD` | `0` | Entfernte (`-R`) Portweiterleitung erlauben. |
| `GATEWAY_PORTS` | `0` | Weitergeleiteten entfernten Ports erlauben, an alle Schnittstellen zu binden (benötigt `ALLOW_REMOTE_FORWARD`). |

## Host-Schlüssel

| Schlüssel | Standard | Bedeutung |
|-----|---------|---------|
| `HOSTKEY_TYPE` | `ed25519` | Host-Schlüsseltyp: `ed25519` oder `ecdsa`. Wird beim ersten Start im Geheimnisspeicher erzeugt. |

> **RSA wurde als Host-Schlüsseltyp entfernt**: seine veralteten `ssh-rsa`-Signaturen (SHA-1) sind unsicher, und `ed25519` und `ECDSA` sind modern, deutlich stärker und schneller.

> **Ein `ecdsa`-Host-Schlüssel, den eine Version vor v1.17 erzeugt hat**, stammt von einem Dropbear mit einem Fehler bei der Erzeugung
> solcher Schlüssel (CVE-2026-146431). Lösche `hostkey_ecdsa` aus dem Geheimnisspeicher und starte neu, um einen neuen zu erhalten.

## Der Geheimnisspeicher

Wird nicht hier konfiguriert, wird aus `START_IN_BFU` abgeleitet:

- **AFU (Standard):** `/data/misc_ce/0/vddropbear/secret`: mit Zugangsdaten verschlüsselt, erst
  verfügbar, nachdem du das Gerät entsperrt hast.
- **BFU:** `/data/adb/vddropbear/secret`: geräteverschlüsselt, lesbar vor der ersten Entsperrung.

Er enthält den Host-Schlüssel, `authorized_keys` und die `passwd`-Hash-Datei. Zum Format des
Passwort-Hashes siehe [BUILDING.md](BUILDING.md).

## Updater

Der Tab **Aktualisierungen** hält seine eigenen Einstellungen in `/data/adb/vddropbear/vdlu/config`:

| Schlüssel | Standard | Bedeutung |
|-----|---------|---------|
| `auto_on_webui_open` | `1` | Beim Öffnen der WebUI nach Updates suchen und sie installieren. |
| `auto_on_reboot` | `1` | Dasselbe bei jedem Booten, auch wenn der Daemon deaktiviert ist. Bei `0` wird ein Update, das bereits auf einen Neustart wartet, trotzdem abgeschlossen. |
| `silent_update` | `0` | Die Neustart-Leiste nicht anzeigen. |
| `boot_retry_interval` | `30` | Sekunden zwischen den Versuchen beim Booten, wenn kein Netz da ist, keines, das `net_policy` erlaubt, oder die Verbindung abbricht. Nach jeder fehlgeschlagenen Anfrage verdoppelt sich die Wartezeit, bis auf 15 Minuten, solange das Netz da bleibt. |
| `boot_retry_minutes` | `1440` | Wie lange weiter versucht wird. `0` deaktiviert die Wiederholung. |
| `net_policy` | `any` | Für Downloads erlaubtes Netzwerk: `any`, `wifi` oder `mobile`. Die kleine Prüfung auf eine neue Version läuft in jedem Netzwerk. |
| `source` | der öffentliche Feed | Woher der signierte Feed gelesen wird. |
| `channel` | `stable` | Release-Kanal des Feeds. Es gibt nur `stable`. |
| `profile` | `hardened` | Signatur verpflichtend und Downgrades blockiert. Lass es, wie es ist. |

Der Updater ändert nie seine eigenen Dateien (den Ordner `vdlu/` des Moduls): Eine neue Engine oder ein neuer Signaturschlüssel kommt nur mit der Installation des `.zip`.
Eine neue Daemon-Binärdatei wird beim nächsten Neustart des Daemons wirksam.

Setze beide `auto_`-Schlüssel auf `0`, und das Modul stellt keine Netzwerkanfragen, solange du keine Schaltfläche drückst.

## Oberflächeneinstellungen

Sprache, Design und Oberflächenskalierung der WebUI sind **nicht** Teil dieser Konfiguration. Es sind
persönliche Anzeigeeinstellungen, die die WebUI auf dem Gerät vorhält und die unter
**Oberfläche** in ihrem Tab **Einstellungen** gewählt werden, ohne Wirkung auf den Daemon oder die Konfigurationsdatei. Siehe
[Benutzerhandbuch](USER-GUIDE.md).

<!-- doc-footer -->

---

> _Diese Dokumentation wurde mit Claude (Anthropic) erstellt und wird von VD171 gepflegt. Korrekturen und Verbesserungen sind willkommen, siehe [CONTRIBUTING.md](CONTRIBUTING.md)._

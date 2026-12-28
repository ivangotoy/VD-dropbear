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
`module/common/config.default` angelegt, beim Booten nur, wenn sie fehlt). Die **WebUI** bearbeitet diese Datei für dich, du kannst sie
auch von Hand bearbeiten. Sie wird als Shell eingelesen, verwende also `KEY=value` ohne Leerzeichen um
`=`. Einstellungen sind nicht geheim und liegen auf gerätverschlüsseltem Speicher, Geheimnisse
(Host-Schlüssel, autorisierte Schlüssel, Passwort-Hashes) liegen im Geheimnisspeicher, nie hier.

Änderungen werden durch einen Neustart des Daemons wirksam (das **Save & restart** der WebUI erledigt
das).

## Allgemein

| Schlüssel | Standard | Bedeutung |
|-----|---------|---------|
| `ENABLED` | `1` | Den Daemon beim Booten starten. `0` deaktiviert ihn vollständig. |
| `START_IN_BFU` | `0` | `0`: erst nach der ersten Entsperrung starten (AFU), Geheimnisse bleiben auf mit Zugangsdaten verschlüsseltem (CE) Speicher. `1`: auch vor der ersten Entsperrung starten (BFU), Geheimnisse wandern auf gerätverschlüsselten (DE) Speicher, lesbar vor der Entsperrung. |
| `PORT` | `2222` | Standard-Lauschport (Ports einzelner Bindungen können ihn in `LISTEN_ADDRESSES` überschreiben). |

## Lauschen / Bindungen (kombinierbar)

Jede Kombination ist erlaubt, die ausgewählten Bindungen werden zusammengeführt. Wenn du alles
leerst, bindet VD Dropbear an Loopback statt an jede Schnittstelle.

| Schlüssel | Standard | Bedeutung |
|-----|---------|---------|
| `LISTEN_LOOPBACK` | `1` | Nur auf `127.0.0.1` / `::1` lauschen. |
| `LISTEN_ALL` | `0` | Auf jeder Schnittstelle lauschen (`0.0.0.0` / `::`), macht das Gerät angreifbar. |
| `LISTEN_IPV4` | `1` | IPv4-Bindungen einbeziehen. |
| `LISTEN_IPV6` | `1` | IPv6-Bindungen einbeziehen. |
| `LISTEN_ADDRESSES` | `""` | Zusätzliche konkrete Bindungen, durch Kommas getrennt: `addr` (nutzt `PORT`) oder `addr:port`, IPv4 oder IPv6. |

> **SSH über USB (ohne WLAN, ohne ADB).** Schalte am Telefon **USB-Tethering** ein und füge seine USB-Adresse (meist `192.168.42.129`) zu `LISTEN_ADDRESSES` hinzu, mit `LISTEN_ALL` aus. Der Daemon ist dann nur über das Kabel erreichbar, was bei großen Übertragungen meist schneller und stabiler ist als drahtlos.

## Identität

| Schlüssel | Standard | Bedeutung |
|-----|---------|---------|
| `HIDE_IDENT` | `1` | Einen neutralen SSH-Identitäts-Banner senden, damit Scanner Server/Version nicht genau per Fingerprint erkennen können. |
| `IDENT_STRING` | `""` | Eine benutzerdefinierte Identitätszeichenfolge. Leer nutzt den neutralen eingebauten Standard. |

## Authentifizierung

Eine Anmeldung läuft unter dem Konto, mit dem du dich authentifizierst. Mit einem Schlüssel meldest du dich nur als **root** an; ein Konto mit geringeren Rechten (`shell`, `system`) braucht ein Passwort-Konto. Schlüssel sind der Standard, Passwörter sind optional.

| Schlüssel | Standard | Bedeutung |
|-----|---------|---------|
| `PUBKEY_AUTH` | `1` | Anmeldung per öffentlichem Schlüssel erlauben (liest die autorisierten Schlüssel im Geheimnisspeicher). |
| `PASSWORD_AUTH` | `0` | Anmeldung per Passwort erlauben. Wenn aus, wird der Daemon mit deaktivierter Passwort-Authentifizierung gestartet. |
| `MAX_AUTH_TRIES` | `3` | Maximale Anzahl an Authentifizierungsversuchen pro Verbindung. |

## Sitzung / Umgebung

| Schlüssel | Standard | Bedeutung |
|-----|---------|---------|
| `LOGIN_SHELL` | `""` | Login-Shell (absoluter Pfad). Leer nutzt den Standard des Kontos. |
| `HOME_DIR` | `/data/adb` | `HOME` und Startverzeichnis der Sitzung (absoluter Pfad). Leer nutzt das Home von root (`/`). |
| `PASS_ENV` | `1` | Die Sitzung erbt die Plattformumgebung des Daemons (`BOOTCLASSPATH` usw.). Nötig für root-Ops-Tools über SSH, die auf das Android-Framework zugreifen (`am`, `content`, `pm`). |
| `EXTRA_ENV` | `""` | Zusätzliche Umgebung, `K=V;K2=V2` (benötigt aktives `PASS_ENV`). |
| `IDLE_TIMEOUT` | `0` | Nach N Leerlaufsekunden trennen. `0` deaktiviert. |
| `KEEPALIVE` | `0` | Alle N Sekunden ein Keepalive senden. `0` deaktiviert. |
| `RECEIVE_WINDOW` | `""` | Größe des Dropbear-Empfangsfensters. Leer nutzt den Standard. |

## Weiterleitung (standardmäßig aus)

| Schlüssel | Standard | Bedeutung |
|-----|---------|---------|
| `ALLOW_LOCAL_FORWARD` | `0` | Lokale (`-L`) Portweiterleitung erlauben. |
| `ALLOW_REMOTE_FORWARD` | `0` | Entfernte (`-R`) Portweiterleitung erlauben. |
| `GATEWAY_PORTS` | `0` | Weitergeleiteten entfernten Ports erlauben, an alle Schnittstellen zu binden. |

## Host-Schlüssel

| Schlüssel | Standard | Bedeutung |
|-----|---------|---------|
| `HOSTKEY_TYPE` | `ed25519` | Host-Schlüsseltyp: `ed25519` oder `ecdsa`. Wird beim ersten Start in den Geheimnisspeicher erzeugt. |

> **RSA wurde als Host-Schlüsseltyp entfernt**: seine veralteten `ssh-rsa`-Signaturen (SHA-1) sind unsicher, und `ed25519` und `ECDSA` sind modern, deutlich stärker und schneller.

## Der Geheimnisspeicher

Wird nicht hier konfiguriert, wird aus `START_IN_BFU` abgeleitet:

- **AFU (Standard):** `/data/misc_ce/0/vddropbear/secret`: mit Zugangsdaten verschlüsselt, erst
  verfügbar, nachdem du das Gerät entsperrt hast.
- **BFU:** `/data/adb/vddropbear/secret`: gerätverschlüsselt, lesbar vor der ersten Entsperrung.

Er enthält den Host-Schlüssel, `authorized_keys` und die `passwd`-Hash-Datei. Zum Format des
Passwort-Hashes siehe [BUILDING.md](../BUILDING.md).

## Oberflächeneinstellungen

Sprache, Design und Oberflächenskalierung der WebUI sind **nicht** Teil dieser Konfiguration. Es sind
persönliche Anzeigeeinstellungen, die die WebUI auf dem Gerät vorhält und die unter
**Oberfläche** in ihrem Tab **Einstellungen** gewählt werden, ohne Wirkung auf den Daemon oder die Konfigurationsdatei. Siehe
[Benutzerhandbuch](USER-GUIDE.md).

<!-- doc-footer -->

---

> _Diese Dokumentation wurde mit Claude (Anthropic) erstellt und wird von VD171 gepflegt. Korrekturen und Verbesserungen sind willkommen, siehe [CONTRIBUTING.md](CONTRIBUTING.md)._

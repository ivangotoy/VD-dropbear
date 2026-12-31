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
  <a href="https://github.com/VD171/VD-dropbear/wiki/de-Home">Wiki</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/de-USER-GUIDE">Benutzerhandbuch</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/de-CONFIGURATION">Konfiguration</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/de-ARCHITECTURE">Architektur</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/de-AI-AGENTS">KI-Agenten</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="https://xdaforums.com/t/VD-Dropbear.4808524/">XDA thread</a>
</p>

> **Languages:** [English](README.md) · [العربية](README.ar.md) · [Čeština](README.cs.md) · Deutsch · [Español](README.es.md) · [فارسی](README.fa.md) · [Français](README.fr.md) · [हिन्दी](README.hi.md) · [Bahasa Indonesia](README.id.md) · [Italiano](README.it.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Nederlands](README.nl.md) · [Polski](README.pl.md) · [Português](README.pt.md) · [Русский](README.ru.md) · [Svenska](README.sv.md) · [ไทย](README.th.md) · [Türkçe](README.tr.md) · [Українська](README.uk.md) · [Tiếng Việt](README.vi.md) · [中文](README.zh.md)

**Ein eigenständiger, voll konfigurierbarer SSH-Server auf Basis von [Dropbear](https://matt.ucc.asn.au/dropbear/)**,
verpackt als Modul für KernelSU / APatch / Magisk. Er startet von allein und hängt von keinem anderen Modul ab.

> ⚠️ **Eine Anmeldung ergibt standardmäßig eine vollständige ROOT-Shell.** Behandle das wie die
> Schlüssel zum Gerät: Bevorzuge öffentliche Schlüssel gegenüber Passwörtern und halte den Port vom
> öffentlichen Internet fern.

## Screenshots

<p align="center">
  <img src="screenshots/status.png" width="24%" alt="Status"> <img src="screenshots/settings.png" width="24%" alt="Settings"> <img src="screenshots/keys.png" width="24%" alt="Keys"> <img src="screenshots/passwords.png" width="24%" alt="Passwords">
</p>

## Warum

Androids eingebauter Weg, eine Shell auf dem eigenen Telefon zu bekommen, ist ADB (USB-Debugging),
und es einzuschalten ist invasiv und verrät dich selbst. `adb_enabled` und
`development_settings_enabled` sind von jedem lesbare Einstellungen: jede App, jedes SDK oder jede
Anti-Betrugs- bzw. RASP-Bibliothek kann sie auslesen, die Verbindung wird protokolliert, und es gibt keinen
unterstützten Weg zu verbergen, dass ADB aktiviert ist oder je war. Diese Preisgabe verfolgt dich
sogar auf einem werkseitigen, nicht gerooteten Telefon: Um eine Shell zu bekommen, musst du es
ankündigen.

VD Dropbear ist die private Alternative. Auf einem gerooteten Gerät gibt es dir einen echten
SSH-Server: Root-Shell, SFTP und rsync über das Netzwerk, ohne verräterisches `adb_enabled`, ohne
USB-Debugging-Flag, mit einem Banner, das die Version verbirgt, und mit Zugangsdaten, die du
kontrollierst. Dein Zugang bleibt deiner, statt eines global lesbaren „Ich werde debuggt“-Flags, das
von allem auf dem Gerät ausgelesen werden kann.

## Funktionen

- **Ein Daemon, immer.** Er startet beim Booten und über die Schaltfläche **Action** des Managers, und
  du kannst ihn jederzeit über die WebUI **starten / stoppen / neu starten**, nie mehr als eine
  Instanz.
- **Alles ist konfigurierbar** über die WebUI (oder `/data/adb/vddropbear/config`):
  - Port sowie Bindung an loopback / alle / IPv4 / IPv6 / bestimmte Adressen
  - **Start vor der ersten Entsperrung (BFU) oder erst danach (AFU)**, ein einziger Schalter
  - Authentifizierung per Public Key und/oder Passwort, maximale Anzahl Authentifizierungsversuche
  - Login-Shell, `HOME`, zusätzliche Umgebung
  - Leerlauf-Timeout, Keepalive, Empfangsfenster
  - lokale / entfernte Portweiterleitung und Gateway-Ports (standardmäßig alle **aus**)
  - Typ des Host-Schlüssels (ed25519 / ecdsa)
- **Verstecktes Versionsbanner.** Das SSH-Protokoll verlangt *ein* Banner, es lässt sich also nicht
  entfernen, aber VD Dropbear ersetzt es durch eines, das weder den Server noch seine
  Version nennt. Am Schlüsselaustausch lässt sich weiterhin erkennen, dass es ein Dropbear ist, verborgen wird
  also die Version, nicht die Software.
- **Geheimnisse sinnvoll gespeichert** (siehe [Sicherheitsmodell](#sicherheitsmodell)).
- **Bring deine eigenen Zugangsdaten mit.** Füge autorisierte Schlüssel und Passwort-Konten hinzu. Eine
  Anmeldung läuft als das Konto, mit dem du dich authentifizierst: **root** standardmäßig oder ein
  Android-Konto mit geringeren Rechten (`shell`, `system`) mit Passwort. Die Anmeldung per Schlüssel funktioniert nur für root. Die WebUI verlangt ein
  Passwort mit mindestens 12 Zeichen und speichert es nie im Klartext.
- **Dateiübertragung und Synchronisierung eingebaut.** Das Paket liefert `sftp-server`, `scp` und
  `rsync` mit, sodass SFTP, sshfs, GUI-Clients und Backups alle über dieselbe Verbindung laufen.
- **SSH über USB, ohne ADB.** Schalte USB-Tethering ein und binde den Daemon an die USB-Adresse: dieselbe Sitzung über das Kabel, schneller und stabiler als WLAN bei großen Übertragungen.
- **Jedes Gerät und jeder Emulator.** `arm64-v8a`, `armeabi-v7a`, `x86`, `x86_64`. Der Daemon ist für Android 7.0 und neuer gebaut, die Dateiübertragungs-Tools für Android 9.
- **Lokalisierte, anpassbare WebUI.** Die Oberfläche spricht 22 Sprachen (mit
  Rechts-nach-links-Unterstützung für Arabisch und Persisch), mit den Designs **System / Dunkel /
  Hell** und einer einstellbaren Oberflächenskalierung. Jede Wahl wird auf dem Gerät gemerkt, alles unter
  **Oberfläche** im Tab **Einstellungen**.

## KI-Agenten

Ein dauerhafter SSH-Endpunkt verwandelt dein Telefon in etwas, das ein **autonomer KI-Agent direkt
bedienen kann**. Jeder Agent, der eine Shell oder eine SSH-Verbindung steuern kann (Claude Code,
aider, ein Skript mit LLM in der Schleife, deine eigene Automatisierung) bekommt eine echte
Root-Sitzung auf dem Gerät, über das Netzwerk, ohne USB-Kabel und ohne eines der verräterischen
Debug-Flags von ADB. Der Agent sieht eine normale, Linux-ähnliche Shell und kann:

- Dateien lesen und bearbeiten, Einstellungen umschalten sowie Module, Pakete und Dienste verwalten;
- Logs sichten, Artefakte abrufen und auf Abruf Diagnosen oder Forensik ausführen;
- Dateien in beide Richtungen über `scp` / `sftp` / `rsync` verschieben und synchronisieren, für Backups, Migrationen oder Provisionierung;
- eine ganze Flotte gerooteter Geräte von einem Ort aus steuern, jedes über seinen eigenen Schlüssel erreichbar.

Weil das Projekt **KI-freundlich** aufgebaut ist (eine dokumentierte Konfigurationsdatei, ein
expliziter [Umgebungs-Vertrag](patches/README.md) zur Laufzeit, vorhersehbare Pfade und Status im
Klartext), kann ein Agent ohne Rätselraten herausfinden, wie er es benutzt.

> **Standardmäßig Root, also behandle es wie Root.** Eine Standard-Anmeldung landet als Root, und du
> kannst dich auch mit einem Konto mit geringeren Rechten (`shell`, `system`) anmelden, siehe Warnung
> unten. Wenn du einem Agenten Zugang gibst, gib ihm seine eigenen Zugangsdaten (nicht deinen
> persönlichen Schlüssel) und beschränke die Bindungen auf Netzwerke, denen du vertraust (eine VPN-Adresse
> oder loopback, wenn der Agent auf dem Gerät selbst läuft, nie das offene Internet). Um seine Reichweite zu begrenzen, richte ihn auf ein Konto mit geringeren Rechten
> wie `shell`, das die Passwort-Anmeldung braucht. Lass die Passwort-Authentifizierung andernfalls aus. Das
> Entfernen eines Schlüssels blockiert neue Anmeldungen, und **Stoppen** in der WebUI schließt auch alle offenen
> Sitzungen.

## Installation

Flashe das Modul-Zip im KernelSU-, APatch- oder Magisk-Manager (oder über die Kommandozeile mit
`ksud module install` / `apd module install`) und starte das Gerät neu, denn erst dann aktiviert der Manager das Modul. Öffne
danach seine **WebUI**, setze den Port und füge deine Schlüssel hinzu. Magisk hat keine eigene WebUI: Öffne die Seite mit einer App, die
Modul-WebUIs anzeigt, etwa KsuWebUIStandalone oder WebUI X.

## Sicherheitsmodell

### Wo Geheimnisse liegen: BFU vs. AFU

`/data/adb` ist **geräteverschlüsselter (DE)** Speicher: Er wird entschlüsselt, *bevor* der Nutzer das
Telefon entsperrt (Before First Unlock), alles dort ist also vor der Entsperrung lesbar.
`/data/misc_ce` ist **mit Zugangsdaten verschlüsselt (CE)**: Android hält ihn verschlüsselt, bis der Nutzer
entsperrt (After First Unlock).

- **AFU-Modus (Standard, `START_IN_BFU=0`):** Der Daemon wartet auf die Entsperrung und liest seinen
  Host-Schlüssel, `authorized_keys` und die Passwort-Hashes aus dem CE-Speicher. Maximaler Schutz, SSH
  funktioniert erst, nachdem das Gerät seit dem Booten einmal entsperrt wurde.
- **BFU-Modus (`START_IN_BFU=1`):** Der Daemon startet vor der Entsperrung, damit du dich früh per SSH
  einwählen kannst (zum Beispiel, um das Gerät aus der Ferne zu entsperren). Seine Geheimnisse liegen
  dann im DE-Speicher und sind vor der Entsperrung lesbar, ein bewusster und dokumentierter
  Kompromiss. Aktiviere ihn nur, wenn du SSH vor der Entsperrung brauchst.

Ein Moduswechsel in der WebUI verschiebt die Schlüssel, die Passwörter und den Host-Schlüssel in den anderen
Speicher, sodass nichts Lesbares zurückbleibt. Wenn du die Konfigurationsdatei von Hand bearbeitest, verschiebe
sie selbst.

Wir fügen bewusst **keine** eigene Verschlüsselung über CE hinzu: Es ist bereits mit den Zugangsdaten
des Nutzers verschlüsselt, und eine weitere Chiffre darüberzulegen bräuchte einen Schlüssel, der
irgendwo liegen muss (im DE-Speicher wäre er offengelegt, ihn aus den Zugangsdaten des Nutzers
abzuleiten implementiert nur CE erneut). Das würde ein falsches Sicherheitsgefühl bringen, keinen
echten Schutz.

### Passwörter

Die Passwort-Anmeldung ist **standardmäßig aus**, weil eine Anmeldung standardmäßig Root ist und Schlüssel weit
sicherer sind. Wenn du doch ein Passwort setzt, verlangt die WebUI mindestens 12 Zeichen und speichert nur
einen Hash, nie Klartext.

## Build

Die Server-Binärdatei wird aus dem **Upstream [mkj/dropbear](https://github.com/mkj/dropbear)**
gebaut, mit einem kleinen, prüfbaren Patch-Satz (siehe [`patches/`](patches/)): einer
neutralen/konfigurierbaren Identitätszeichenfolge, konfigurationsgesteuerten Pfaden für
`authorized_keys` und die Passwortdatei, einem Sitzungs-Home- und Login-Shell-Patch, `/system/bin/sh`
als akzeptierter Login-Shell unter Android sowie einem maskierten Anführungszeichen in `command="..."`
von `authorized_keys`, das die Optionsliste nicht mehr beendet. Dazu kommt der Ordner der mitgelieferten Tools, als offener Deskriptor an eine Sitzung übergeben, die nicht root ist und `/data/adb` nicht betreten kann. Die
Binaries werden lokal mit `scripts/build.sh` neu gebaut und committet, mit ihren sha256 in `module/bin/PROVENANCE.json`, die die CI vor dem Zusammenstellen des Zips prüft. Siehe
[`.github/workflows/`](.github/workflows/) und [`CONTRIBUTING.md`](CONTRIBUTING.md).

## Inkrementelle Updates (VDLU)

VD Dropbear liefert die **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate) (VDLU)**-Engine mit (eingebettet in `module/vdlu/`): das Modul aktualisiert sich selbst, indem es nur die geänderten Dateien lädt (inhaltsadressierte Blobs + eine signierte `manifest.json`), statt das ganze `.zip` erneut herunterzuladen. **Hardened**-Profil: die ed25519-Signatur ist verpflichtend und Downgrades werden blockiert, das vollständige `.zip` bleibt als Fallback gültig.

- **Standardmäßig aktiv:** Die Engine prüft den signierten Feed und installiert das Geänderte beim Booten (im Hintergrund, ohne den Boot je zu blockieren) und wenn du die WebUI öffnest. Beide Schalter findest du im Tab **Aktualisierungen**.
- **LIVE** (kein Reboot): Dateien werden direkt ersetzt. Ein No-op, wenn kein Feed erreichbar ist.
- **Status** in `/data/adb/vddropbear/vdlu/`, außerhalb des Moduls: Einstellungen und Downloads überstehen einen Reflash, ein begonnenes Update nicht.
- **WebUI:** ein Panel **Aktualisierungen** mit Fortschritts-Toast und Abbrechen, einer Netzwerkrichtlinie und einem stillen Modus.

## Dokumentation

<!-- vd-docs -->
- **[Wiki](https://github.com/VD171/VD-dropbear/wiki/de-Home)**: die vollständige Dokumentation, online einsehbar.
- **[Benutzerhandbuch](https://github.com/VD171/VD-dropbear/wiki/de-USER-GUIDE)**: Installation, Schlüssel, Passwörter, Verbinden, Dateiübertragung, BFU/AFU.
- **[Konfiguration](https://github.com/VD171/VD-dropbear/wiki/de-CONFIGURATION)**: jede Einstellung, mit Standardwerten.
- **[Architektur](https://github.com/VD171/VD-dropbear/wiki/de-ARCHITECTURE)** und **[Dateistruktur](https://github.com/VD171/VD-dropbear/wiki/de-FILE-STRUCTURE)**: wie Modul und Daemon funktionieren und wo alles liegt.
- **[KI-Agenten](https://github.com/VD171/VD-dropbear/wiki/de-AI-AGENTS)**: einen autonomen Agenten sicher über SSH nutzen.
- **[Build](https://github.com/VD171/VD-dropbear/wiki/de-BUILDING)**: der Build und die Geschichte von crypt()/Cross-Compile unter Android.
- **[Mitwirken](CONTRIBUTING.md)** und **[Sicherheit](SECURITY.md)**.
- **[Changelog](CHANGELOG.md)** und **[Verhaltenskodex](CODE_OF_CONDUCT.md)**.

Jede Wiki-Seite ist außerdem in jede Sprache im Umschalter oben übersetzt, dieselben Quellen liegen unter [`docs/`](docs/).
<!-- /vd-docs -->

## Siehe auch

- **[COPG-VD](https://github.com/VD171/COPG-VD)**: globales Spoofing des Geräte-Fingerprints, geräteweit mit App-spezifischem Bereich und einer WebUI.
- **[VDBackup](https://github.com/VD171/VD-Backup)**: vollständige Sicherung und Wiederherstellung von Apps und Daten als root, komplett über eine WebUI gesteuert.
- **[VDGoogle](https://github.com/VD171/VD-Google)**: deine Google-Dienste (RCS, Wallet, Play-Integrity-Attestierungen), auf deinem Gerät gelesen, per Root.
- **[VDInstaller](https://github.com/VD171/VD-Installer)**: ein reibungsloser Root-Sideload-Installer für einzelne, Batch- und Split-APKs, mit einem Schalter für den Play Protect-Prüfer und Spoofing der Installationsquelle.
- **[VDInfos](https://github.com/VD171/VD-Infos)**: ein Geräte-Methoden-Debugger, der jedes Element über jede Methode liest, die es lesen kann, und sie nebeneinander vergleicht.
- **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate)**: eine flashlose, inkrementelle Selbstaktualisierungs-Engine, eingebettet in KernelSU-, APatch- und Magisk-Module.
- **[VDModules](https://github.com/VD171/VD-Modules)**: die Heimat und der Katalog des Android-Ökosystems von VD171.
- **[@VictorGabriel7Dev/build.prop](https://github.com/VictorGabriel7Dev/build.prop)**: ein Datensatz mit Pixel-`build.prop`-Fingerprints (Fork von [@T3SL4](https://github.com/0x11DFE)).
- **[@VictorGabriel7Dev/mtproto-store](https://github.com/VictorGabriel7Dev/mtproto-store)**: Telegram als Objektspeicher nutzen, über ein winziges Go-CLI.

## Kontakte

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

## Lizenz

Der eigene Code von VD Dropbear steht unter **Apache-2.0**, siehe [LICENSE](LICENSE). Das Modul bündelt
außerdem Binärdateien von Drittanbietern: [Dropbear](https://matt.ucc.asn.au/dropbear/) (MIT-artig),
OpenSSHs `sftp-server` und `scp` (BSD) und `rsync` (GPL-3.0), jede unter ihrer eigenen Lizenz, siehe
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md), einschließlich der Art, wie wir für rsync die GPL
einhalten. Unser Apache-2.0-Code ist davon unberührt (die GPL-Binärdatei ist lediglich aggregiert, nicht
gelinkt).

## Marken

VD Dropbear ist ein unabhängiges, inoffizielles Projekt, weder mit Dritten verbunden noch von ihnen
unterstützt. „Android“ ist eine Marke von Google LLC. „SSH“ ist eine eingetragene Marke von SSH
Communications Security. VD Dropbear läuft vollständig auf deinem Gerät.

## Schlagwörter

`SSH` `Dropbear` `KernelSU` `Magisk` `APatch` `root` `sshd` `remote-access` `openssh-alternative` `Android` `BFU` `VD-dropbear`

---

📣 **Tritt dem Kanal für Updates bei:** @Priv8_VD https://t.me/Priv8_VD

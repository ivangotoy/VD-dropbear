<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   Contributing guide.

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

> **Languages:** [English](../../CONTRIBUTING.md) · [العربية](../ar/CONTRIBUTING.md) · [Čeština](../cs/CONTRIBUTING.md) · Deutsch · [Español](../es/CONTRIBUTING.md) · [فارسی](../fa/CONTRIBUTING.md) · [Français](../fr/CONTRIBUTING.md) · [हिन्दी](../hi/CONTRIBUTING.md) · [Bahasa Indonesia](../id/CONTRIBUTING.md) · [Italiano](../it/CONTRIBUTING.md) · [日本語](../ja/CONTRIBUTING.md) · [한국어](../ko/CONTRIBUTING.md) · [Nederlands](../nl/CONTRIBUTING.md) · [Polski](../pl/CONTRIBUTING.md) · [Português](../pt/CONTRIBUTING.md) · [Русский](../ru/CONTRIBUTING.md) · [Svenska](../sv/CONTRIBUTING.md) · [ไทย](../th/CONTRIBUTING.md) · [Türkçe](../tr/CONTRIBUTING.md) · [Українська](../uk/CONTRIBUTING.md) · [Tiếng Việt](../vi/CONTRIBUTING.md) · [中文](../zh/CONTRIBUTING.md)

---

# Zu VD Dropbear beitragen

Danke für dein Interesse. Dies ist ein kleines, sicherheitssensibles Projekt (es vergibt Root), daher
werden Änderungen mit diesem Hintergrund geprüft.

## Aufbau des Repositorys

```
module/     das installierbare Modul für KernelSU / APatch / Magisk (Skripte, WebUI, Konfiguration, Installer)
patches/    der auf Upstream-Dropbear angewendete Patch-Satz (die einzigen Änderungen am SSH-Server)
build/      hier entpacken die Skripte die Upstream-Quellen zum Bauen (nicht committet)
scripts/    Helfer für Build und Wartung
tools/      Tests und Entwicklerwerkzeuge
.github/    CI-Workflows und Issue-/PR-Vorlagen
docs/       Dokumentation (ins Wiki gespiegelt)
```

## Bauen

Die Binärdatei wird aus dem **Upstream-[mkj/dropbear](https://github.com/mkj/dropbear)** plus den
Patches in `patches/` gebaut, unter `module/bin/` committet und von der CI nur gegen `module/bin/PROVENANCE.json` geprüft. Zum lokalen Bauen brauchst du das Android NDK:

```sh
scripts/build.sh            # holt den verfolgten Upstream, wendet die Patches an, baut alle vier ABIs
```

Der Patch-Satz ist bewusst minimal und prüfbar: eine neutrale/konfigurierbare
Identitätszeichenfolge, konfigurationsgesteuerte Pfade für `authorized_keys` und die Passwortdatei,
ein Sitzungs-Home- und Login-Shell-Patch, `/system/bin/sh` als akzeptierte Login-Shell sowie ein maskiertes
Anführungszeichen in der Optionsliste von `authorized_keys`. Bitte halte neue Patches klein, dokumentiert und
im PR begründet.

## Pull Requests

- Eine logische Änderung pro PR, beschreibe die Motivation und die Sicherheitsauswirkung.
- Halte dich an den bestehenden Shell-Stil (POSIX `sh` / Android `mksh`, keine Bashismen).
- Jede Datei trägt das Projektbanner mit seiner SPDX-Zeile. Behalte es bei und übernimm es in neue Dateien.
- Wenn du die WebUI oder die Startlogik änderst, führe `python3 tools/webui-test.py` und `sh tools/rollback-test.sh` aus und ergänze einen Fall für das, was du behoben hast.
- Aktualisiere [`CHANGELOG.md`](../../CHANGELOG.md) unter `[Unreleased]` bei jeder echten, für Nutzer sichtbaren Änderung.
- Mit dem Einreichen eines PR stimmst du zu, deinen Beitrag unter der [Apache-2.0](../../LICENSE)-Lizenz des Projekts zu lizenzieren.

## Übersetzungen

README und Dokumentation werden in vielen Sprachen gepflegt (`README.<lang>.md`). Englisch ist die
maßgebliche Quelle, Übersetzungen folgen ihr. Wenn du eine Übersetzung verbesserst oder eine Sprache
hinzufügst, halte Struktur und Abschnittsanker identisch zur englischen Version.

## Fehler und Sicherheitsprobleme melden

Nutze für Fehler und Funktionswünsche die Issue-Vorlagen. Für alles, was ein Gerät gefährden könnte,
folge [`SECURITY.md`](SECURITY.md) und melde es privat, statt ein öffentliches Issue zu öffnen.

<!-- doc-footer -->

---

> _Diese Dokumentation wurde mit Claude (Anthropic) erstellt und wird von VD171 gepflegt. Korrekturen und Verbesserungen sind willkommen, siehe [CONTRIBUTING.md](CONTRIBUTING.md)._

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

> **Languages:** [English](../ARCHITECTURE.md) · [العربية](../ar/ARCHITECTURE.md) · [Čeština](../cs/ARCHITECTURE.md) · Deutsch · [Español](../es/ARCHITECTURE.md) · [فارسی](../fa/ARCHITECTURE.md) · [Français](../fr/ARCHITECTURE.md) · [हिन्दी](../hi/ARCHITECTURE.md) · [Bahasa Indonesia](../id/ARCHITECTURE.md) · [Italiano](../it/ARCHITECTURE.md) · [日本語](../ja/ARCHITECTURE.md) · [한국어](../ko/ARCHITECTURE.md) · [Nederlands](../nl/ARCHITECTURE.md) · [Polski](../pl/ARCHITECTURE.md) · [Português](../pt/ARCHITECTURE.md) · [Русский](../ru/ARCHITECTURE.md) · [Svenska](../sv/ARCHITECTURE.md) · [ไทย](../th/ARCHITECTURE.md) · [Türkçe](../tr/ARCHITECTURE.md) · [Українська](../uk/ARCHITECTURE.md) · [Tiếng Việt](../vi/ARCHITECTURE.md) · [中文](../zh/ARCHITECTURE.md)

---

# Architektur

VD Dropbear ist ein Modul für KernelSU / APatch / Magisk, das genau einen Dropbear-SSH-Daemon
betreibt, vollständig durch Konfiguration gesteuert. Nichts am SSH-Server ist fest auf ein Gerät
verdrahtet, alles Spezifische ist Laufzeitkonfiguration oder ein Geheimnis.

## Bestandteile

- `module/common/vddropbear.sh`, die Kernbibliothek: Konfiguration laden (mit sicheren eingebauten
  Standardwerten), den Geheimnisspeicher auflösen, einen Host-Schlüssel sicherstellen, den
  Argumentvektor für Dropbear bauen und eine einzelne Daemon-Instanz verwalten (Start / Stopp /
  Status / Neustart).
- `module/service.sh`: Einstiegspunkt beim Booten. Befolgt die BFU/AFU-Startrichtlinie, im
  AFU-Modus wartet er darauf, dass der mit Zugangsdaten verschlüsselte Speicher entsperrt wird, ohne
  den Bootvorgang aufzuhalten.
- `module/action.sh`, die **Action**-Schaltfläche des Managers: startet den Daemon oder meldet seinen Status, falls er bereits läuft. Sie liest
  nie stdin und löst den Daemon in eine eigene Sitzung ab, sodass der Manager nicht hängen bleibt.
- `module/common/vddb-webui.sh` + `module/webroot/index.html`: das WebUI-Backend und die Seite.
- `patches/`: kleine, prüfbare Patches, die zur Buildzeit auf das Upstream-Dropbear angewendet werden.
- `scripts/build.sh`, `scripts/build-bundles.sh`: der Build. `.github/workflows/release.yml`: ein
  manueller Dispatch, der die Binaries neu baut, beweist, dass sie mit den committeten übereinstimmen, den Baum
  zippt und das Release veröffentlicht. Das ist das Release des Upstreams; die Releases dieses Forks kommen aus `.forgejo/module-ci.sh` und `.forgejo/module-ci.conf`, die GitHub-Workflows laufen hier nicht.

## Daemon-Lebenszyklus (eine einzige Instanz)

`vddb_start` lädt die Konfiguration, stellt sicher, dass ein Host-Schlüssel existiert, stoppt
jeden laufenden Listener, startet einen Daemon und wartet, bis er läuft. Jede offene Sitzung ist ein Fork des
Listeners mit demselben Prozessnamen, daher wird der Listener über seine PID-Datei identifiziert. Ein Neustart
ersetzt nur den Listener, und offene Sitzungen bleiben bestehen, während `vddb_stop_all` (**Stoppen** in der WebUI
oder `ENABLED=0`) auch sie schließt. Scheitert eine Konfiguration, die noch nie gestartet ist, wird der Daemon mit den Starteinstellungen der letzten
funktionierenden (`config.good`) erneut gestartet, beim Booten ebenso wie über Action und die WebUI. Die Binärdatei wird als `vddropbear`
ausgeliefert, sodass ihr Prozessname genau zu `pgrep -x` passt (Androids `mksh` kennt kein
`exec -a`). Sie wird mit `setsid` gestartet, damit sie sich von der Prozessgruppe des Aufrufers löst:
genau das verhindert, dass die Action des Managers blockiert.

`setsid` deckte die cgroups nie ab, und diese Lücke war eine echte Regression: Die Action-Schaltfläche und
die WebUI laufen innerhalb der Manager-App, sodass ein aus einem der beiden gestarteter Daemon die
freezer cgroup der App erbte (`/apps/uid_<uid>/pid_<pid>`). Androids `CachedAppOptimizer` friert diese
cgroup ein, sobald er die App cacht, und der Daemon wird mit ihr eingefroren, während er seinen
lauschenden Socket noch hält. TCP-Verbindungen werden weiterhin abgeschlossen, weil das Backlog im
Kernel liegt, aber nichts ruft `accept()` auf, sodass Clients bei
"Connection established ... Local version string" hängen bleiben, ohne Fehler auf einer der beiden
Seiten, und `/proc/<pid>/wchan` zeigt `do_freezer_trap` statt `do_select`. `vddb_escape_freezer`
verschiebt die startende Shell nun vor dem Fork in die Root-cgroup (die der Freezer nie berührt),
sodass der Daemon diesen Ausstieg erbt. Beim Booten ist es ein No-op (schon bei `/`) und auf
Plattformen ohne Freezer, den Start nicht wieder auf ein nacktes `setsid` „vereinfachen“.

Ein Start beim Booten, der fehlschlägt oder eine Adresse aus `LISTEN_ADDRESSES` ungebunden lässt, wird im Hintergrund in immer größeren Abständen wiederholt, bis jede Adresse gebunden ist oder jemand den Daemon stoppt. IPv6-Adressen werden nicht geprüft. Starts und Stopps überschneiden sich nie: Eine einzige Sperre reiht den Boot-Neuversuch, die Action-Schaltfläche und die WebUI hintereinander. Das Daemon-Log wird auf seinen neuesten Teil gekürzt, sobald es 1 MiB überschreitet.

## Der Geheimnisspeicher (CE vs. DE, BFU vs. AFU)

Einstellungen sind nicht geheim und liegen auf geräteverschlüsseltem Speicher
(`/data/adb/vddropbear`), der beim Booten lesbar ist. Geheimnisse (Host-Schlüssel,
`authorized_keys`, Passwort-Hashes) liegen standardmäßig auf **mit Zugangsdaten verschlüsseltem**
Speicher (`/data/misc_ce/0/vddropbear`), der erst nach der Authentifizierung des Nutzers entsperrt
wird. Das Einschalten von `START_IN_BFU` verschiebt die Geheimnisse auf geräteverschlüsselten
Speicher, damit der Daemon vor der ersten Entsperrung laufen kann, um den Preis, dass diese
Geheimnisse früher lesbar sind. Wenn die WebUI die Einstellung ändert, überträgt sie die
Geheimnisse in den neuen Speicher und entfernt die alte Kopie.

## Der Patch-Satz

Der SSH-Server bleibt Upstream-Dropbear, unsere Änderungen sind einige wenige überprüfbare Patches
(siehe [patches/README.md](../../patches/README.md)):

- ein neutrales, zur Laufzeit konfigurierbares Identitäts-Banner;
- `authorized_keys` wird aus einem per Umgebung gesetzten Pfad gelesen (damit die Schlüssel im
  Geheimnisspeicher liegen);
- Passwort-Authentifizierung gegen eine PBKDF2-Hash-Datei statt gegen das systemeigene
  `crypt()`/shadow, das Android fehlt (siehe [BUILDING.md](BUILDING.md));
- ein Sitzungs-Home- und Login-Shell-Patch, damit `HOME_DIR` und `LOGIN_SHELL` wirksam werden (bionic
  hat kein `/etc/passwd`, ohne ihn waren Home und Shell von root fest);
- `/system/bin/sh` wird unter Android als Login-Shell akzeptiert, denn dort gibt es kein `/etc/shells`;
- ein maskiertes `\"` in `command="..."` von `authorized_keys` beendet die Optionsliste nicht mehr;
- der Ordner der mitgelieferten Tools, als offener Deskriptor an eine Sitzung übergeben, die nicht root ist und `/data/adb` nicht betreten kann.

## Die WebUI

Eine statische Seite in der WebUI des Managers (KernelSU / APatch / WebUI-X). Sie steuert
`module/common/vddb-webui.sh` über die `ksu.exec`-Brücke: Status, Start/Stopp/Neustart,
Konfiguration lesen/schreiben sowie Verwaltung von Schlüsseln und Passwortkonten. Die Daten
überqueren die Brücke base64-codiert oder shell-gequotet, sodass die Shell sie nie interpretiert, Passwort-Hashes werden
im Browser mit WebCrypto berechnet, sodass das Klartext-Passwort die Seite nie verlässt.

<!-- doc-footer -->

---

> _Diese Dokumentation wurde mit Claude (Anthropic) erstellt und wird von VD171 gepflegt. Korrekturen und Verbesserungen sind willkommen, siehe [CONTRIBUTING.md](CONTRIBUTING.md)._

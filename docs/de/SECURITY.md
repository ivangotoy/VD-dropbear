<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   Security policy.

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

> **Languages:** [English](../../SECURITY.md) · [العربية](../ar/SECURITY.md) · [Čeština](../cs/SECURITY.md) · Deutsch · [Español](../es/SECURITY.md) · [فارسی](../fa/SECURITY.md) · [Français](../fr/SECURITY.md) · [हिन्दी](../hi/SECURITY.md) · [Bahasa Indonesia](../id/SECURITY.md) · [Italiano](../it/SECURITY.md) · [日本語](../ja/SECURITY.md) · [한국어](../ko/SECURITY.md) · [Nederlands](../nl/SECURITY.md) · [Polski](../pl/SECURITY.md) · [Português](../pt/SECURITY.md) · [Русский](../ru/SECURITY.md) · [Svenska](../sv/SECURITY.md) · [ไทย](../th/SECURITY.md) · [Türkçe](../tr/SECURITY.md) · [Українська](../uk/SECURITY.md) · [Tiếng Việt](../vi/SECURITY.md) · [中文](../zh/SECURITY.md)

---

# Sicherheitsrichtlinie

## Das Eine, das man verstehen muss

VD Dropbear startet einen SSH-Server, und **eine Anmeldung öffnet standardmäßig eine Root-Shell**. Die Sicherheit deines Geräts entspricht daher der Sicherheit der
Konfiguration und der Zugangsdaten dieses Servers. Bitte:

- **Bevorzuge öffentliche Schlüssel gegenüber Passwörtern.** Die Passwortanmeldung ist standardmäßig aus.
- Wenn du ein Passwort verwenden musst, nimm ein starkes. Die WebUI verlangt mindestens 12 Zeichen
  und speichert nur einen Hash.
- **Gib den Port nicht ins öffentliche Internet frei.** Binde an eine Adresse in einem
  vertrauenswürdigen LAN oder VPN. Loopback ist nur vom Gerät selbst aus erreichbar, und dort für jede App.
- Verstehe den **BFU-Kompromiss**: Das Aktivieren von Start-vor-Entsperrung legt den Host-Schlüssel
  und die Zugangsdaten auf geräteverschlüsselten Speicher, lesbar bevor das Gerät entsperrt ist. Lass
  es aus, es sei denn, du brauchst SSH vor der Entsperrung.
- Lass die Weiterleitung aus, solange du sie nicht brauchst (sie ist standardmäßig aus).

## Was VD Dropbear zur Hilfe tut

- Ein neutrales Banner, das weder den Server noch seine Version nennt. Am Schlüsselaustausch lässt sich
  weiterhin erkennen, dass es ein Dropbear ist, verborgen wird also die Version, nicht die Software.
- Zugangsdaten standardmäßig auf mit Zugangsdaten verschlüsseltem Speicher (erst nach der
  Entsperrung entschlüsselt).
- Der SSH-Daemon macht keine eigenen Netzwerkaufrufe, keine Telemetrie, keine Analytik. Der inkrementelle
  Updater (VDLU) ist **standardmäßig aktiv**: Beim Booten und beim Öffnen der WebUI lädt er seinen signierten
  Feed von git.digtvbg.com und installiert, was sich geändert hat. Schalte beide Schalter im Tab
  **Aktualisierungen** aus, um das zu verhindern.

## Unterstützte Versionen

Sicherheitskorrekturen landen im neuesten Release. Die Server-Binärdatei folgt dem
Upstream-Dropbear, ein Upstream-Sicherheitsrelease wird von Hand neu gebaut und committet und dann im
nächsten Release ausgeliefert.

## Eine Schwachstelle melden

Bitte melde Sicherheitsprobleme privat, nicht in einem öffentlichen Issue:

- **E-Mail:** vd.priv8@pm.me
- **Telegram:** [@VD_Priv8](https://t.me/VD_Priv8)

Gib die Version, eine Beschreibung und (idealerweise) eine Reproduktion an. Du erhältst eine
Bestätigung, und wir stimmen mit dir eine Behebung und einen Zeitplan zur Offenlegung ab. Für
Schwachstellen in Dropbear selbst melde sie bitte auch beim Upstream unter
<https://matt.ucc.asn.au/dropbear/>.

<!-- doc-footer -->

---

> _Diese Dokumentation wurde mit Claude (Anthropic) erstellt und wird von VD171 gepflegt. Korrekturen und Verbesserungen sind willkommen, siehe [CONTRIBUTING.md](CONTRIBUTING.md)._

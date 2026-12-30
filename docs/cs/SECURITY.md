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

> **Languages:** [English](../../SECURITY.md) · [العربية](../ar/SECURITY.md) · Čeština · [Deutsch](../de/SECURITY.md) · [Español](../es/SECURITY.md) · [فارسی](../fa/SECURITY.md) · [Français](../fr/SECURITY.md) · [हिन्दी](../hi/SECURITY.md) · [Bahasa Indonesia](../id/SECURITY.md) · [Italiano](../it/SECURITY.md) · [日本語](../ja/SECURITY.md) · [한국어](../ko/SECURITY.md) · [Nederlands](../nl/SECURITY.md) · [Polski](../pl/SECURITY.md) · [Português](../pt/SECURITY.md) · [Русский](../ru/SECURITY.md) · [Svenska](../sv/SECURITY.md) · [ไทย](../th/SECURITY.md) · [Türkçe](../tr/SECURITY.md) · [Українська](../uk/SECURITY.md) · [Tiếng Việt](../vi/SECURITY.md) · [中文](../zh/SECURITY.md)

---

# Zásady zabezpečení

## Jedna věc, kterou je třeba pochopit

VD Dropbear spouští server SSH a **přihlášení ve výchozím stavu otevře root shell**.
Bezpečnost vašeho zařízení se proto rovná bezpečnosti konfigurace a přihlašovacích údajů tohoto
serveru. Prosíme:

- **Upřednostňujte veřejné klíče před hesly.** Přihlášení heslem je ve výchozím stavu vypnuté.
- Pokud heslo použít musíte, zvolte silné. WebUI vyžaduje alespoň 12 znaků a ukládá pouze hash.
- **Nevystavujte port do veřejného internetu.** Navažte ho na adresu v důvěryhodné LAN nebo VPN. Loopback je
  dostupný jen ze samotného zařízení, tam ale každé aplikaci.
- Pochopte **kompromis BFU**: zapnutí spuštění před odemčením umístí hostitelský klíč a přihlašovací
  údaje na úložiště šifrované zařízením, čitelné dřív, než je zařízení odemčeno. Nechte to vypnuté,
  pokud SSH před odemčením nepotřebujete.
- Nechte přesměrování vypnuté, dokud je nepotřebujete (ve výchozím stavu je vypnuté).

## Čím VD Dropbear pomáhá

- Neutrální banner, který neuvádí ani server, ani jeho verzi. Z výměny klíčů se stále dá poznat, že jde
  o Dropbear, takže se skrývá verze, ne samotný software.
- Přihlašovací údaje ve výchozím nastavení na úložišti šifrovaném přihlašovacími údaji (dešifrují se
  až po odemčení).
- SSH démon neprovádí žádná vlastní síťová volání, žádnou telemetrii, žádnou analytiku. Přírůstkový
  aktualizátor (VDLU) je **ve výchozím stavu zapnutý**: při startu a při otevření WebUI stáhne svůj podepsaný
  kanál z git.digtvbg.com a nainstaluje to, co se změnilo. Vypneš to oběma přepínači na kartě **Aktualizace**.

## Podporované verze

Bezpečnostní opravy míří na nejnovější vydání. Binárka serveru sleduje upstreamový Dropbear.
Upstreamové bezpečnostní vydání se ručně znovu sestaví a commitne a poté se dodá v příštím vydání.

## Hlášení zranitelnosti

Bezpečnostní problémy prosím hlaste soukromě, ne ve veřejném issue:

- **E-mail:** vd.priv8@pm.me
- **Telegram:** [@VD_Priv8](https://t.me/VD_Priv8)

Uveďte verzi, popis a (ideálně) postup reprodukce. Dostanete potvrzení o přijetí a domluvíme s vámi
opravu a časový plán zveřejnění. U zranitelností v samotném Dropbearu je prosím nahlaste také upstreamu na
<https://matt.ucc.asn.au/dropbear/>.

<!-- doc-footer -->

---

> _Tato dokumentace byla vytvořena pomocí Claude (Anthropic) a spravuje ji VD171. Opravy a vylepšení jsou vítány, viz [CONTRIBUTING.md](CONTRIBUTING.md)._

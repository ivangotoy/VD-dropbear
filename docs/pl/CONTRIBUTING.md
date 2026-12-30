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

> **Languages:** [English](../../CONTRIBUTING.md) · [العربية](../ar/CONTRIBUTING.md) · [Čeština](../cs/CONTRIBUTING.md) · [Deutsch](../de/CONTRIBUTING.md) · [Español](../es/CONTRIBUTING.md) · [فارسی](../fa/CONTRIBUTING.md) · [Français](../fr/CONTRIBUTING.md) · [हिन्दी](../hi/CONTRIBUTING.md) · [Bahasa Indonesia](../id/CONTRIBUTING.md) · [Italiano](../it/CONTRIBUTING.md) · [日本語](../ja/CONTRIBUTING.md) · [한국어](../ko/CONTRIBUTING.md) · [Nederlands](../nl/CONTRIBUTING.md) · Polski · [Português](../pt/CONTRIBUTING.md) · [Русский](../ru/CONTRIBUTING.md) · [Svenska](../sv/CONTRIBUTING.md) · [ไทย](../th/CONTRIBUTING.md) · [Türkçe](../tr/CONTRIBUTING.md) · [Українська](../uk/CONTRIBUTING.md) · [Tiếng Việt](../vi/CONTRIBUTING.md) · [中文](../zh/CONTRIBUTING.md)

---

# Współtworzenie VD Dropbear

Dziękujemy za zainteresowanie. To mały projekt wrażliwy na kwestie bezpieczeństwa (rozdaje roota),
więc zmiany są przeglądane z tym na uwadze.

## Układ repozytorium

```
module/     instalowalny moduł KernelSU / APatch / Magisk (skrypty, WebUI, konfiguracja, instalator)
patches/    zestaw łatek nakładanych na upstream Dropbear (jedyne zmiany w serwerze SSH)
build/      tu skrypty rozpakowują źródła upstream do budowania (poza repozytorium)
scripts/    skrypty pomocnicze do budowania i utrzymania
tools/      testy i narzędzia deweloperskie
.github/    workflow CI i szablony issue/PR
docs/       dokumentacja (kopiowana do wiki)
```

## Budowanie

Plik binarny jest budowany z **oryginalnego [mkj/dropbear](https://github.com/mkj/dropbear)**
plus łatki w `patches/`, commitowany w `module/bin/` i tylko sprawdzany przez CI względem `module/bin/PROVENANCE.json`. Do lokalnego budowania potrzebujesz Android NDK:

```sh
scripts/build.sh            # pobiera śledzony upstream, nakłada łatki, buduje wszystkie cztery ABI
```

Zestaw łatek jest celowo minimalny i audytowalny: neutralny/konfigurowalny ciąg tożsamości, oparte na
konfiguracji ścieżki do `authorized_keys` i pliku hasła, poprawka katalogu domowego i powłoki
logowania sesji, `/system/bin/sh` akceptowana jako powłoka logowania oraz cudzysłów ze znakiem ucieczki
na liście opcji `authorized_keys`. Prosimy, aby nowe łatki były małe, udokumentowane i uzasadnione w PR.

## Pull requesty

- Jedna logiczna zmiana na PR, opisz motywację i wpływ na bezpieczeństwo.
- Trzymaj się istniejącego stylu powłoki (POSIX `sh` / Android `mksh`, bez bashizmów).
- Każdy plik ma baner projektu z wierszem SPDX. Zachowaj go i kopiuj do nowych plików.
- Jeśli zmieniasz WebUI lub logikę startu, uruchom `python3 tools/webui-test.py` i `sh tools/rollback-test.sh` oraz dodaj przypadek dla tego, co poprawiasz.
- Zaktualizuj [`CHANGELOG.md`](../../CHANGELOG.md) w sekcji `[Unreleased]` przy każdej realnej, widocznej dla użytkownika zmianie.
- Przesyłając PR, zgadzasz się na licencjonowanie swojego wkładu na licencji projektu [Apache-2.0](../../LICENSE).

## Tłumaczenia

README i dokumentacja są utrzymywane w wielu językach (`README.<lang>.md`). Angielski jest źródłem
prawdy, tłumaczenia za nim podążają. Jeśli poprawiasz tłumaczenie lub dodajesz język, zachowaj strukturę
i kotwice sekcji identyczne jak w wersji angielskiej.

## Zgłaszanie błędów i problemów bezpieczeństwa

Do zgłaszania błędów i propozycji funkcji używaj szablonów zgłoszeń. W przypadku czegokolwiek, co mogłoby
narazić urządzenie, postępuj zgodnie z [`SECURITY.md`](SECURITY.md) i zgłoś to prywatnie, zamiast
otwierać publiczne zgłoszenie.

<!-- doc-footer -->

---

> _Ta dokumentacja została wygenerowana za pomocą Claude (Anthropic) i jest utrzymywana przez VD171. Poprawki i ulepszenia są mile widziane, zobacz [CONTRIBUTING.md](CONTRIBUTING.md)._

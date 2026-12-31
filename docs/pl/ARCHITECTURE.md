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

> **Languages:** [English](../ARCHITECTURE.md) · [العربية](../ar/ARCHITECTURE.md) · [Čeština](../cs/ARCHITECTURE.md) · [Deutsch](../de/ARCHITECTURE.md) · [Español](../es/ARCHITECTURE.md) · [فارسی](../fa/ARCHITECTURE.md) · [Français](../fr/ARCHITECTURE.md) · [हिन्दी](../hi/ARCHITECTURE.md) · [Bahasa Indonesia](../id/ARCHITECTURE.md) · [Italiano](../it/ARCHITECTURE.md) · [日本語](../ja/ARCHITECTURE.md) · [한국어](../ko/ARCHITECTURE.md) · [Nederlands](../nl/ARCHITECTURE.md) · Polski · [Português](../pt/ARCHITECTURE.md) · [Русский](../ru/ARCHITECTURE.md) · [Svenska](../sv/ARCHITECTURE.md) · [ไทย](../th/ARCHITECTURE.md) · [Türkçe](../tr/ARCHITECTURE.md) · [Українська](../uk/ARCHITECTURE.md) · [Tiếng Việt](../vi/ARCHITECTURE.md) · [中文](../zh/ARCHITECTURE.md)

---

# Architektura

VD Dropbear to moduł KernelSU / APatch / Magisk, który uruchamia dokładnie jednego demona SSH
Dropbear, sterowanego w całości konfiguracją. Nic w serwerze SSH nie jest zakodowane na stałe pod
jedno urządzenie, wszystko, co specyficzne, to konfiguracja uruchomieniowa lub sekret.

## Elementy

- `module/common/vddropbear.sh`: główna biblioteka: wczytanie konfiguracji (z bezpiecznymi
  wbudowanymi wartościami domyślnymi), ustalenie magazynu sekretów, zapewnienie klucza hosta, zbudowanie
  wektora argumentów Dropbeara i zarządzanie pojedynczą instancją demona (start / stop / status / restart).
- `module/service.sh`: punkt wejścia przy starcie. Respektuje politykę uruchamiania BFU/AFU, w trybie
  AFU czeka na odblokowanie magazynu szyfrowanego poświadczeniami, nie blokując rozruchu.
- `module/action.sh`: przycisk **Action** menedżera: uruchamia demona albo podaje jego stan, jeśli już działa. Nigdy nie czyta
  stdin i odłącza demona do jego własnej sesji, więc menedżer się nie zawiesza.
- `module/common/vddb-webui.sh` + `module/webroot/index.html`: backend i strona WebUI.
- `patches/`: małe, audytowalne łatki nakładane na oryginalny Dropbear w czasie budowania.
- `scripts/build.sh`, `scripts/build-bundles.sh`: proces budowania. `.github/workflows/release.yml`:
  ręczny dispatch, który przebudowuje binarki, udowadnia, że są zgodne z commitowanymi, pakuje drzewo do zip
  i publikuje wydanie. To wydanie upstreamu; wydania tego forka powstają przez `.forgejo/module-ci.sh` i `.forgejo/module-ci.conf`, workflow GitHuba tu nie działają.

## Cykl życia demona (pojedyncza instancja)

`vddb_start` wczytuje konfigurację, zapewnia istnienie klucza hosta, zatrzymuje działający proces nasłuchujący,
uruchamia jednego demona i czeka, aż zacznie działać. Każda otwarta sesja jest forkiem procesu nasłuchującego
o tej samej nazwie, dlatego proces nasłuchujący jest rozpoznawany po pliku pid. Restart wymienia tylko proces
nasłuchujący, a otwarte sesje trwają dalej, natomiast `vddb_stop_all` (**Zatrzymaj** w WebUI lub `ENABLED=0`)
zamyka również je. Konfiguracja, która nigdy nie wystartowała i zawodzi, jest uruchamiana ponownie z ustawieniami
startowymi ostatniej działającej (`config.good`), tak samo przy rozruchu, z Action i z WebUI. Plik binarny jest dostarczany jako `vddropbear`, więc jego
nazwa procesu dokładnie pasuje do `pgrep -x` (androidowy `mksh` nie ma `exec -a`). Jest uruchamiany
przez `setsid`, dzięki czemu odłącza się od grupy procesów wywołującego. I właśnie to sprawia, że
przycisk Action menedżera się nie blokuje.

`setsid` nigdy nie obejmował cgroups, a ta luka była prawdziwą regresją: przycisk Action i WebUI
działają wewnątrz aplikacji menedżera, więc demon uruchomiony z któregokolwiek z nich dziedziczył
freezer cgroup aplikacji (`/apps/uid_<uid>/pid_<pid>`). Androidowy `CachedAppOptimizer` zamraża tę
cgroup, gdy tylko zbuforuje aplikację, a demon zostaje zamrożony razem z nią, wciąż trzymając swój
nasłuchujący socket. Połączenia TCP nadal są nawiązywane, bo backlog żyje w jądrze, ale nic nie wywołuje
`accept()`, więc klienci zawisają na "Connection established ... Local version string" bez błędu po
żadnej ze stron, a `/proc/<pid>/wchan` pokazuje `do_freezer_trap` zamiast `do_select`. Teraz
`vddb_escape_freezer` przenosi powłokę uruchamiającą do głównej cgroup (której freezer nigdy nie
dotyka) przed forkiem, dzięki czemu demon dziedziczy to wyjście. Przy starcie to no-op (już jest na
`/`) i na platformach bez freezera, nie "upraszczaj" uruchamiania z powrotem do gołego `setsid`.

Start przy rozruchu, który się nie powiedzie albo zostawi niepowiązany adres z `LISTEN_ADDRESSES`, jest ponawiany w tle, coraz rzadziej, aż każdy adres zostanie powiązany albo ktoś zatrzyma demona. Adresy IPv6 nie są sprawdzane. Uruchomienia i zatrzymania nigdy się nie nakładają: jedna blokada ustawia w kolejce ponawianie przy rozruchu, przycisk Action i WebUI. Log demona jest przycinany do najnowszej części, gdy przekroczy 1 MiB.

## Magazyn sekretów (CE a DE, BFU a AFU)

Ustawienia nie są sekretem i znajdują się w magazynie szyfrowanym na poziomie urządzenia
(`/data/adb/vddropbear`), czytelnym przy starcie. Sekrety (klucz hosta, `authorized_keys`, hashe haseł)
domyślnie trafiają do magazynu **szyfrowanego poświadczeniami** (`/data/misc_ce/0/vddropbear`), który
odblokowuje się dopiero po uwierzytelnieniu użytkownika. Włączenie `START_IN_BFU` przenosi sekrety do
magazynu szyfrowanego na poziomie urządzenia, aby demon mógł działać przed pierwszym odblokowaniem,
kosztem tego, że te sekrety stają się czytelne wcześniej. Gdy ustawienie zmienia WebUI, przenosi ono
sekrety do nowego magazynu i usuwa starą kopię.

## Zestaw łatek

Serwer SSH pozostaje oryginalnym Dropbearem, nasze zmiany to kilka łatek do przejrzenia (zobacz
[patches/README.md](../../patches/README.md)):

- neutralny, konfigurowalny w czasie działania baner tożsamości;
- `authorized_keys` odczytywane ze ścieżki ustawionej w środowisku (aby klucze znajdowały się w magazynie sekretów);
- uwierzytelnianie hasłem względem pliku z hashem PBKDF2 zamiast systemowego `crypt()`/shadow, którego
  Androidowi brakuje (zobacz [BUILDING.md](BUILDING.md));
- poprawka katalogu domowego i powłoki logowania sesji, dzięki której `HOME_DIR` i `LOGIN_SHELL`
  zaczynają działać (bionic nie ma `/etc/passwd`, więc bez niej katalog domowy i powłoka roota były
  ustalone na stałe);
- `/system/bin/sh` akceptowana jako powłoka logowania na Androidzie, który nie ma `/etc/shells`;
- `\"` ze znakiem ucieczki wewnątrz `command="..."` w `authorized_keys` nie kończy już listy opcji;
- katalog dołączonych narzędzi, przekazywany jako otwarty deskryptor sesji, która nie jest rootem i nie może wejść do `/data/adb`.

## WebUI

Statyczna strona w WebUI menedżera (KernelSU / APatch / WebUI-X). Steruje ona
`module/common/vddb-webui.sh` poprzez most `ksu.exec`: status, start/stop/restart, odczyt/zapis
konfiguracji oraz zarządzanie kluczami i kontami hasłowymi. Dane przechodzą przez most
zakodowane w base64 lub ujęte w cudzysłów powłoki, więc powłoka nigdy ich nie interpretuje, hashe haseł są obliczane w przeglądarce za
pomocą WebCrypto, więc hasło w postaci jawnej nigdy nie opuszcza strony.

<!-- doc-footer -->

---

> _Ta dokumentacja została wygenerowana za pomocą Claude (Anthropic) i jest utrzymywana przez VD171. Poprawki i ulepszenia są mile widziane, zobacz [CONTRIBUTING.md](CONTRIBUTING.md)._

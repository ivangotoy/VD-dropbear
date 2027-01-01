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

> **Languages:** [English](../CONFIGURATION.md) · [العربية](../ar/CONFIGURATION.md) · [Čeština](../cs/CONFIGURATION.md) · [Deutsch](../de/CONFIGURATION.md) · [Español](../es/CONFIGURATION.md) · [فارسی](../fa/CONFIGURATION.md) · [Français](../fr/CONFIGURATION.md) · [हिन्दी](../hi/CONFIGURATION.md) · [Bahasa Indonesia](../id/CONFIGURATION.md) · [Italiano](../it/CONFIGURATION.md) · [日本語](../ja/CONFIGURATION.md) · [한국어](../ko/CONFIGURATION.md) · [Nederlands](../nl/CONFIGURATION.md) · Polski · [Português](../pt/CONFIGURATION.md) · [Русский](../ru/CONFIGURATION.md) · [Svenska](../sv/CONFIGURATION.md) · [ไทย](../th/CONFIGURATION.md) · [Türkçe](../tr/CONFIGURATION.md) · [Українська](../uk/CONFIGURATION.md) · [Tiếng Việt](../vi/CONFIGURATION.md) · [中文](../zh/CONFIGURATION.md)

---

# Konfiguracja

Ustawienia znajdują się w `/data/adb/vddropbear/config` (początkowo kopiowane z `module/common/config.default`
przy instalacji). **WebUI** edytuje ten plik za Ciebie, możesz też edytować go ręcznie. Jest
on wczytywany jako skrypt powłoki, więc używaj `KEY=value` bez spacji wokół `=`, a wartość zawierającą spacje
lub `;` ujmij w cudzysłów. Ustawienia nie są
sekretem i znajdują się w magazynie szyfrowanym na poziomie urządzenia, sekrety (klucze hosta,
autoryzowane klucze, hashe haseł) znajdują się w magazynie sekretów, nigdy tutaj.

Zastosuj zmiany, uruchamiając demona ponownie (robi to opcja **Zapisz i uruchom ponownie** w WebUI). Ostatnia konfiguracja,
która naprawdę wystartowała, jest zachowana w `config.good`: gdy nowa nie może wystartować, jej port, powiązania, okno odbioru,
typ klucza hosta i `START_IN_BFU` są przywracane stamtąd. Mogą one być szersze niż nowe,
więc uprawnienie do logowania lub przekierowywania pozostaje wówczas włączone tylko wtedy, gdy przyznają je obie konfiguracje.

## Ogólne

| Klucz | Domyślnie | Znaczenie |
|-----|---------|---------|
| `ENABLED` | `1` | Pozwala demonowi działać. `0` blokuje każde uruchomienie (rozruch, Action, WebUI), a zastosowanie tej wartości zatrzymuje działającego demona i jego sesje. |
| `START_IN_BFU` | `0` | `0`: uruchamiaj dopiero po pierwszym odblokowaniu (AFU), sekrety pozostają w magazynie szyfrowanym poświadczeniami (CE). `1`: uruchamiaj także przed pierwszym odblokowaniem (BFU), sekrety znajdują się w magazynie szyfrowanym na poziomie urządzenia (DE), czytelnym przed odblokowaniem. Zmiana w WebUI przenosi sekrety, ręczna edycja nie. |
| `PORT` | `2222` | Domyślny port nasłuchu (porty dla poszczególnych powiązań mogą go nadpisać w `LISTEN_ADDRESSES`). |

## Nasłuch / powiązania (składalne)

Dozwolona jest dowolna kombinacja, wybrane powiązania są łączone. Jeśli wyczyścisz wszystko, VD
Dropbear powiąże się z loopbackiem zamiast z każdym interfejsem.

| Klucz | Domyślnie | Znaczenie |
|-----|---------|---------|
| `LISTEN_LOOPBACK` | `1` | Nasłuchuj na `127.0.0.1` / `::1`. Gdy włączone jest tylko to, żadna inna maszyna nie może się połączyć, ale każda aplikacja na urządzeniu nadal może. |
| `LISTEN_ALL` | `0` | Nasłuchuj na każdym interfejsie (`0.0.0.0` / `::`), naraża urządzenie. |
| `LISTEN_IPV4` | `1` | Uwzględnij powiązania IPv4. |
| `LISTEN_IPV6` | `1` | Uwzględnij powiązania IPv6. |
| `LISTEN_ADDRESSES` | `""` | Dodatkowe konkretne powiązania, oddzielone przecinkami: `addr` (używa `PORT`) lub `addr:port`, IPv4 lub IPv6. |

Przy rozruchu adres, który jeszcze nie istnieje (na przykład Wi-Fi dopiero się łączy), demon sam wiąże, gdy tylko się pojawi, niezależnie od tego, czy czekał na niego, żeby wystartować, czy już działał na pozostałych adresach. Po ręcznym uruchomieniu status pokazuje adresy, na których nie mógł nasłuchiwać: uruchom demona ponownie, gdy będą dostępne. Sprawdzane są tylko adresy IPv4: dopóki demon działa na innym adresie, brakujący adres IPv6 nie jest ani pokazywany, ani ponawiany.

> **SSH przez USB (bez wifi, bez ADB).** Włącz w telefonie **tethering USB** i dodaj jego adres USB (pokaże go `ip addr`, nowsze wersje Androida go zmieniają) do `LISTEN_ADDRESSES`, z wyłączonym `LISTEN_ALL`. Demon jest wtedy osiągalny tylko przez kabel, co przy dużych transferach jest zwykle szybsze i stabilniejsze niż bezprzewodowo. Adres jest wiązany przy starcie demona, więc najpierw włącz tethering, a potem użyj **Zapisz i uruchom ponownie**.

## Tożsamość

| Klucz | Domyślnie | Znaczenie |
|-----|---------|---------|
| `HIDE_IDENT` | `1` | Użyj `IDENT_STRING`, gdy jest poprawny. W każdym innym przypadku baner jest neutralny (`SSH-2.0-ssh`), `0` nigdy nie ujawnia wersji. |
| `IDENT_STRING` | `""` | Niestandardowa tożsamość: `SSH-2.0-` i nazwa, poniżej 64 znaków, bez spacji i bez kolejnego `-`. Wartość pusta lub niepoprawna oznacza neutralną domyślną. |

## Uwierzytelnianie

Logowanie działa na koncie, którym się uwierzytelniasz: domyślnie **root** lub konto o niższych uprawnieniach (`shell`). Klucze są domyślne i logują tylko jako root, `shell` wymaga hasła. Hasła są opcjonalne.

| Klucz | Domyślnie | Znaczenie |
|-----|---------|---------|
| `PUBKEY_AUTH` | `1` | Zezwól na logowanie kluczem publicznym (odczytuje autoryzowane klucze w magazynie sekretów). |
| `PASSWORD_AUTH` | `0` | Zezwól na logowanie hasłem. Gdy wyłączone, demon jest uruchamiany z wyłączonym uwierzytelnianiem hasłem. |
| `MAX_AUTH_TRIES` | `3` | Dozwolona liczba nieudanych prób na połączenie. `0`, wartość pusta lub niepoprawna oznacza `3`. |

## Sesja / środowisko

| Klucz | Domyślnie | Znaczenie |
|-----|---------|---------|
| `LOGIN_SHELL` | `""` | Powłoka logowania (ścieżka bezwzględna). Pusta wartość używa domyślnej dla konta. |
| `HOME_DIR` | `/data/adb` | `HOME` i katalog startowy sesji (ścieżka bezwzględna). Pusta wartość używa katalogu domowego roota (`/`). Do domyślnego może wejść tylko root. |
| `PASS_ENV` | `1` | Sesja dziedziczy platformowe środowisko demona (`BOOTCLASSPATH` itp.). Wymagane przez narzędzia root-ops uruchamiane przez SSH, które odwołują się do frameworka Androida (`am`, `content`, `pm`). |
| `EXTRA_ENV` | `""` | Dodatkowe środowisko, `'K=V;K2=V2'` (wymaga włączonego `PASS_ENV`). Wpis, który nie ma postaci `NAME=value`, jest pomijany. Nazwy zaczynające się od `DROPBEAR_` są pomijane. |
| `IDLE_TIMEOUT` | `0` | Rozłącz po N sekundach bezczynności. `0` wyłącza. |
| `KEEPALIVE` | `0` | Wysyłaj keepalive co N sekund. `0` wyłącza. |
| `RECEIVE_WINDOW` | `""` | Rozmiar okna odbioru Dropbeara. Pusta wartość używa domyślnego. |

## Przekierowywanie (domyślnie wyłączone)

| Klucz | Domyślnie | Znaczenie |
|-----|---------|---------|
| `ALLOW_LOCAL_FORWARD` | `0` | Zezwól na lokalne (`-L`) przekierowywanie portów. |
| `ALLOW_REMOTE_FORWARD` | `0` | Zezwól na zdalne (`-R`) przekierowywanie portów. |
| `GATEWAY_PORTS` | `0` | Pozwól przekierowanym zdalnym portom wiązać się ze wszystkimi interfejsami (wymaga `ALLOW_REMOTE_FORWARD`). |

## Klucz hosta

| Klucz | Domyślnie | Znaczenie |
|-----|---------|---------|
| `HOSTKEY_TYPE` | `ed25519` | Typ klucza hosta: `ed25519` lub `ecdsa`. Generowany przy pierwszym uruchomieniu do magazynu sekretów. |

> **RSA został usunięty jako typ klucza hosta**: jego przestarzałe podpisy `ssh-rsa` (SHA-1) są niebezpieczne, a `ed25519` i `ECDSA` są nowoczesne, znacznie silniejsze i szybsze.

> **Klucz hosta `ecdsa` utworzony przez wersję starszą niż v1.17** pochodzi z Dropbeara z błędem w generowaniu takich kluczy
> (CVE-2026-146431). Usuń `hostkey_ecdsa` z magazynu sekretów i uruchom demona ponownie, aby uzyskać nowy.

## Magazyn sekretów

Nie konfigurowany tutaj, ustalany na podstawie `START_IN_BFU`:

- **AFU (domyślnie):** `/data/misc_ce/0/vddropbear/secret`: szyfrowany poświadczeniami, dostępny
  dopiero po odblokowaniu urządzenia.
- **BFU:** `/data/adb/vddropbear/secret`: szyfrowany na poziomie urządzenia, czytelny przed pierwszym odblokowaniem.

Przechowuje klucz hosta, `authorized_keys` oraz plik z hashem `passwd`. Format hashu hasła opisuje
[BUILDING.md](BUILDING.md).

## Mechanizm aktualizacji

Karta **Aktualizacje** trzyma własne ustawienia w `/data/adb/vddropbear/vdlu/config`:

| Klucz | Domyślnie | Znaczenie |
|-----|---------|---------|
| `auto_on_webui_open` | `1` | Sprawdzaj aktualizacje i instaluj je przy otwarciu WebUI. |
| `auto_on_reboot` | `1` | To samo przy każdym rozruchu, nawet gdy demon jest wyłączony. Przy `0` aktualizacja, która już czeka na ponowne uruchomienie, i tak zostaje dokończona. |
| `silent_update` | `0` | Nie pokazuj paska ponownego uruchomienia. |
| `boot_retry_interval` | `30` | Liczba sekund między próbami przy starcie, gdy nie ma sieci, nie ma takiej, na którą pozwala `net_policy`, lub połączenie się zrywa. Po każdym nieudanym zapytaniu czas oczekiwania się podwaja, do 15 minut, dopóki sieć jest dostępna. |
| `boot_retry_minutes` | `1440` | Jak długo ponawiać próby. `0` wyłącza ponawianie. |
| `net_policy` | `any` | Sieć dozwolona do pobierania: `any`, `wifi` lub `mobile`. Drobne sprawdzenie, czy jest nowa wersja, działa w każdej sieci. |
| `source` | publiczny kanał | Skąd odczytywany jest podpisany kanał. |
| `channel` | `stable` | Kanał wydań, z którego pochodzą aktualizacje. Istnieje tylko `stable`. |
| `profile` | `hardened` | Podpis wymagany, downgrade'y zablokowane. Zostaw bez zmian. |

Mechanizm aktualizacji nigdy nie zmienia własnych plików (folder `vdlu/` modułu): nowy silnik lub klucz podpisu trafia na urządzenie tylko przez instalację `.zip`.
Nowa binarka demona zaczyna działać przy następnym restarcie demona.

Ustaw oba klucze `auto_` na `0`, a moduł nie wykona żadnego żądania sieciowego, dopóki nie naciśniesz przycisku.

## Preferencje interfejsu

Język, motyw i skala interfejsu WebUI **nie** są częścią tej konfiguracji. To osobiste ustawienia
wyświetlania, przechowywane przez WebUI na urządzeniu i wybierane w sekcji **Interfejs** na jego karcie **Ustawienia**, bez
wpływu na demona ani na plik konfiguracyjny. Zobacz [przewodnik użytkownika](USER-GUIDE.md).

<!-- doc-footer -->

---

> _Ta dokumentacja została wygenerowana za pomocą Claude (Anthropic) i jest utrzymywana przez VD171. Poprawki i ulepszenia są mile widziane, zobacz [CONTRIBUTING.md](CONTRIBUTING.md)._

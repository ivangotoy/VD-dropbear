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
  <a href="https://github.com/VD171/VD-dropbear/wiki/pl-Home">Wiki</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/pl-USER-GUIDE">Przewodnik użytkownika</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/pl-CONFIGURATION">Konfiguracja</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/pl-ARCHITECTURE">Architektura</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/pl-AI-AGENTS">Agenci AI</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="https://xdaforums.com/t/VD-Dropbear.4808524/">XDA thread</a>
</p>

> **Languages:** [English](README.md) · [العربية](README.ar.md) · [Čeština](README.cs.md) · [Deutsch](README.de.md) · [Español](README.es.md) · [فارسی](README.fa.md) · [Français](README.fr.md) · [हिन्दी](README.hi.md) · [Bahasa Indonesia](README.id.md) · [Italiano](README.it.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Nederlands](README.nl.md) · Polski · [Português](README.pt.md) · [Русский](README.ru.md) · [Svenska](README.sv.md) · [ไทย](README.th.md) · [Türkçe](README.tr.md) · [Українська](README.uk.md) · [Tiếng Việt](README.vi.md) · [中文](README.zh.md)

**Samodzielny, w pełni konfigurowalny serwer SSH [Dropbear](https://matt.ucc.asn.au/dropbear/)**,
dostarczany jako moduł KernelSU / APatch / Magisk. Uruchamia się samodzielnie i nie zależy od żadnego innego modułu.

> ⚠️ **Logowanie domyślnie daje pełną powłokę ROOT.** Traktuj to jak klucze do
> urządzenia: preferuj klucze publiczne zamiast haseł i trzymaj port z dala od publicznego internetu.

## Zrzuty ekranu

<p align="center">
  <img src="screenshots/status.png" width="24%" alt="Status"> <img src="screenshots/settings.png" width="24%" alt="Settings"> <img src="screenshots/keys.png" width="24%" alt="Keys"> <img src="screenshots/passwords.png" width="24%" alt="Passwords">
</p>

## Dlaczego

Wbudowany sposób Androida na uzyskanie powłoki we własnym telefonie to ADB (debugowanie USB), a jego
włączenie jest inwazyjne i zdradza użytkownika. `adb_enabled` i `development_settings_enabled` to ustawienia
odczytywalne przez wszystkich: każda aplikacja, SDK czy biblioteka antyfraudowa / RASP może je odczytać,
połączenie jest logowane, a nie ma wspieranego sposobu, aby ukryć, że ADB jest, lub kiedykolwiek było,
włączone. To ujawnienie towarzyszy ci nawet na fabrycznym, nierootowanym telefonie: aby uzyskać powłokę,
musisz to ogłosić.

VD Dropbear to prywatna alternatywa. Na zrootowanym urządzeniu daje prawdziwy serwer SSH: powłokę root,
SFTP i rsync przez sieć, bez śladu `adb_enabled`, bez flagi debugowania USB, z banerem, który ukrywa wersję, i z poświadczeniami, które kontrolujesz. Twój dostęp pozostaje twój, zamiast globalnie
odczytywalnej flagi „jestem debugowany”, którą może przeczytać cokolwiek na urządzeniu.

## Funkcje

- **Jeden demon, zawsze.** Uruchamia się przy starcie systemu i z przycisku **Action** w menedżerze, a z
  poziomu WebUI możesz go w dowolnej chwili **uruchomić / zatrzymać / zrestartować**, nigdy więcej niż jedna instancja.
- **Wszystko jest konfigurowalne** z WebUI (lub `/data/adb/vddropbear/config`):
  - port oraz powiązania: loopback / wszystkie / IPv4 / IPv6 / konkretne adresy
  - **start przed pierwszym odblokowaniem (BFU) lub dopiero po nim (AFU)**, jeden przełącznik
  - uwierzytelnianie kluczem publicznym i/lub hasłem, maksymalna liczba prób uwierzytelnienia
  - powłoka logowania, `HOME`, dodatkowe środowisko
  - limit bezczynności, keepalive, okno odbioru
  - lokalne / zdalne przekierowanie portów oraz porty bramy (wszystko domyślnie **wyłączone**)
  - typ klucza hosta (ed25519 / ecdsa)
- **Ukryty baner wersji.** Protokół SSH wymaga *jakiegoś* banera, więc nie można go usunąć, ale VD Dropbear
  zastępuje go takim, który nie podaje ani nazwy serwera, ani jego wersji. Po wymianie kluczy nadal można poznać,
  że to Dropbear, więc ukrywana jest wersja, a nie samo oprogramowanie.
- **Sekrety przechowywane rozsądnie** (zobacz [Model bezpieczeństwa](#model-bezpieczeństwa)).
- **Przynieś własne poświadczenia.** Dodawaj autoryzowane klucze i konta z hasłem. Logowanie działa jako konto,
  którym się uwierzytelniasz: domyślnie **root** albo, z hasłem, konto Androida o niższych uprawnieniach (`shell`,
  `system`). Logowanie kluczem działa tylko dla roota. WebUI wymaga
  hasła o długości co najmniej 12 znaków i nigdy nie przechowuje go jako zwykłego tekstu.
- **Wbudowany transfer i synchronizacja plików.** Pakiet zawiera `sftp-server`, `scp` i `rsync`, więc SFTP,
  sshfs, klienci graficzni oraz kopie zapasowe, wszystko działa przez to samo połączenie.
- **SSH przez USB, bez ADB.** Włącz tethering USB i przypnij demona do adresu USB: ta sama sesja przez kabel, szybsza i stabilniejsza niż wifi przy dużych transferach.
- **Każde urządzenie i emulator.** `arm64-v8a`, `armeabi-v7a`, `x86`, `x86_64`. Demon jest budowany dla Androida 7.0 i nowszych, a narzędzia do transferu plików dla Androida 9.
- **Zlokalizowany WebUI z możliwością zmiany motywu.** Interfejs mówi w 22 językach (rozpoznaje pismo
  od prawej do lewej dla arabskiego i perskiego), z motywami **Systemowy / Ciemny / Jasny** oraz
  regulowaną skalą interfejsu. Każdy wybór jest zapamiętywany na urządzeniu, wszystko w sekcji **Interfejs** na karcie **Ustawienia**.

## Agenci AI

Stały punkt końcowy SSH zmienia twój telefon w coś, czym **autonomiczny agent AI może sterować bezpośrednio**.
Każdy agent potrafiący obsługiwać powłokę lub połączenie SSH (Claude Code, aider, skrypt z LLM w pętli, twoja
własna automatyzacja) otrzymuje prawdziwą sesję root na urządzeniu, przez sieć, bez kabla USB i bez żadnej z
samozdradzających flag debugowania ADB. Agent widzi normalną powłokę w stylu Linuksa i może:

- czytać i edytować pliki, przełączać ustawienia oraz zarządzać modułami, pakietami i usługami;
- segregować logi, pobierać artefakty i na żądanie uruchamiać diagnostykę lub analizę śledczą;
- przenosić i synchronizować pliki w obie strony przez `scp` / `sftp` / `rsync`, do kopii zapasowych, migracji lub provisioningu;
- sterować całą flotą zrootowanych urządzeń z jednego miejsca, przy czym każde jest osiągalne za pomocą własnego klucza.

Ponieważ projekt jest zbudowany tak, aby był **przyjazny dla AI**: udokumentowany plik konfiguracyjny, jawny
[kontrakt env](patches/README.md) środowiska uruchomieniowego, przewidywalne ścieżki i status w zwykłym tekście,
agent może odkryć sposób jego użycia bez zgadywania.

> **Domyślnie root, więc traktuj to jak root.** Domyślne logowanie ląduje jako root, a możesz też zalogować się
> na konto o niższych uprawnieniach (`shell`, `system`), zobacz
> ostrzeżenie poniżej. Przekazując dostęp agentowi, daj mu własne poświadczenia (nie swój osobisty klucz) i ogranicz
> powiązania do zaufanych sieci (adres VPN albo loopback, gdy agent działa na samym urządzeniu, nigdy otwarty internet). Aby ograniczyć jego zasięg, skieruj go na
> konto o niższych uprawnieniach, takie jak `shell`, które wymaga logowania hasłem, w przeciwnym razie pozostaw
> uwierzytelnianie hasłem wyłączone. Usunięcie klucza blokuje nowe logowania, a **Zatrzymaj** w WebUI zamyka też
> wszystkie otwarte sesje.

## Instalacja

Wgraj zip modułu w menedżerze KernelSU, APatch lub Magisk (albo z wiersza poleceń za pomocą
`ksud module install` / `apd module install`) i uruchom urządzenie ponownie, bo dopiero wtedy menedżer aktywuje moduł. Potem otwórz jego **WebUI**,
ustaw port i dodaj swoje klucze. Magisk nie ma własnego WebUI: otwórz stronę w aplikacji, która
wyświetla WebUI modułów, takiej jak KsuWebUIStandalone lub WebUI X.

## Model bezpieczeństwa

### Gdzie żyją sekrety: BFU vs AFU

`/data/adb` to pamięć **szyfrowana na poziomie urządzenia (DE)**: jest odszyfrowywana *zanim* użytkownik odblokuje telefon
(Before First Unlock), więc wszystko, co się tam znajduje, jest odczytywalne przed odblokowaniem. `/data/misc_ce`
to pamięć **szyfrowana poświadczeniami (CE)**: Android utrzymuje ją zaszyfrowaną, dopóki użytkownik nie odblokuje (After First Unlock).

- **Tryb AFU (domyślny, `START_IN_BFU=0`):** demon czeka na odblokowanie i odczytuje swój klucz hosta,
  `authorized_keys` oraz hashe haseł z pamięci CE. Maksymalna ochrona, SSH działa dopiero po tym, jak urządzenie
  zostanie odblokowane co najmniej raz od uruchomienia.
- **Tryb BFU (`START_IN_BFU=1`):** demon startuje przed odblokowaniem, dzięki czemu możesz zalogować się przez SSH
  wcześnie (na przykład, aby zdalnie odblokować urządzenie). Jego sekrety znajdują się wtedy w pamięci DE i są
  odczytywalne przed odblokowaniem, to celowy i udokumentowany kompromis. Włączaj go tylko, jeśli potrzebujesz
  SSH przed odblokowaniem.

Przełączenie trybu w WebUI przenosi klucze, hasła i klucz hosta do drugiego magazynu, więc nie zostaje po nich nic
czytelnego. Jeśli edytujesz plik konfiguracyjny ręcznie, przenieś je samodzielnie.

Celowo **nie** dodajemy własnego szyfrowania na wierzchu CE: jest już zaszyfrowane poświadczeniem użytkownika, a
nałożenie kolejnego szyfru wymagałoby klucza, który musiałby gdzieś się znajdować (na DE byłby ujawniony, a wyprowadzenie go z poświadczenia użytkownika to po prostu ponowna implementacja CE). To kupiłoby fałszywe poczucie
bezpieczeństwa, a nie prawdziwą ochronę.

### Hasła

Logowanie hasłem jest **domyślnie wyłączone**, ponieważ logowanie domyślnie to root, a klucze są o wiele bezpieczniejsze.
Gdy jednak ustawisz hasło, WebUI wymaga co najmniej 12 znaków i przechowuje wyłącznie hash, nigdy zwykły tekst.

## Kompilacja

Binarka serwera jest budowana z **upstream [mkj/dropbear](https://github.com/mkj/dropbear)** z niewielkim,
audytowalnym zestawem patchy (zobacz [`patches/`](patches/)): neutralny/konfigurowalny ciąg tożsamości, sterowane
konfiguracją ścieżki dla `authorized_keys` i pliku haseł, poprawka katalogu domowego i powłoki logowania sesji,
`/system/bin/sh` akceptowana na Androidzie jako powłoka logowania oraz cudzysłów ze znakiem ucieczki
w `command="..."` w `authorized_keys`, który nie kończy już listy opcji. Ponadto: katalog dołączonych narzędzi, przekazywany jako otwarty deskryptor sesji, która nie jest rootem i nie może wejść do `/data/adb`.
Binarki są przebudowywane lokalnie za pomocą `scripts/build.sh` i commitowane wraz z ich sha256 w `module/bin/PROVENANCE.json`, które CI sprawdza przed złożeniem zipa. Zobacz
[`.github/workflows/`](.github/workflows/) i [`CONTRIBUTING.md`](CONTRIBUTING.md).

## Aktualizacje przyrostowe (VDLU)

VD Dropbear dostarcza silnik **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate) (VDLU)** (wbudowany w `module/vdlu/`): moduł aktualizuje się sam, pobierając tylko zmienione pliki (bloby adresowane treścią + podpisany `manifest.json`), zamiast pobierać ponownie cały `.zip`. Profil **Hardened**: podpis ed25519 jest obowiązkowy, a downgrade'y są blokowane, pełny `.zip` pozostaje ważny jako rozwiązanie zapasowe.

- **Domyślnie włączone:** silnik sprawdza podpisany kanał i instaluje to, co się zmieniło, przy rozruchu (w tle, nigdy go nie blokując) oraz przy otwarciu WebUI. Oba przełączniki są na karcie **Aktualizacje**.
- **LIVE** (bez restartu): pliki są podmieniane na miejscu. No-op, gdy żaden kanał nie jest osiągalny.
- **Stan** w `/data/adb/vddropbear/vdlu/`, poza modułem: ustawienia i pobrane pliki przetrwają reflash, rozpoczęta aktualizacja nie.
- **WebUI:** panel **Aktualizacje** z powiadomieniem o postępie i anulowaniem, polityką sieci i trybem cichym.

## Dokumentacja

<!-- vd-docs -->
- **[Wiki](https://github.com/VD171/VD-dropbear/wiki/pl-Home)**: pełna dokumentacja, do przeglądania online.
- **[Przewodnik użytkownika](https://github.com/VD171/VD-dropbear/wiki/pl-USER-GUIDE)**: instalacja, klucze, hasła, łączenie, transfer plików, BFU/AFU.
- **[Konfiguracja](https://github.com/VD171/VD-dropbear/wiki/pl-CONFIGURATION)**: każde ustawienie, z wartościami domyślnymi.
- **[Architektura](https://github.com/VD171/VD-dropbear/wiki/pl-ARCHITECTURE)** i **[Struktura plików](https://github.com/VD171/VD-dropbear/wiki/pl-FILE-STRUCTURE)**: jak działają moduł i demon oraz gdzie wszystko się znajduje.
- **[Agenci AI](https://github.com/VD171/VD-dropbear/wiki/pl-AI-AGENTS)**: bezpieczne korzystanie z autonomicznego agenta przez SSH.
- **[Budowanie](https://github.com/VD171/VD-dropbear/wiki/pl-BUILDING)**: proces budowania oraz historia crypt()/kompilacji skrośnej na Androidzie.
- **[Współtworzenie](CONTRIBUTING.md)** i **[Bezpieczeństwo](SECURITY.md)**.
- **[Changelog](CHANGELOG.md)** i **[Kodeks postępowania](CODE_OF_CONDUCT.md)**.

Każda strona wiki jest też przetłumaczona na każdy język z przełącznika powyżej, te same źródła znajdują się w [`docs/`](docs/).
<!-- /vd-docs -->

## Zobacz także

- **[COPG-VD](https://github.com/VD171/COPG-VD)**: globalne fałszowanie odcisku urządzenia, dla całego urządzenia z zakresem dla poszczególnych aplikacji i z WebUI.
- **[VDBackup](https://github.com/VD171/VD-Backup)**: pełna kopia zapasowa i przywracanie aplikacji oraz danych z uprawnieniami root, obsługiwane w całości z poziomu WebUI.
- **[VDGoogle](https://github.com/VD171/VD-Google)**: twoje usługi Google (RCS, Wallet, atestacje Play Integrity), odczytywane na urządzeniu przez root.
- **[VDInstaller](https://github.com/VD171/VD-Installer)**: bezproblemowy instalator sideload z uprawnieniami root dla pojedynczych, wsadowych i dzielonych APK, z przełącznikiem weryfikatora Play Protect i fałszowaniem źródła instalacji.
- **[VDInfos](https://github.com/VD171/VD-Infos)**: debuger metod urządzenia, który odczytuje każdą pozycję wszystkimi metodami zdolnymi ją odczytać i porównuje je obok siebie.
- **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate)**: przyrostowy silnik samoaktualizacji bez flashowania, wbudowany w moduły KernelSU, APatch i Magisk.
- **[VDModules](https://github.com/VD171/VD-Modules)**: dom i katalog ekosystemu Androida VD171.
- **[@VictorGabriel7Dev/build.prop](https://github.com/VictorGabriel7Dev/build.prop)**: zbiór danych odcisków `build.prop` urządzeń Pixel (fork od [@T3SL4](https://github.com/0x11DFE)).
- **[@VictorGabriel7Dev/mtproto-store](https://github.com/VictorGabriel7Dev/mtproto-store)**: używaj Telegrama jako magazynu obiektów z małego Go CLI.

## Kontakt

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

## Licencja

Własny kod VD Dropbear jest na licencji **Apache-2.0**, zobacz [LICENSE](LICENSE). Moduł dołącza także binarki
osób trzecich: [Dropbear](https://matt.ucc.asn.au/dropbear/) (styl MIT), `sftp-server` i `scp` z OpenSSH (BSD)
oraz `rsync` (GPL-3.0), każda na własnej licencji, zobacz [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md), w tym
jak przestrzegamy GPL dla rsync. Nasz kod Apache-2.0 pozostaje nienaruszony (binarka GPL jest jedynie agregowana,
nie linkowana).

## Znaki towarowe

VD Dropbear to niezależny, nieoficjalny projekt, niezwiązany z żadną stroną trzecią ani przez nią popierany.
„Android” jest znakiem towarowym Google LLC. „SSH” jest zarejestrowanym znakiem towarowym SSH Communications
Security. VD Dropbear działa w całości na twoim urządzeniu.

## Etykiety

`SSH` `Dropbear` `KernelSU` `Magisk` `APatch` `root` `sshd` `remote-access` `openssh-alternative` `Android` `BFU` `VD-dropbear`

---

📣 **Dołącz do kanału po aktualizacje:** @Priv8_VD https://t.me/Priv8_VD

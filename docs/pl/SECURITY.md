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

> **Languages:** [English](../../SECURITY.md) · [العربية](../ar/SECURITY.md) · [Čeština](../cs/SECURITY.md) · [Deutsch](../de/SECURITY.md) · [Español](../es/SECURITY.md) · [فارسی](../fa/SECURITY.md) · [Français](../fr/SECURITY.md) · [हिन्दी](../hi/SECURITY.md) · [Bahasa Indonesia](../id/SECURITY.md) · [Italiano](../it/SECURITY.md) · [日本語](../ja/SECURITY.md) · [한국어](../ko/SECURITY.md) · [Nederlands](../nl/SECURITY.md) · Polski · [Português](../pt/SECURITY.md) · [Русский](../ru/SECURITY.md) · [Svenska](../sv/SECURITY.md) · [ไทย](../th/SECURITY.md) · [Türkçe](../tr/SECURITY.md) · [Українська](../uk/SECURITY.md) · [Tiếng Việt](../vi/SECURITY.md) · [中文](../zh/SECURITY.md)

---

# Polityka bezpieczeństwa

## Jedna rzecz, którą trzeba zrozumieć

VD Dropbear uruchamia serwer SSH, a **logowanie domyślnie daje powłokę roota**. Bezpieczeństwo Twojego
urządzenia jest więc równe bezpieczeństwu konfiguracji i poświadczeń tego serwera. Prosimy:

- **Preferuj klucze publiczne zamiast haseł.** Logowanie hasłem jest domyślnie wyłączone.
- Jeśli musisz użyć hasła, użyj silnego. WebUI wymaga co najmniej 12 znaków i przechowuje wyłącznie hash.
- **Nie wystawiaj portu do publicznego Internetu.** Powiąż go z adresem w zaufanej sieci LAN lub VPN.
  Loopback jest osiągalny tylko z samego urządzenia, ale tam dla każdej aplikacji.
- Zrozum **kompromis BFU**: włączenie uruchamiania przed odblokowaniem umieszcza klucz hosta i
  poświadczenia w magazynie szyfrowanym na poziomie urządzenia, czytelnym, zanim urządzenie zostanie
  odblokowane. Pozostaw to wyłączone, chyba że potrzebujesz SSH przed odblokowaniem.
- Trzymaj przekierowywanie wyłączone, chyba że go potrzebujesz (domyślnie jest wyłączone).

## Co VD Dropbear robi, aby pomóc

- Neutralny baner, który nie podaje ani nazwy serwera, ani jego wersji. Po wymianie kluczy nadal można poznać,
  że to Dropbear, więc ukrywana jest wersja, a nie samo oprogramowanie.
- Poświadczenia domyślnie w magazynie szyfrowanym poświadczeniami (odszyfrowywane dopiero po odblokowaniu).
- Demon SSH nie wykonuje żadnych własnych połączeń sieciowych, bez telemetrii, bez analityki. Przyrostowy mechanizm aktualizacji (VDLU) jest **domyślnie włączony**: przy rozruchu i przy otwarciu WebUI pobiera swój podpisany kanał z git.digtvbg.com i instaluje to, co się zmieniło. Aby to wyłączyć, wyłącz oba przełączniki na karcie **Aktualizacje**.

## Wspierane wersje

Poprawki bezpieczeństwa trafiają do najnowszego wydania. Plik binarny serwera śledzi oryginalnego
Dropbeara, a wydanie bezpieczeństwa upstreamu jest przebudowywane i commitowane ręcznie, a następnie dostarczane w kolejnym wydaniu.

## Zgłaszanie podatności

Prosimy zgłaszać problemy bezpieczeństwa prywatnie, a nie w publicznym zgłoszeniu:

- **E-mail:** vd.priv8@pm.me
- **Telegram:** [@VD_Priv8](https://t.me/VD_Priv8)

Podaj wersję, opis oraz (najlepiej) sposób odtworzenia. Otrzymasz potwierdzenie, a my uzgodnimy z Tobą
poprawkę oraz harmonogram ujawnienia. W przypadku podatności w samym Dropbearze prosimy zgłosić je także
do upstreamu pod adresem <https://matt.ucc.asn.au/dropbear/>.

<!-- doc-footer -->

---

> _Ta dokumentacja została wygenerowana za pomocą Claude (Anthropic) i jest utrzymywana przez VD171. Poprawki i ulepszenia są mile widziane, zobacz [CONTRIBUTING.md](CONTRIBUTING.md)._

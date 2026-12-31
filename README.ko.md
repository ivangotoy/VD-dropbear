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
  <a href="https://github.com/VD171/VD-dropbear/wiki/ko-Home">Wiki</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/ko-USER-GUIDE">사용자 가이드</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/ko-CONFIGURATION">설정</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/ko-ARCHITECTURE">아키텍처</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/ko-AI-AGENTS">AI 에이전트</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="https://xdaforums.com/t/VD-Dropbear.4808524/">XDA thread</a>
</p>

> **Languages:** [English](README.md) · [العربية](README.ar.md) · [Čeština](README.cs.md) · [Deutsch](README.de.md) · [Español](README.es.md) · [فارسی](README.fa.md) · [Français](README.fr.md) · [हिन्दी](README.hi.md) · [Bahasa Indonesia](README.id.md) · [Italiano](README.it.md) · [日本語](README.ja.md) · 한국어 · [Nederlands](README.nl.md) · [Polski](README.pl.md) · [Português](README.pt.md) · [Русский](README.ru.md) · [Svenska](README.sv.md) · [ไทย](README.th.md) · [Türkçe](README.tr.md) · [Українська](README.uk.md) · [Tiếng Việt](README.vi.md) · [中文](README.zh.md)

KernelSU / APatch / Magisk 모듈로 패키징된 **독립 실행형이며 완전히 설정 가능한
[Dropbear](https://matt.ucc.asn.au/dropbear/) SSH 서버**입니다. 스스로 실행되며 다른 어떤 모듈에도 의존하지 않습니다.

> ⚠️ **로그인은 기본적으로 완전한 ROOT 셸이 됩니다.** 이것을 기기의 열쇠처럼 다루세요.
> 비밀번호보다 공개 키를 우선하고, 포트를 공개 인터넷에 노출하지 마세요.

## 스크린샷

<p align="center">
  <img src="screenshots/status.png" width="24%" alt="Status"> <img src="screenshots/settings.png" width="24%" alt="Settings"> <img src="screenshots/keys.png" width="24%" alt="Keys"> <img src="screenshots/passwords.png" width="24%" alt="Passwords">
</p>

## 왜

안드로이드에서 자기 휴대폰에 셸을 얻는 기본 방법은 ADB(USB 디버깅)인데, 이를 켜는 것은 침습적이고 스스로를
노출시킵니다. `adb_enabled`와 `development_settings_enabled`는 누구나 읽을 수 있는 설정이라 어떤 앱, SDK,
사기 방지 / RASP 라이브러리든 읽을 수 있고, 연결은 로그로 남으며, ADB가 켜져 있거나 켜진 적이 있다는 사실을 숨길
공식적인 방법은 없습니다. 이 노출은 루팅하지 않은 순정 휴대폰에서도 따라다닙니다. 셸을 얻으려면 그 사실을
드러내야만 합니다.

VD Dropbear는 프라이빗한 대안입니다. 루팅된 기기에서 진짜 SSH 서버(root 셸, 네트워크를 통한 SFTP와 rsync)를
제공하며, `adb_enabled` 흔적도, USB 디버깅 플래그도 없고, 버전을 숨기는 배너와 당신이 통제하는
자격 증명을 갖추고 있습니다. 당신의 접근 권한은 당신의 것으로 남습니다. 기기의 무엇이든 읽을 수 있는, 전역으로
읽히는 "나는 디버깅 중입니다"라는 플래그가 아닙니다.

## 기능

- **데몬은 언제나 하나.** 부팅 시와 매니저의 **Action** 버튼에서 시작되며, WebUI에서 언제든지
  **시작 / 중지 / 다시 시작** 할 수 있습니다. 인스턴스가 둘 이상이 되는 일은 결코 없습니다.
- **모든 것이 WebUI에서 설정 가능**(또는 `/data/adb/vddropbear/config`):
  - 포트, 그리고 loopback / 전체 / IPv4 / IPv6 / 특정 주소로의 바인드
  - **첫 잠금 해제 전(BFU)에 시작할지, 그 이후에만(AFU) 시작할지**, 단일 토글
  - 공개 키 및/또는 비밀번호 인증, 최대 인증 시도 횟수
  - 로그인 셸, `HOME`, 추가 환경 변수
  - 유휴 시간 제한, keepalive, 수신 윈도우
  - 로컬 / 원격 포트 포워딩과 게이트웨이 포트(모두 기본적으로 **꺼짐**)
  - 호스트 키 유형(ed25519 / ecdsa)
- **숨겨진 버전 배너.** SSH 프로토콜은 *어떤* 배너를 요구하므로 제거할 수는 없지만, VD Dropbear는 이를 서버의
  이름도 버전도 밝히지 않는 것으로 교체합니다. 키 교환으로는 여전히 Dropbear임을 알 수 있으므로, 숨겨지는 것은
  버전이지 소프트웨어가 아닙니다.
- **시크릿은 합리적으로 저장**([보안 모델](#보안-모델) 참조).
- **자신의 자격 증명을 가져오기.** 승인된 키와 비밀번호 계정을 추가하세요. 로그인은 인증에 사용한 계정으로
  실행됩니다. 기본값은 **root**이며, 비밀번호를 사용하면 권한이 낮은 Android 계정(`shell`, `system`)으로도 로그인할 수 있습니다.
  키 로그인은 root에서만 동작합니다. WebUI는 12자 이상의 비밀번호를 요구하며 이를 평문으로 저장하는 일이 결코 없습니다.
- **파일 전송과 동기화 내장.** 번들에는 `sftp-server`, `scp`, `rsync`가 포함되어 있어 SFTP, sshfs, GUI 클라이언트,
  백업이 모두 같은 연결 위에서 동작합니다.
- **USB를 통한 SSH, ADB 없이.** USB 테더링을 켜고 데몬을 USB 주소에 바인드하세요: 케이블로 같은 세션이 되며, 큰 전송에서는 wifi보다 빠르고 안정적입니다.
- **모든 기기와 에뮬레이터.** `arm64-v8a`, `armeabi-v7a`, `x86`, `x86_64`. 데몬은 Android 7.0 이상용으로, 파일 전송 도구는 Android 9용으로 빌드됩니다.
- **현지화되고 테마를 바꿀 수 있는 WebUI.** 인터페이스는 22개 언어를 구사하며(아랍어와 페르시아어의 오른쪽에서 왼쪽 표기 인식), **시스템 / 어두움 / 밝음** 테마와 조절 가능한 인터페이스 배율을 갖추고 있습니다. 모든 선택은 기기에 기억되며, 전부 **설정** 탭의 **인터페이스**에 있습니다.

## AI 에이전트

상시 대기하는 SSH 엔드포인트는 당신의 휴대폰을 **자율 AI 에이전트가 직접 조작할 수 있는** 것으로 바꿉니다. 셸이나
SSH 연결을 다룰 수 있는 에이전트(Claude Code, aider, LLM을 루프에 넣은 스크립트, 당신만의 자동화)는 네트워크를 통해
기기에서 진짜 root 세션을 얻습니다. USB 연결선도, 스스로를 노출하는 ADB의 디버그 플래그도 필요 없습니다. 에이전트는
평범한 Linux 유사 셸을 보며 다음을 할 수 있습니다:

- 파일을 읽고 편집하고, 설정을 바꾸고, 모듈·패키지·서비스를 관리하기;
- 로그를 분류하고, 아티팩트를 가져오고, 요청에 따라 진단이나 포렌식을 실행하기;
- `scp` / `sftp` / `rsync`로 파일을 양방향으로 이동·동기화하여 백업, 마이그레이션, 프로비저닝에 사용하기;
- 루팅된 기기 전체를 한곳에서 운용하고, 각 기기를 저마다의 키로 도달 가능하게 하기.

이 프로젝트는 **AI 친화적**으로 만들어졌기에(문서화된 설정 파일, 명시적인 런타임 [env 계약](patches/README.md),
예측 가능한 경로, 평문 상태) 에이전트는 추측 없이 사용법을 찾아낼 수 있습니다.

> **기본적으로 root이므로 root처럼 다루세요.** 기본 로그인은 root로 접속되며, 권한이 낮은 계정(`shell`, `system`)으로
> 로그인할 수도 있습니다(아래 경고 참조). 에이전트에게
> 접근 권한을 넘길 때는 (당신 개인 키가 아니라) 전용 자격 증명을 주고, 바인드를 신뢰하는 네트워크(VPN 주소, 또는 에이전트가
> 기기 자체에서 실행될 때는 loopback, 열린 인터넷은 절대 금물)로 한정하세요. 도달 범위를 제한하려면 `shell` 같은 권한이 낮은 계정을 가리키게 하세요.
> 여기에는 비밀번호 로그인이 필요하며, 그렇지 않다면 비밀번호 인증은 꺼둔 채로 두세요.
> 키를 제거하면 새 로그인이 차단되고, WebUI의 **중지** 버튼은 열려 있는 모든 세션도 닫습니다.

## 설치

KernelSU, APatch 또는 Magisk 매니저에서 모듈 zip을 플래시하고(또는 명령줄에서
`ksud module install` / `apd module install`) 재부팅하세요. 매니저는 그때 모듈을 활성화합니다. 그런 다음
**WebUI**를 열어 포트를 설정하고 키를 추가하세요. Magisk에는 자체 WebUI가 없습니다. KsuWebUIStandalone이나 WebUI X처럼
모듈 WebUI를 띄워 주는 앱으로 페이지를 여세요.

## 보안 모델

### 시크릿이 저장되는 곳: BFU 대 AFU

`/data/adb`는 **기기 암호화(DE)** 저장소입니다. 사용자가 휴대폰을 잠금 해제하기 *전에* 복호화되므로
(Before First Unlock), 그곳의 어떤 것이든 잠금 해제 전에 읽을 수 있습니다. `/data/misc_ce`는
**자격 증명 암호화(CE)** 저장소로, 안드로이드는 사용자가 잠금을 해제할 때까지 암호화된 상태로 유지합니다(After First Unlock).

- **AFU 모드(기본값, `START_IN_BFU=0`):** 데몬은 잠금 해제를 기다렸다가 호스트 키, `authorized_keys`,
  비밀번호 해시를 CE 저장소에서 읽습니다. 최대한의 보호이며, SSH는 기기가 부팅 이후 한 번 잠금 해제된 뒤에만 동작합니다.
- **BFU 모드(`START_IN_BFU=1`):** 데몬이 잠금 해제 전에 시작되어 일찍 SSH로 접속할 수 있습니다(예: 기기를 원격으로
  잠금 해제하기 위해). 그러면 시크릿이 DE 저장소에 놓여 잠금 해제 전에 읽힙니다. 이는 의도적이고 문서화된 절충입니다.
  잠금 해제 전 SSH가 필요한 경우에만 활성화하세요.

WebUI에서 모드를 바꾸면 키, 비밀번호, 호스트 키가 다른 저장소로 옮겨지므로 읽을 수 있는 것이 남지 않습니다.
설정 파일을 직접 편집한다면 이들을 직접 옮기세요.

우리는 의도적으로 CE 위에 자체 암호화를 **덧붙이지 않습니다**. 이미 사용자 자격 증명으로 암호화되어 있고, 또 다른
암호를 겹치면 어딘가에 두어야 하는 키가 필요합니다(DE에 두면 노출되고, 사용자 자격 증명에서 유도하는 것은 CE를
재구현하는 것일 뿐입니다). 그것은 진짜 보호가 아니라 거짓된 안도감을 살 뿐입니다.

### 비밀번호

비밀번호 로그인은 **기본적으로 꺼져 있습니다**. 로그인이 기본적으로 root이며 키가 훨씬 안전하기 때문입니다. 비밀번호를
설정할 때 WebUI는 12자 이상을 요구하고 해시만 저장하며, 평문은 결코 저장하지 않습니다.

## 빌드

서버 바이너리는 **upstream [mkj/dropbear](https://github.com/mkj/dropbear)**에서 빌드되며, 작고 감사 가능한
패치 세트가 적용됩니다([`patches/`](patches/) 참조): 중립적/설정 가능한 아이덴티티 문자열, `authorized_keys`와
비밀번호 파일을 위한 설정 기반 경로, 세션 홈과 로그인 셸 패치, Android에서 `/system/bin/sh`를 로그인 셸로 허용하는
패치, 그리고 `authorized_keys`의 `command="..."` 안에서 이스케이프된 따옴표가 옵션 목록을 끝내지 않게 하는 패치입니다. 또한, `/data/adb` 에 들어갈 수 없는 root가 아닌 세션에 번들 도구 폴더를 열린 디스크립터로 넘겨주는 패치도 있습니다. 바이너리는
`scripts/build.sh`로 로컬에서 다시 빌드해 커밋하며, sha256은 `module/bin/PROVENANCE.json`에 있고 CI가 zip을 만들기 전에 검증합니다. [`.github/workflows/`](.github/workflows/)와
[`CONTRIBUTING.md`](CONTRIBUTING.md)를 참조하세요.

## 증분 업데이트 (VDLU)

VD Dropbear는 **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate) (VDLU)** 엔진을 포함합니다(`module/vdlu/`에 벤더링): 모듈은 변경된 파일만 가져와 자신을 업데이트합니다(내용 주소 지정 blob + 서명된 `manifest.json`). 전체 `.zip`을 다시 내려받지 않습니다. **Hardened** 프로파일: ed25519 서명이 필수이고 다운그레이드가 차단되며, 전체 `.zip`은 폴백으로 유효하게 남습니다.

- **기본적으로 켜짐:** 부팅 시(백그라운드에서, 부팅을 결코 멈추지 않음)와 WebUI를 열 때 서명된 피드를 확인하고 변경된 것을 설치합니다. 두 스위치 모두 **업데이트** 탭에 있습니다.
- **LIVE**(재부팅 없음): 파일이 제자리에서 교체됩니다. 도달 가능한 피드가 없으면 no-op입니다.
- **상태**는 `/data/adb/vddropbear/vdlu/`, 모듈 바깥에 있습니다. 설정과 다운로드는 리플래시 후에도 남지만, 진행 중이던 업데이트는 남지 않습니다.
- **WebUI:** 진행 토스트와 취소, 네트워크 정책, 조용한 모드를 갖춘 **업데이트** 패널.

## 문서

<!-- vd-docs -->
- **[Wiki](https://github.com/VD171/VD-dropbear/wiki/ko-Home)**: 온라인에서 볼 수 있는 전체 문서.
- **[사용자 가이드](https://github.com/VD171/VD-dropbear/wiki/ko-USER-GUIDE)**: 설치, 키, 비밀번호, 연결, 파일 전송, BFU/AFU.
- **[설정](https://github.com/VD171/VD-dropbear/wiki/ko-CONFIGURATION)**: 모든 설정 항목과 기본값.
- **[아키텍처](https://github.com/VD171/VD-dropbear/wiki/ko-ARCHITECTURE)** 와 **[파일 구조](https://github.com/VD171/VD-dropbear/wiki/ko-FILE-STRUCTURE)**: 모듈과 데몬이 어떻게 동작하는지, 그리고 모든 것이 어디에 있는지.
- **[AI 에이전트](https://github.com/VD171/VD-dropbear/wiki/ko-AI-AGENTS)**: 자율 에이전트를 SSH로 안전하게 사용하기.
- **[빌드](https://github.com/VD171/VD-dropbear/wiki/ko-BUILDING)**: 빌드, 그리고 Android crypt()/크로스 컴파일 이야기.
- **[기여하기](CONTRIBUTING.md)** 와 **[보안](SECURITY.md)**.
- **[Changelog](CHANGELOG.md)** 와 **[행동 강령](CODE_OF_CONDUCT.md)**.

wiki의 각 페이지는 위 전환 메뉴의 각 언어로도 번역되어 있으며, 같은 소스가 [`docs/`](docs/) 아래에 있습니다.
<!-- /vd-docs -->

## 함께 보기

- **[COPG-VD](https://github.com/VD171/COPG-VD)**: 앱별 범위와 WebUI를 갖춘, 기기 전체의 전역 기기 지문 스푸핑.
- **[VDBackup](https://github.com/VD171/VD-Backup)**: WebUI에서 전부 제어하는, root 권한의 전체 앱 및 데이터 백업과 복원.
- **[VDGoogle](https://github.com/VD171/VD-Google)**: 사용자의 Google 서비스(RCS, Wallet, Play Integrity 증명)를 root를 통해 기기에서 읽습니다.
- **[VDInstaller](https://github.com/VD171/VD-Installer)**: Play Protect 검사기 토글과 설치 출처 스푸핑을 갖춘, 단일·일괄·분할 APK용 매끄러운 root 사이드로드 설치 프로그램.
- **[VDInfos](https://github.com/VD171/VD-Infos)**: 각 항목을 그것을 읽을 수 있는 모든 방법으로 읽어 나란히 비교하는 기기 메서드 디버거.
- **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate)**: KernelSU, APatch, Magisk 모듈에 내장된 플래시가 필요 없는 증분 자체 업데이트 엔진.
- **[VDModules](https://github.com/VD171/VD-Modules)**: VD171 안드로이드 생태계의 본거지이자 카탈로그.
- **[@VictorGabriel7Dev/build.prop](https://github.com/VictorGabriel7Dev/build.prop)**: Pixel `build.prop` 지문 데이터세트 ([@T3SL4](https://github.com/0x11DFE)의 포크).
- **[@VictorGabriel7Dev/mtproto-store](https://github.com/VictorGabriel7Dev/mtproto-store)**: 작은 Go CLI에서 Telegram을 객체 저장소로 사용하세요.

## 연락처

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

## 라이선스

VD Dropbear 자체 코드는 **Apache-2.0**입니다. [LICENSE](LICENSE)를 참조하세요. 모듈은 서드파티 바이너리도 함께
포함합니다: [Dropbear](https://matt.ucc.asn.au/dropbear/)(MIT 계열), OpenSSH의 `sftp-server`와 `scp`(BSD),
그리고 `rsync`(GPL-3.0), 각각 자체 라이선스를 따릅니다. [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)를
참조하세요. rsync에 대해 GPL을 어떻게 준수하는지도 포함되어 있습니다. 우리의 Apache-2.0 코드는 영향을 받지 않습니다
(GPL 바이너리는 단지 집합되어 있을 뿐 링크되지 않습니다).

## 상표

VD Dropbear는 독립적이고 비공식적인 프로젝트이며, 어떤 제3자와도 제휴하거나 그들의 보증을 받지 않았습니다.
"Android"는 Google LLC의 상표이고, "SSH"는 SSH Communications Security의 등록 상표입니다. VD Dropbear는 전적으로
당신의 기기에서 실행됩니다.

## 태그

`SSH` `Dropbear` `KernelSU` `Magisk` `APatch` `root` `sshd` `remote-access` `openssh-alternative` `Android` `BFU` `VD-dropbear`

---

📣 **업데이트를 받으려면 채널에 참여하세요:** @Priv8_VD https://t.me/Priv8_VD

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

> **Languages:** [English](../CONFIGURATION.md) · [العربية](../ar/CONFIGURATION.md) · [Čeština](../cs/CONFIGURATION.md) · [Deutsch](../de/CONFIGURATION.md) · [Español](../es/CONFIGURATION.md) · [فارسی](../fa/CONFIGURATION.md) · [Français](../fr/CONFIGURATION.md) · [हिन्दी](../hi/CONFIGURATION.md) · [Bahasa Indonesia](../id/CONFIGURATION.md) · [Italiano](../it/CONFIGURATION.md) · [日本語](../ja/CONFIGURATION.md) · 한국어 · [Nederlands](../nl/CONFIGURATION.md) · [Polski](../pl/CONFIGURATION.md) · [Português](../pt/CONFIGURATION.md) · [Русский](../ru/CONFIGURATION.md) · [Svenska](../sv/CONFIGURATION.md) · [ไทย](../th/CONFIGURATION.md) · [Türkçe](../tr/CONFIGURATION.md) · [Українська](../uk/CONFIGURATION.md) · [Tiếng Việt](../vi/CONFIGURATION.md) · [中文](../zh/CONFIGURATION.md)

---

# 설정

설정은 `/data/adb/vddropbear/config` 에 있습니다(설치 시 `module/common/config.default` 에서 생성됩니다). **WebUI** 가 이 파일을 대신 편집해 주며, 직접 손으로 편집할 수도 있습니다. 셸로 읽어들이므로 `KEY=value` 형식을 쓰고 `=` 앞뒤에 공백을 두지 말고, 공백이나 `;` 가 들어 있는 값은 따옴표로 감싸십시오. 설정은 시크릿이 아니며 기기 암호화 저장소에 있습니다. 시크릿(호스트 키, 승인된 키, 비밀번호 해시)은 시크릿 저장소에 있고 여기에는 결코 두지 않습니다.

변경은 데몬을 재시작해서 적용합니다(WebUI의 **저장 후 다시 시작** 버튼이 이것을 합니다). 실제로 시작된 마지막 설정은 `config.good` 에 보관됩니다. 새 설정으로 시작할 수 없으면 포트, 바인드, 수신 윈도우, 호스트 키 종류, `START_IN_BFU` 가 거기에서 복원됩니다. 이 값들은 새 값보다 범위가 넓을 수 있으므로, 그때 로그인이나 포워딩 권한은 두 설정이 모두 허용하는 경우에만 켜진 채로 남습니다.

## 일반

| 키 | 기본값 | 의미 |
|-----|---------|---------|
| `ENABLED` | `1` | 데몬의 실행을 허용합니다. `0` 은 모든 시작(부팅, Action, WebUI)을 차단하며, 적용하면 실행 중인 데몬과 그 세션을 멈춥니다. |
| `START_IN_BFU` | `0` | `0`: 첫 잠금 해제 후(AFU)에만 시작, 시크릿은 자격 증명 암호화(CE) 저장소에 남습니다. `1`: 첫 잠금 해제 전(BFU)에도 시작, 시크릿이 기기 암호화(DE) 저장소에 있어 잠금 해제 전에 읽을 수 있습니다. WebUI에서 바꾸면 시크릿도 옮겨지지만, 직접 편집하면 옮겨지지 않습니다. |
| `PORT` | `2222` | 기본 수신 포트(`LISTEN_ADDRESSES` 에서 바인드별 포트로 덮어쓸 수 있습니다). |

## 수신 / 바인드(조합 가능)

어떤 조합이든 허용되며, 선택한 바인드는 병합됩니다. 모두 비우면 VD Dropbear는 모든 인터페이스가 아니라 루프백에 바인드합니다.

| 키 | 기본값 | 의미 |
|-----|---------|---------|
| `LISTEN_LOOPBACK` | `1` | `127.0.0.1` / `::1` 에서 수신합니다. 이것만 켜면 다른 컴퓨터는 연결할 수 없지만, 기기의 모든 앱은 여전히 연결할 수 있습니다. |
| `LISTEN_ALL` | `0` | 모든 인터페이스(`0.0.0.0` / `::`)에서 수신하며 기기를 노출합니다. |
| `LISTEN_IPV4` | `1` | IPv4 바인드를 포함합니다. |
| `LISTEN_IPV6` | `1` | IPv6 바인드를 포함합니다. |
| `LISTEN_ADDRESSES` | `""` | 추가의 구체적 바인드, 쉼표로 구분: `addr`(`PORT` 사용) 또는 `addr:port`, IPv4 또는 IPv6. |

부팅 시 아직 없는 주소(예: Wi-Fi가 아직 연결 중)는, 데몬이 시작하려고 그 주소를 기다리고 있었든 이미 다른 주소에서 실행 중이었든, 주소가 나타나는 즉시 데몬이 스스로 바인딩합니다. 수동으로 시작한 뒤에는 수신 대기하지 못한 주소가 상태에 표시됩니다. 주소가 생기면 데몬을 재시작하십시오. IPv4 주소만 확인합니다. 데몬이 다른 주소에서 실행 중인 동안에는 없는 IPv6 주소가 표시되지도, 다시 시도되지도 않습니다.

> **USB를 통한 SSH (wifi 없이, ADB 없이).** 휴대폰의 **USB 테더링**을 켜고 그 USB 주소(`ip addr` 로 확인하십시오. 최신 Android 버전에서는 바뀝니다)를 `LISTEN_ALL`을 끈 채 `LISTEN_ADDRESSES`에 추가하십시오. 그러면 데몬은 케이블로만 접근할 수 있으며, 큰 전송에서는 보통 무선보다 빠르고 안정적입니다.
> 주소는 데몬이 시작될 때 바인드되므로, 먼저 테더링을 켠 다음 **저장 후 다시 시작** 버튼을 누르십시오.

## 식별자

| 키 | 기본값 | 의미 |
|-----|---------|---------|
| `HIDE_IDENT` | `1` | `IDENT_STRING` 이 유효하면 그것을 사용합니다. 그 밖의 모든 경우 배너는 중립적(`SSH-2.0-ssh`)이며, `0` 이어도 버전을 드러내지 않습니다. |
| `IDENT_STRING` | `""` | 사용자 지정 식별자: `SSH-2.0-` 뒤에 이름을 붙이며, 64자 미만이고 공백이나 추가 `-` 는 쓸 수 없습니다. 비어 있거나 유효하지 않으면 중립적인 기본값을 사용합니다. |

## 인증

로그인은 인증한 계정으로 실행됩니다: 기본은 **root**이며, 권한이 낮은 계정(`shell`)일 수도 있습니다. 키가 기본이며 root로만 로그인하고, `shell` 에는 비밀번호가 필요합니다. 비밀번호는 선택 사항입니다.

| 키 | 기본값 | 의미 |
|-----|---------|---------|
| `PUBKEY_AUTH` | `1` | 공개 키 로그인을 허용합니다(시크릿 저장소의 승인된 키를 읽습니다). |
| `PASSWORD_AUTH` | `0` | 비밀번호 로그인을 허용합니다. 꺼져 있으면 데몬은 비밀번호 인증을 끈 채로 시작됩니다. |
| `MAX_AUTH_TRIES` | `3` | 연결당 허용되는 실패 횟수. `0`, 빈 값 또는 잘못된 값은 `3` 을 뜻합니다. |

## 세션 / 환경

| 키 | 기본값 | 의미 |
|-----|---------|---------|
| `LOGIN_SHELL` | `""` | 로그인 셸(절대 경로). 비우면 계정 기본값을 사용합니다. |
| `HOME_DIR` | `/data/adb` | 세션의 `HOME` 및 시작 디렉터리(절대 경로). 비우면 root의 홈(`/`)을 사용합니다. 기본 디렉터리에는 root만 들어갈 수 있습니다. |
| `PASS_ENV` | `1` | 세션이 데몬의 플랫폼 환경 변수(`BOOTCLASSPATH` 등)를 상속합니다. SSH로 실행되어 Android 프레임워크(`am`, `content`, `pm`)를 호출하는 root-ops 도구에 필요합니다. |
| `EXTRA_ENV` | `""` | 추가 환경 변수, `'K=V;K2=V2'` (`PASS_ENV` 켜짐 필요). `NAME=value` 형식이 아닌 항목은 건너뜁니다. `DROPBEAR_` 로 시작하는 이름은 무시됩니다. |
| `IDLE_TIMEOUT` | `0` | N초 유휴 후 연결을 끊습니다. `0` 은 비활성화. |
| `KEEPALIVE` | `0` | N초마다 keepalive를 보냅니다. `0` 은 비활성화. |
| `RECEIVE_WINDOW` | `""` | Dropbear 수신 윈도우 크기. 비우면 기본값을 사용합니다. |

## 포워딩(기본적으로 꺼짐)

| 키 | 기본값 | 의미 |
|-----|---------|---------|
| `ALLOW_LOCAL_FORWARD` | `0` | 로컬(`-L`) 포트 포워딩을 허용합니다. |
| `ALLOW_REMOTE_FORWARD` | `0` | 원격(`-R`) 포트 포워딩을 허용합니다. |
| `GATEWAY_PORTS` | `0` | 포워딩된 원격 포트가 모든 인터페이스에 바인드되도록 합니다(`ALLOW_REMOTE_FORWARD` 필요). |

## 호스트 키

| 키 | 기본값 | 의미 |
|-----|---------|---------|
| `HOSTKEY_TYPE` | `ed25519` | 호스트 키 종류: `ed25519` 또는 `ecdsa`. 첫 시작 시 시크릿 저장소에 생성됩니다. |

> **RSA는 호스트 키 종류에서 제거되었습니다**: 구형 `ssh-rsa`(SHA-1) 서명은 안전하지 않으며, `ed25519`와 `ECDSA`는 현대적이고 훨씬 더 강력하며 빠릅니다.

> **v1.17 이전 버전이 만든 `ecdsa` 호스트 키**는 키 생성 방식에 결함이 있던 Dropbear에서 나온 것입니다
> (CVE-2026-146431). 시크릿 저장소에서 `hostkey_ecdsa` 를 삭제하고 재시작하면 새 키가 만들어집니다.

## 시크릿 저장소

여기서 설정하지 않습니다. `START_IN_BFU` 에서 결정됩니다:

- **AFU(기본):** `/data/misc_ce/0/vddropbear/secret`: 자격 증명 암호화이며, 기기를 잠금 해제한 뒤에만 사용할 수 있습니다.
- **BFU:** `/data/adb/vddropbear/secret`: 기기 암호화이며, 첫 잠금 해제 전에 읽을 수 있습니다.

여기에는 호스트 키, `authorized_keys`, `passwd` 해시 파일이 들어갑니다. 비밀번호 해시 형식은 [BUILDING.md](BUILDING.md) 를 참고하십시오.

## 업데이터

**업데이트** 탭은 자체 설정을 `/data/adb/vddropbear/vdlu/config` 에 보관합니다:

| 키 | 기본값 | 의미 |
|-----|---------|---------|
| `auto_on_webui_open` | `1` | WebUI가 열릴 때 업데이트를 확인하고 설치합니다. |
| `auto_on_reboot` | `1` | 부팅할 때마다 같은 작업을 합니다. 데몬이 비활성화되어 있어도 실행됩니다. `0`이어도 이미 재부팅을 기다리는 업데이트는 완료됩니다. |
| `silent_update` | `0` | 재부팅 바를 표시하지 않습니다. |
| `boot_retry_interval` | `30` | 부팅 시 네트워크가 없거나, `net_policy`가 허용하는 네트워크가 없거나, 연결이 끊길 때 시도 사이의 간격(초). 네트워크가 유지되는 동안 요청이 실패할 때마다 대기 시간이 두 배로 늘어나며, 최대 15분입니다. |
| `boot_retry_minutes` | `1440` | 계속 시도하는 시간(분). `0` 은 재시도를 비활성화합니다. |
| `net_policy` | `any` | 다운로드에 허용되는 네트워크: `any`, `wifi` 또는 `mobile`. 새 버전이 있는지 보는 작은 확인은 어떤 네트워크에서나 실행됩니다. |
| `source` | 공개 피드 | 서명된 피드를 읽어 오는 위치. |
| `channel` | `stable` | 피드의 릴리스 채널. `stable` 만 있습니다. |
| `profile` | `hardened` | 서명이 필수이고 다운그레이드가 차단됩니다. 그대로 두십시오. |

업데이터는 자신의 파일(모듈의 `vdlu/` 폴더)을 결코 바꾸지 않습니다. 새 엔진이나 서명 키는 `.zip` 을 설치해야만 들어옵니다.
새 데몬 바이너리는 데몬을 다음에 재시작할 때 적용됩니다.

두 `auto_` 키를 모두 `0` 으로 설정하면 버튼을 누르지 않는 한 모듈은 네트워크 요청을 하지 않습니다.

## 인터페이스 환경설정

WebUI의 언어, 테마, 인터페이스 배율은 이 구성의 일부가 **아닙니다**. 이들은 개인적인 표시 설정으로, WebUI가 기기에 보관하고 **설정** 탭의 **인터페이스** 에서 선택하며, 데몬이나 설정 파일에는 영향을 주지 않습니다. [사용자 가이드](USER-GUIDE.md)를 참고하십시오.

<!-- doc-footer -->

---

> _이 문서는 Claude (Anthropic)로 생성되었으며 VD171이 유지 관리합니다. 수정 및 개선을 환영합니다. [CONTRIBUTING.md](CONTRIBUTING.md)를 참조하세요._

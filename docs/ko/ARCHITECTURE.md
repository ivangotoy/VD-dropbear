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

> **Languages:** [English](../ARCHITECTURE.md) · [العربية](../ar/ARCHITECTURE.md) · [Čeština](../cs/ARCHITECTURE.md) · [Deutsch](../de/ARCHITECTURE.md) · [Español](../es/ARCHITECTURE.md) · [فارسی](../fa/ARCHITECTURE.md) · [Français](../fr/ARCHITECTURE.md) · [हिन्दी](../hi/ARCHITECTURE.md) · [Bahasa Indonesia](../id/ARCHITECTURE.md) · [Italiano](../it/ARCHITECTURE.md) · [日本語](../ja/ARCHITECTURE.md) · 한국어 · [Nederlands](../nl/ARCHITECTURE.md) · [Polski](../pl/ARCHITECTURE.md) · [Português](../pt/ARCHITECTURE.md) · [Русский](../ru/ARCHITECTURE.md) · [Svenska](../sv/ARCHITECTURE.md) · [ไทย](../th/ARCHITECTURE.md) · [Türkçe](../tr/ARCHITECTURE.md) · [Українська](../uk/ARCHITECTURE.md) · [Tiếng Việt](../vi/ARCHITECTURE.md) · [中文](../zh/ARCHITECTURE.md)

---

# 아키텍처

VD Dropbear는 정확히 하나의 Dropbear SSH 데몬을 실행하는 KernelSU / APatch / Magisk 모듈이며, 동작은 전적으로 설정으로 제어됩니다. SSH 서버에 관해 특정 기기에 하드코딩된 것은 없으며, 고유한 요소는 모두 런타임 설정이거나 시크릿입니다.

## 구성 요소

- `module/common/vddropbear.sh`: 핵심 라이브러리: 설정 읽기(안전한 내장 기본값 포함), 시크릿 저장소 확인, 호스트 키 보장, Dropbear 인자 벡터 구성, 그리고 단일 데몬 인스턴스 관리(start / stop / status / restart).
- `module/service.sh`: 부팅 진입점. BFU/AFU 시작 정책을 따르며, AFU 모드에서는 부팅을 멈추지 않고 자격 증명 암호화 저장소의 잠금 해제를 기다립니다.
- `module/action.sh`: 매니저의 **Action** 버튼: 데몬을 시작하거나, 이미 실행 중이면 상태를 알려 줍니다. stdin을 전혀 읽지 않고 데몬을 자신의 세션으로 분리하므로 매니저가 멈추지 않습니다.
- `module/common/vddb-webui.sh` + `module/webroot/index.html`: WebUI 백엔드와 페이지.
- `patches/`: 빌드 시점에 upstream Dropbear에 적용되는, 작고 감사 가능한 패치.
- `scripts/build.sh`, `scripts/build-bundles.sh`: 빌드. `.github/workflows/release.yml`: 바이너리를 다시 빌드하고, 커밋된 바이너리와 일치함을 증명하고, 트리를 zip으로 묶어 릴리스를 게시하는 수동 실행 워크플로. 이것은 upstream의 릴리스입니다. 이 포크의 릴리스는 `.forgejo/module-ci.sh`와 `.forgejo/module-ci.conf`로 만들어지며, GitHub 워크플로는 여기서 실행되지 않습니다.

## 데몬 수명 주기(단일 인스턴스)

`vddb_start` 는 설정을 읽고, 호스트 키의 존재를 보장하고, 실행 중인 리스너가 있으면 멈춘 뒤 데몬 하나를 띄우고 준비될 때까지 기다립니다. 열려 있는 세션은 모두 같은 프로세스 이름을 가진 리스너의 fork이므로, 리스너는 pid 파일로 식별합니다. 재시작은 리스너만 교체하고 열려 있는 세션은 유지되지만, `vddb_stop_all`(WebUI의 **중지** 또는 `ENABLED=0`)은 세션도 닫습니다. 한 번도 시작된 적 없는 설정이 실패하면, 마지막으로 동작한 설정(`config.good`)의 실행 설정으로 다시 시작합니다. 부팅, Action, WebUI 모두 마찬가지입니다. 바이너리는 `vddropbear` 로 배포되므로 그 프로세스 이름이 `pgrep -x` 와 정확히 일치합니다(Android `mksh` 에는 `exec -a` 가 없습니다). `setsid` 로 실행되어 호출자의 프로세스 그룹에서 분리됩니다: 이것이 매니저의 Action이 멈추지 않게 하는 핵심입니다.

`setsid` 는 cgroups 를 한 번도 다루지 않았고, 그 틈은 실제 회귀였습니다. Action 버튼과 WebUI는 매니저 앱 안에서 돌기 때문에, 둘 중 어느 쪽에서 시작된 데몬이든 앱의 freezer cgroup(`/apps/uid_<uid>/pid_<pid>`)을 물려받았습니다. Android의 `CachedAppOptimizer` 는 앱을 캐시하는 순간 그 cgroup을 얼리고, 데몬은 리스닝 소켓을 여전히 쥔 채 함께 얼어붙습니다. 백로그가 커널에 있기 때문에 TCP 연결은 계속 완료되지만 아무도 `accept()` 를 호출하지 않으므로, 클라이언트는 "Connection established ... Local version string" 에서 멈추고 양쪽 모두 오류가 나지 않으며, `/proc/<pid>/wchan` 은 `do_select` 대신 `do_freezer_trap` 을 보여 줍니다. 이제 `vddb_escape_freezer` 는 fork 전에 생성하는 셸을 루트 cgroup(freezer가 절대 건드리지 않는)으로 옮겨, 데몬이 이 탈출을 물려받게 합니다. 부팅 시에는 no-op이며(이미 `/` 에 있음) freezer가 없는 플랫폼에서도 그렇습니다. 생성을 다시 맨 `setsid` 로 "단순화" 하지 마십시오.

부팅 시의 시작이 실패하거나 `LISTEN_ADDRESSES` 의 주소 하나가 바인딩되지 않은 채 남으면, 모든 주소가 바인딩되거나 누군가 데몬을 중지할 때까지 백그라운드에서 점점 더 긴 간격으로 다시 시도됩니다. IPv6 주소는 확인하지 않습니다. 시작과 중지는 절대 겹치지 않습니다. 하나의 잠금이 부팅 재시도, Action 버튼, WebUI를 차례로 세웁니다. 데몬 로그는 1 MiB를 넘으면 가장 최근 부분만 남도록 잘립니다.

## 시크릿 저장소(CE 대 DE, BFU 대 AFU)

설정은 시크릿이 아니며 기기 암호화 저장소(`/data/adb/vddropbear`)에 있어 부팅 시 읽을 수 있습니다. 시크릿(호스트 키, `authorized_keys`, 비밀번호 해시)은 기본적으로 **자격 증명 암호화(credential-encrypted)** 저장소(`/data/misc_ce/0/vddropbear`)에 있으며, 이는 사용자가 인증한 뒤에야 잠금이 풀립니다. `START_IN_BFU` 를 켜면 시크릿이 기기 암호화 저장소로 옮겨져 데몬이 첫 잠금 해제 전에 실행될 수 있지만, 그 대가로 시크릿을 더 이른 시점에 읽을 수 있게 됩니다. WebUI가 이 설정을 바꿀 때는 시크릿을 새 저장소로 옮기고 이전 사본을 제거합니다.

## 패치 세트

SSH 서버는 upstream Dropbear 그대로이며, 우리의 변경은 검토 가능한 몇 개의 패치뿐입니다([patches/README.md](../../patches/README.md) 참고):

- 중립적이고 런타임에 설정 가능한 식별 배너;
- 환경 변수로 설정한 경로에서 읽는 `authorized_keys`(그래서 키가 시크릿 저장소에 있게 됨);
- Android에 없는 시스템 `crypt()`/shadow 대신 PBKDF2 해시 파일에 대해 수행하는 비밀번호 인증([BUILDING.md](BUILDING.md) 참고);
- `HOME_DIR` 와 `LOGIN_SHELL` 이 실제로 적용되도록 하는 세션 홈과 로그인 셸 패치(bionic에는 `/etc/passwd` 가 없어, 이것이 없으면 root의 홈과 셸이 고정되어 있었습니다);
- `/etc/shells`가 없는 Android에서 `/system/bin/sh`를 로그인 셸로 허용;
- `authorized_keys`의 `command="..."` 안에 있는 이스케이프된 `\"`가 더 이상 옵션 목록을 끝내지 않음;
- `/data/adb` 에 들어갈 수 없는 root가 아닌 세션에 번들 도구 폴더를 열린 디스크립터로 넘겨주는 패치.

## WebUI

매니저 WebUI(KernelSU / APatch / WebUI-X) 안의 정적 페이지입니다. `ksu.exec` 브리지를 통해 `module/common/vddb-webui.sh` 를 구동합니다: 상태, start/stop/restart, 설정 읽기/쓰기, 키와 비밀번호 계정 관리. 데이터는 base64로 인코딩되거나 셸용으로 따옴표 처리되어 브리지를 건너므로 셸이 그것을 해석하지 않습니다. 비밀번호 해시는 브라우저에서 WebCrypto로 계산되므로 평문 비밀번호가 페이지를 떠나지 않습니다.

<!-- doc-footer -->

---

> _이 문서는 Claude (Anthropic)로 생성되었으며 VD171이 유지 관리합니다. 수정 및 개선을 환영합니다. [CONTRIBUTING.md](CONTRIBUTING.md)를 참조하세요._

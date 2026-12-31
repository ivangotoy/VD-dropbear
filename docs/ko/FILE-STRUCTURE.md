<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   File structure.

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

> **Languages:** [English](../FILE-STRUCTURE.md) · [العربية](../ar/FILE-STRUCTURE.md) · [Čeština](../cs/FILE-STRUCTURE.md) · [Deutsch](../de/FILE-STRUCTURE.md) · [Español](../es/FILE-STRUCTURE.md) · [فارسی](../fa/FILE-STRUCTURE.md) · [Français](../fr/FILE-STRUCTURE.md) · [हिन्दी](../hi/FILE-STRUCTURE.md) · [Bahasa Indonesia](../id/FILE-STRUCTURE.md) · [Italiano](../it/FILE-STRUCTURE.md) · [日本語](../ja/FILE-STRUCTURE.md) · 한국어 · [Nederlands](../nl/FILE-STRUCTURE.md) · [Polski](../pl/FILE-STRUCTURE.md) · [Português](../pt/FILE-STRUCTURE.md) · [Русский](../ru/FILE-STRUCTURE.md) · [Svenska](../sv/FILE-STRUCTURE.md) · [ไทย](../th/FILE-STRUCTURE.md) · [Türkçe](../tr/FILE-STRUCTURE.md) · [Українська](../uk/FILE-STRUCTURE.md) · [Tiếng Việt](../vi/FILE-STRUCTURE.md) · [中文](../zh/FILE-STRUCTURE.md)

---

# 파일 구조

## 저장소 내

```
VD-dropbear/
├── module/                # 설치 가능한 모듈
│   ├── module.prop        # id, 이름, 버전
│   ├── service.sh         # 부팅 진입점 (BFU/AFU 시작 정책)
│   ├── action.sh          # 매니저의 Action 버튼: 데몬을 시작하거나 상태를 알림
│   ├── customize.sh       # 설치 시점 설정
│   ├── uninstall.sh       # 제거 시 데몬 중지
│   ├── sepolicy.rule      # SELinux 규칙 (필요한 것 없음, 문서화됨)
│   ├── update.json        # 매니저의 업데이트 확인용 버전 정보
│   ├── common/
│   │   ├── vddropbear.sh  # 핵심 라이브러리 (설정, 시크릿 저장소, 데몬, argv)
│   │   ├── vddb-webui.sh  # WebUI 백엔드 (페이지가 호출하는 명령)
│   │   └── config.default # 기본 제공 설정 (문서화됨)
│   ├── webroot/
│   │   ├── index.html     # WebUI
│   │   ├── scripts.js     # 페이지 로직
│   │   ├── styles.css     # 페이지 스타일
│   │   ├── lang/          # 인터페이스 문자열, 언어별 파일 하나
│   │   ├── vdlu-i18n/     # 업데이트 패널 문자열, 언어별 파일 하나
│   │   └── assets/        # 로고
│   ├── bin/<abi>/         # 커밋된 SSH 바이너리 (재현 가능함을 증명하기 위해 CI가 다시 빌드함)
│   ├── vdlu/              # 업데이터 엔진, 검증기, 신뢰할 수 있는 키
│   ├── licenses/          # 함께 제공되는 바이너리의 라이선스
│   ├── .vd/               # zip을 플래시할 때 실행되는 무결성 검사
│   └── META-INF/          # Magisk/KSU 설치 프로그램 스텁
├── patches/               # upstream Dropbear 대비 감사 가능한 패치 + localoptions.h
├── scripts/
│   ├── build.sh           # 모든 ABI용 데몬 빌드
│   ├── build-bundles.sh   # 모든 ABI용 sftp-server, scp, rsync 빌드
│   ├── preflight.sh       # 릴리스 전에 통과해야 하는 검사
│   └── repack-baseline.sh # 업데이터 매니페스트 묶기 및 서명
├── tools/
│   ├── webui-test.py      # WebUI 브라우저 테스트
│   ├── rollback-test.sh   # 설정 롤백 및 부팅 시 재시도 테스트
│   └── screenshots/       # WebUI 스크린샷 생성기
├── docs/                  # 문서 (이 폴더) + 언어별 하위 디렉터리
├── .forgejo/              # this fork's release (module-ci.sh, module-ci.conf), VDLU tools and feed
├── tests/run.sh           # this fork's test suite (POSIX sh)
├── .github/scripts/       # CI가 사용하는 검사와 생성기
├── .github/workflows/     # ci.yml (lint+preflight), release.yml (dispatch -> publish), reproducible-binaries.yml, refresh-release-notes.yml, wiki-sync.yml
└── UPSTREAM_VERSION       # 고정된 upstream Dropbear 태그
```

## 런타임(기기 위, 저장소 아님)

```
/data/adb/vddropbear/
├── config              # 사용자(또는 WebUI)가 편집하는 라이브 설정
├── config.good         # 마지막으로 시작된 설정
├── config.failed       # 마지막으로 거부된 설정, 따로 보관됨
├── bin/                # 이 ABI용으로 함께 제공되는 도구의 복사본(시작할 때마다 확인)
├── state/daemon.log    # 데몬 로그
├── vdlu/               # 업데이터 설정과 상태
└── secret/             # 시크릿, START_IN_BFU=1일 때만 (기기 암호화)

/data/misc_ce/0/vddropbear/
└── secret/             # 기본 시크릿 (자격 증명 암호화, AFU 전용)
    ├── hostkey_<type>  # 호스트 키
    ├── authorized_keys # 공개 키
    └── passwd          # 비밀번호 해시 (PBKDF2)
```

런타임 설정과 시크릿은 제거해도 의도적으로 유지되므로, 재설치해도 설정과 키가 그대로 남습니다. 지우려면 그 디렉터리들을 직접 삭제하십시오. 데몬 로그와 업데이터의 작업 파일(다운로드, 롤백용 복사본)은 삭제됩니다. 업데이터 자체의 설정은 남습니다. `bin/` 의 도구 복사본도 삭제됩니다.

<!-- doc-footer -->

---

> _이 문서는 Claude (Anthropic)로 생성되었으며 VD171이 유지 관리합니다. 수정 및 개선을 환영합니다. [CONTRIBUTING.md](CONTRIBUTING.md)를 참조하세요._

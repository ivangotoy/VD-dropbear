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

> **Languages:** [English](../../CONTRIBUTING.md) · [العربية](../ar/CONTRIBUTING.md) · [Čeština](../cs/CONTRIBUTING.md) · [Deutsch](../de/CONTRIBUTING.md) · [Español](../es/CONTRIBUTING.md) · [فارسی](../fa/CONTRIBUTING.md) · [Français](../fr/CONTRIBUTING.md) · [हिन्दी](../hi/CONTRIBUTING.md) · [Bahasa Indonesia](../id/CONTRIBUTING.md) · [Italiano](../it/CONTRIBUTING.md) · [日本語](../ja/CONTRIBUTING.md) · 한국어 · [Nederlands](../nl/CONTRIBUTING.md) · [Polski](../pl/CONTRIBUTING.md) · [Português](../pt/CONTRIBUTING.md) · [Русский](../ru/CONTRIBUTING.md) · [Svenska](../sv/CONTRIBUTING.md) · [ไทย](../th/CONTRIBUTING.md) · [Türkçe](../tr/CONTRIBUTING.md) · [Українська](../uk/CONTRIBUTING.md) · [Tiếng Việt](../vi/CONTRIBUTING.md) · [中文](../zh/CONTRIBUTING.md)

---

# VD Dropbear에 기여하기

관심을 가져 주셔서 감사합니다. 이것은 root를 넘겨주는, 작고 보안에 민감한 프로젝트입니다. 그래서 변경은 그 점을 염두에 두고 검토됩니다.

## 저장소 구성

```
module/     설치 가능한 KernelSU / APatch / Magisk 모듈 (스크립트, WebUI, 설정, 설치 프로그램)
patches/    upstream Dropbear 위에 적용되는 패치 세트 (SSH 서버에 대한 유일한 변경)
build/      스크립트가 빌드를 위해 upstream 소스를 푸는 곳 (커밋되지 않음)
scripts/    빌드 및 유지 관리 도우미
tools/      테스트 및 개발자 도구
.github/    CI 워크플로와 이슈/PR 템플릿
docs/       문서 (위키에 미러링됨)
```

## 빌드

바이너리는 **upstream [mkj/dropbear](https://github.com/mkj/dropbear)** 에 `patches/` 의 패치를 더해 빌드하며, `module/bin/` 아래에 커밋되고 CI는 `module/bin/PROVENANCE.json` 과 대조해 확인만 합니다. 로컬에서 빌드하려면 Android NDK가 필요합니다:

```sh
scripts/build.sh            # 추적 중인 upstream을 가져와 패치를 적용하고 네 가지 ABI를 모두 빌드
```

패치 세트는 의도적으로 최소한이며 감사 가능하게 유지됩니다: 중립적/설정 가능한 신원 문자열, `authorized_keys` 와 비밀번호 파일의 설정 기반 경로, 세션 홈과 로그인 셸 패치, `/system/bin/sh`를 로그인 셸로 허용하는 패치, 그리고 `authorized_keys` 옵션 목록 안의 이스케이프된 따옴표 패치입니다. 새 패치는 작게, 문서화하여, PR에서 정당화해 주십시오.

## 풀 리퀘스트

- PR 하나에 논리적 변경 하나, 동기와 보안 영향을 설명하십시오.
- 기존 셸 스타일에 맞추십시오(POSIX `sh` / Android `mksh`, bashism 금지).
- 모든 파일에 SPDX 줄이 포함된 프로젝트 배너가 있습니다. 그대로 유지하고 새 파일에도 복사하십시오.
- WebUI나 시작 로직을 변경했다면 `python3 tools/webui-test.py` 와 `sh tools/rollback-test.sh` 를 실행하고, 고친 내용에 대한 케이스를 추가하십시오.
- 실제로 사용자에게 보이는 변경은 [`CHANGELOG.md`](../../CHANGELOG.md) 의 `[Unreleased]` 아래에 갱신하십시오.
- PR을 제출함으로써, 귀하의 기여를 프로젝트의 [Apache-2.0](../../LICENSE) 라이선스로 제공하는 데 동의하게 됩니다.

## 번역

README와 문서는 여러 언어로 유지됩니다(`README.<lang>.md`). 영어가 기준이며 번역은 그것을 따릅니다. 번역을 개선하거나 언어를 추가할 때는 구조와 섹션 앵커를 영어판과 동일하게 유지하십시오.

## 버그 및 보안 문제 신고

버그와 기능 요청에는 issue 템플릿을 사용하십시오. 기기를 위험에 빠뜨릴 수 있는 것은 [`SECURITY.md`](SECURITY.md) 를 따라, 공개 issue를 여는 대신 비공개로 신고하십시오.

<!-- doc-footer -->

---

> _이 문서는 Claude (Anthropic)로 생성되었으며 VD171이 유지 관리합니다. 수정 및 개선을 환영합니다. [CONTRIBUTING.md](CONTRIBUTING.md)를 참조하세요._

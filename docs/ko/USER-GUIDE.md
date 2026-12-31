<!--
  ======================================================================
   VD Dropbear  ::  standalone, configurable rooted SSH daemon
   A private SSH server for KernelSU/APatch/Magisk. No invasive ADB exposure.
   User guide.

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

> **Languages:** [English](../USER-GUIDE.md) · [العربية](../ar/USER-GUIDE.md) · [Čeština](../cs/USER-GUIDE.md) · [Deutsch](../de/USER-GUIDE.md) · [Español](../es/USER-GUIDE.md) · [فارسی](../fa/USER-GUIDE.md) · [Français](../fr/USER-GUIDE.md) · [हिन्दी](../hi/USER-GUIDE.md) · [Bahasa Indonesia](../id/USER-GUIDE.md) · [Italiano](../it/USER-GUIDE.md) · [日本語](../ja/USER-GUIDE.md) · 한국어 · [Nederlands](../nl/USER-GUIDE.md) · [Polski](../pl/USER-GUIDE.md) · [Português](../pt/USER-GUIDE.md) · [Русский](../ru/USER-GUIDE.md) · [Svenska](../sv/USER-GUIDE.md) · [ไทย](../th/USER-GUIDE.md) · [Türkçe](../tr/USER-GUIDE.md) · [Українська](../uk/USER-GUIDE.md) · [Tiếng Việt](../vi/USER-GUIDE.md) · [中文](../zh/USER-GUIDE.md)

---

# 사용자 가이드

VD Dropbear는 루팅된 기기에 비공개 SSH 서버를 제공합니다. 이 가이드는 설치부터, 파일 전송과 첫 잠금 해제 전(BFU) 모드를 포함해, 동작하는 연결까지 안내합니다.

> **로그인은 기본적으로 완전한 root 셸입니다.** 비밀번호보다 키를 우선하고, 신뢰하는 네트워크에만 바인드하며, 이유 없이 포트를 개방된 인터넷에 노출하지 마십시오.

## 1. 설치

**KernelSU**, **APatch** 또는 **Magisk** 매니저에서 모듈 zip을 플래시하고(또는 셸에서 `ksud module install` / `apd module install` 로) 재부팅합니다. 매니저는 그때 모듈을 활성화합니다. 그런 다음 모듈의 **WebUI** 를 엽니다. Magisk에는 자체 WebUI가 없습니다. KsuWebUIStandalone이나 WebUI X처럼 모듈 WebUI를 띄워 주는 앱으로 페이지를 여십시오.

## 2. 키 추가(권장)

WebUI의 **승인된 키** 에서 공개 키(`ssh-ed25519 AAAA... you@host`)를 붙여넣고 **키 추가** 를 누릅니다. 키가 기본이자 가장 안전한 진입 방법입니다.

아직 키가 없다면, 컴퓨터에서 키를 생성하려면:

```sh
ssh-keygen -t ed25519 -C "you@host"
cat ~/.ssh/id_ed25519.pub     # 이것을 WebUI에 붙여넣기
```

## 3. 또는 비밀번호 설정

비밀번호 로그인은 기본적으로 꺼져 있습니다(로그인은 기본적으로 root이므로 키가 권장됩니다). 켜려면 설정에서 **비밀번호 로그인** 을 켜고, 이어서 **비밀번호 계정** 에서 로그인 사용자의 비밀번호를 설정합니다. 해시는 브라우저에서 PBKDF2로 계산되며, 비밀번호 자체는 페이지를 떠나지 않습니다.

## 4. 포트와 수신 위치 선택

**설정** 에서 **포트** 를 설정하고 바인드를 선택합니다. 기본적으로 VD Dropbear는 **loopback** 에서만 수신하며, 다른 컴퓨터는 여기에 접근할 수 없습니다. LAN이나 VPN에서 쓰려면 그 네트워크에서의 기기 주소를 **추가 바인딩** 에 추가하십시오. 노출을 이해하지 못한다면 **모든 인터페이스에서 수신 대기** 는 피하십시오.

적용하려면 **저장 후 다시 시작** 버튼을 누르십시오. 열려 있는 SSH 세션은 재시작해도 유지됩니다. 새 포트나 주소로 데몬을 시작할 수 없으면 마지막으로 동작했던 포트와 주소에서 다시 수신하며, 비밀번호와 포워딩 옵션은 이전 것과 새 것 중 더 엄격한 쪽이 적용되고, WebUI가 이를 알려 줍니다.

## 5. 연결

```sh
ssh -p 2222 root@<device-ip>
sftp -P 2222 root@<device-ip>
scp -P 2222 file root@<device-ip>:/sdcard/
rsync -e 'ssh -p 2222' -av ./dir/ root@<device-ip>:/sdcard/dir/
```

`sftp-server`, `scp`, `rsync` 가 함께 제공되므로 SFTP, `sshfs`, GUI 클라이언트, 백업이 모두 같은 연결로 동작합니다.

### USB로 연결하기 (wifi 없이, ADB 없이)

네트워크를 전혀 거치지 않고 더 빠르고 안정적으로 전송하려면 **USB 테더링**을 사용해 USB 케이블로 데몬에 접속하십시오. ADB나 USB 디버깅은 필요 없습니다:

1. 케이블을 연결한 뒤 휴대폰에서 **USB 테더링**을 켭니다 (설정 -> 네트워크 -> 핫스팟 및 테더링).
2. 휴대폰이 USB 전용의 작은 네트워크에 들어갑니다. 주소는 `ip addr`로 확인합니다. 이전 Android 버전은 항상
   `192.168.42.129`를 쓰고, 최신 버전은 매번 다른 주소를 고릅니다.
3. 테더링을 켜 둔 채 위의 4단계에서 그 주소를 **추가 바인딩**(`LISTEN_ADDRESSES`)에 추가하고 **모든 인터페이스**는 꺼 두면, 데몬이 케이블로만 응답합니다.

그런 다음 무선 주소 대신 USB 주소로 접속하십시오:

```sh
ssh -p 2222 root@192.168.42.129
scp -P 2222 file root@192.168.42.129:/sdcard/
```

`192.168.42.129`를 기기에 표시되는 주소로 바꾸십시오.


## 6. 첫 잠금 해제 전(BFU)

기본적으로 데몬은 기기를 한 번 잠금 해제한 **뒤**(AFU)에만 시작합니다. 시크릿이 자격 증명 암호화 저장소에 있기 때문입니다. 이 보호에는 잠금 화면의 PIN, 패턴 또는 비밀번호가 필요합니다. 첫 잠금 해제 **전** 에 SSH가 필요하다면(예를 들어 재부팅 후 기기를 원격으로 잠금 해제하기 위해) **첫 잠금 해제 전에 시작 (BFU)** 를 켜십시오. 그러면 WebUI가 키, 비밀번호, 호스트 키를 기기 암호화 저장소로 옮기며, 이 저장소는 잠금 해제 전에 읽을 수 있습니다: 의도적이고 문서화된 트레이드오프입니다. 끄면 다시 되돌려 놓습니다. README의 [보안 모델](../../README.ko.md#보안-모델) 을 참고하십시오.

## 7. 데몬 제어

- **WebUI:** **시작**, **다시 시작**(열려 있는 세션 유지), **중지**(세션도 닫음), 그리고 실시간 상태(실행 여부, PID, 포트, 모드, 호스트 키 지문).
- **매니저 Action 버튼:** 데몬을 시작하거나, 이미 실행 중이면 상태를 알려 줍니다.
- 부팅 시 자동으로도 시작됩니다(비활성화하지 않는 한).

## 8. 인터페이스 개인화

**설정** 맨 위에 있는 **인터페이스** 섹션은 데몬을 건드리지 않고 WebUI를 당신에게 맞춥니다:

- **언어.** 22개 언어 중에서 고르십시오. 레이아웃은 오른쪽에서 왼쪽 표기(아랍어, 페르시아어)를 자동으로 따릅니다.
- **테마.** **시스템**(기기를 따름), **어두움**, **밝음** 사이를 전환합니다.
- **인터페이스 배율.** 화면에 맞게 인터페이스 전체를 더 크게 또는 더 작게 만듭니다.

모든 선택은 기기에 저장되어 다음에 WebUI를 열 때 적용됩니다. 이 가운데 어떤 것도 SSH 데몬의 동작을 바꾸지 않습니다.

## 9. 업데이트

모듈은 서명된 피드에서 스스로 업데이트하며, 이 기능은 **기본적으로 켜져 있습니다**: 부팅 시와 WebUI를 열 때 확인하고 설치합니다. **업데이트** 탭에는 두 스위치, 수동 확인, 네트워크 정책(모두, Wi-Fi 전용, 모바일 전용), 조용한 모드가 있습니다. 모든 키는 [설정](CONFIGURATION.md)을 참고하십시오.

## 문제 해결

- **시작되지 않음.** `/data/adb/vddropbear/state/daemon.log` 를 확인하십시오. **활성화** 가 켜져 있고 호스트 키가 생성될 수 있었는지 확인하십시오. 수신할 주소가 부팅 시 아직 없으면, 주소가 하나 나타나는 즉시 스스로 시작합니다.
- **키 거부됨.** 공개 키 줄이 클라이언트가 제시하는 것과 정확히 같은지, 그리고 사용자명이 `root` 인지 확인하십시오: 키 로그인은 root에서만 동작합니다.
- **다른 기기에서 연결할 수 없음.** 아마 아직 루프백에만 바인드되어 있을 것입니다. 기기의 주소를 **추가 바인딩** 에 추가하고 **저장 후 다시 시작** 버튼을 누르십시오.
- **SFTP/scp는 실패하지만 셸은 동작함.** 파일 전송 도구는 Android 9 이상용으로 빌드됩니다. `shell` 과 `system` 에서도 동작합니다: 이런 세션은 `/` 에서 시작하며 전체 경로를 사용합니다. WebUI 상태에 감지된 ABI가 표시됩니다.

<!-- doc-footer -->

---

> _이 문서는 Claude (Anthropic)로 생성되었으며 VD171이 유지 관리합니다. 수정 및 개선을 환영합니다. [CONTRIBUTING.md](CONTRIBUTING.md)를 참조하세요._

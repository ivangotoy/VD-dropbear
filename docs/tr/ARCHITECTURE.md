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

> **Languages:** [English](../ARCHITECTURE.md) · [العربية](../ar/ARCHITECTURE.md) · [Čeština](../cs/ARCHITECTURE.md) · [Deutsch](../de/ARCHITECTURE.md) · [Español](../es/ARCHITECTURE.md) · [فارسی](../fa/ARCHITECTURE.md) · [Français](../fr/ARCHITECTURE.md) · [हिन्दी](../hi/ARCHITECTURE.md) · [Bahasa Indonesia](../id/ARCHITECTURE.md) · [Italiano](../it/ARCHITECTURE.md) · [日本語](../ja/ARCHITECTURE.md) · [한국어](../ko/ARCHITECTURE.md) · [Nederlands](../nl/ARCHITECTURE.md) · [Polski](../pl/ARCHITECTURE.md) · [Português](../pt/ARCHITECTURE.md) · [Русский](../ru/ARCHITECTURE.md) · [Svenska](../sv/ARCHITECTURE.md) · [ไทย](../th/ARCHITECTURE.md) · Türkçe · [Українська](../uk/ARCHITECTURE.md) · [Tiếng Việt](../vi/ARCHITECTURE.md) · [中文](../zh/ARCHITECTURE.md)

---

# Mimari

VD Dropbear, tamamen yapılandırmayla yönetilen, tam olarak bir Dropbear SSH daemon'u çalıştıran bir
KernelSU / APatch / Magisk modülüdür. SSH sunucusuyla ilgili hiçbir şey tek bir cihaza sabit
kodlanmamıştır, özgül olan her şey çalışma zamanı yapılandırması veya bir sırdır.

## Parçalar

- `module/common/vddropbear.sh`: çekirdek kitaplık: yapılandırmayı yükler (güvenli yerleşik
  varsayılanlarla), sır deposunu çözümler, bir host key'in var olmasını sağlar, Dropbear argüman
  vektörünü oluşturur ve tek bir daemon örneğini yönetir (başlat / durdur / durum / yeniden başlat).
- `module/service.sh`: önyükleme giriş noktası. BFU/AFU başlatma politikasına uyar, AFU modunda, önyüklemeyi
  tıkamadan kimlik bilgisi şifrelemeli deponun kilidinin açılmasını bekler.
- `module/action.sh`: yöneticinin **Action** düğmesi: daemon'u başlatır ya da zaten çalışıyorsa durumunu bildirir. Asla stdin okumaz
  ve daemon'u kendi oturumuna ayırır, böylece yönetici takılmaz.
- `module/common/vddb-webui.sh` + `module/webroot/index.html`: WebUI arka ucu ve sayfası.
- `patches/`: derleme sırasında upstream Dropbear'a uygulanan küçük, denetlenebilir yamalar.
- `scripts/build.sh`, `scripts/build-bundles.sh`: derleme. `.github/workflows/release.yml`: ikili dosyaları yeniden derleyen, commit edilenlerle eşleştiğini kanıtlayan, ağacı zip'leyen ve sürümü yayımlayan, elle tetiklenen bir dispatch. Bu, upstream'in sürümüdür; bu fork'un sürümleri `.forgejo/module-ci.sh` ve `.forgejo/module-ci.conf` ile çıkar, GitHub iş akışları burada çalışmaz.

## Daemon yaşam döngüsü (tek örnek)

`vddb_start` yapılandırmayı yükler, bir host key'in var olduğundan emin olur, çalışan dinleyiciyi durdurur,
tek bir daemon başlatır ve ayağa kalkmasını bekler. Açık her oturum, dinleyicinin aynı işlem adını taşıyan bir
fork'udur, bu yüzden dinleyici pid dosyasıyla tanınır. Yeniden başlatma yalnızca dinleyiciyi değiştirir ve açık
oturumlar sürer, `vddb_stop_all` ise (WebUI'deki **Durdur** ya da `ENABLED=0`) onları da kapatır.
Hiç başlamamış ve başarısız olan bir yapılandırma, çalışan son yapılandırmanın başlatma ayarlarıyla (`config.good`) yeniden
başlatılır, bu, önyüklemede, Action'da ve WebUI'de aynıdır. İkili dosya `vddropbear` olarak gönderilir, böylece işlem adı
`pgrep -x` ile tam olarak eşleşir (Android'in `mksh` kabuğunda `exec -a` yoktur). `setsid` ile
başlatılır, böylece çağıranın işlem grubundan ayrılır: yöneticinin Action'ının bloke olmasını
engelleyen şey budur.

`setsid` cgroups'u hiçbir zaman kapsamadı ve bu boşluk gerçek bir gerilemeydi: Action düğmesi ve WebUI
yönetici uygulamasının içinde çalışır, bu yüzden ikisinden herhangi biriyle başlatılan bir daemon,
uygulamanın freezer cgroup'unu (`/apps/uid_<uid>/pid_<pid>`) devralıyordu. Android'in
`CachedAppOptimizer`'ı uygulamayı önbelleğe alır almaz o cgroup'u dondurur ve daemon da hâlâ dinleyen
soketini tutarken onunla birlikte donar. TCP bağlantıları kurulmaya devam eder çünkü backlog
çekirdekte yaşar, ama hiçbir şey `accept()` çağırmaz, dolayısıyla istemciler iki tarafta da hata
olmadan "Connection established ... Local version string" noktasında asılı kalır ve `/proc/<pid>/wchan`,
`do_select` yerine `do_freezer_trap` gösterir. `vddb_escape_freezer` artık fork'tan önce başlatan
kabuğu kök cgroup'una (freezer'ın asla dokunmadığı) taşır, böylece daemon bu çıkışı devralır.
Önyüklemede bir no-op'tur (zaten `/` üzerindedir) ve freezer olmayan platformlarda da öyledir,
başlatmayı tekrar çıplak bir `setsid`'e "sadeleştirmeyin".

Önyüklemede başarısız olan ya da `LISTEN_ADDRESSES` içindeki bir adresi bağlanmamış bırakan bir başlatma, her adres bağlanana veya biri daemon'u durdurana kadar arka planda giderek seyrekleşen aralıklarla yeniden denenir. IPv6 adresleri denetlenmez. Başlatmalar ve durdurmalar asla çakışmaz: tek bir kilit, önyükleme yeniden denemesini, Action düğmesini ve WebUI'yi sıraya koyar. Daemon günlüğü 1 MiB'ı aştığında en yeni bölümüne kısaltılır.

## Sır deposu (CE'ye karşı DE, BFU'ya karşı AFU)

Ayarlar sır değildir ve önyüklemede okunabilen cihaz şifrelemeli depoda (`/data/adb/vddropbear`)
bulunur. Sırlar (host key, `authorized_keys`, parola özetleri) varsayılan olarak yalnızca kullanıcı
kimlik doğruladıktan sonra kilidi açılan **kimlik bilgisi şifrelemeli** depoda
(`/data/misc_ce/0/vddropbear`) bulunur. `START_IN_BFU`'yu açmak, daemon'un ilk kilit açılışından önce
çalışabilmesi için sırları cihaz şifrelemeli depoya taşır, bunun bedeli, o sırların daha erken
okunabilir olmasıdır. Ayarı WebUI değiştirdiğinde sırları yeni depoya taşır ve eski kopyayı siler.

## Yama kümesi

SSH sunucusu upstream Dropbear olarak kalır, değişikliklerimiz birkaç incelenebilir yamadır (bkz.
[patches/README.md](../../patches/README.md)):

- nötr, çalışma zamanında yapılandırılabilir bir kimlik başlığı;
- ortamda ayarlanan bir yoldan okunan `authorized_keys` (böylece anahtarlar sır deposunda bulunur);
- Android'de bulunmayan sistem `crypt()`/shadow'u yerine bir PBKDF2 özet dosyasına karşı parola
  kimlik doğrulaması (bkz. [BUILDING.md](BUILDING.md));
- `HOME_DIR` ve `LOGIN_SHELL`'in etkili olması için bir oturum ev dizini ve oturum açma kabuğu yaması
  (bionic'te `/etc/passwd` yoktur, bu yüzden o olmadan root'un ev dizini ve kabuğu sabitti);
- `/etc/shells` bulunmayan Android'de `/system/bin/sh`'nin oturum açma kabuğu olarak kabul edilmesi;
- `authorized_keys` içindeki `command="..."` değerinde kaçışlı `\"` artık seçenek listesini bitirmez;
- paketle gelen araçların klasörünün, root olmayan ve `/data/adb` içine giremeyen bir oturuma açık tanımlayıcı olarak verilmesi.

## WebUI

Yöneticinin WebUI'sinde (KernelSU / APatch / WebUI-X) statik bir sayfa. `ksu.exec` köprüsü aracılığıyla
`module/common/vddb-webui.sh`'yi çalıştırır: durum, başlat/durdur/yeniden başlat, yapılandırma
okuma/yazma ve anahtarların ve parola hesaplarının yönetimi. Veriler köprüyü base64 kodlanmış
ya da kabuk tırnakları içinde geçer, böylece kabuk onu asla yorumlamaz, parola özetleri tarayıcıda WebCrypto ile hesaplanır,
böylece açık metin parola asla sayfadan çıkmaz.

<!-- doc-footer -->

---

> _Bu belgeler Claude (Anthropic) ile oluşturulmuş olup VD171 tarafından yürütülmektedir. Düzeltmeler ve iyileştirmeler memnuniyetle karşılanır, bkz. [CONTRIBUTING.md](CONTRIBUTING.md)._

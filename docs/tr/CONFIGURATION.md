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

> **Languages:** [English](../CONFIGURATION.md) · [العربية](../ar/CONFIGURATION.md) · [Čeština](../cs/CONFIGURATION.md) · [Deutsch](../de/CONFIGURATION.md) · [Español](../es/CONFIGURATION.md) · [فارسی](../fa/CONFIGURATION.md) · [Français](../fr/CONFIGURATION.md) · [हिन्दी](../hi/CONFIGURATION.md) · [Bahasa Indonesia](../id/CONFIGURATION.md) · [Italiano](../it/CONFIGURATION.md) · [日本語](../ja/CONFIGURATION.md) · [한국어](../ko/CONFIGURATION.md) · [Nederlands](../nl/CONFIGURATION.md) · [Polski](../pl/CONFIGURATION.md) · [Português](../pt/CONFIGURATION.md) · [Русский](../ru/CONFIGURATION.md) · [Svenska](../sv/CONFIGURATION.md) · [ไทย](../th/CONFIGURATION.md) · Türkçe · [Українська](../uk/CONFIGURATION.md) · [Tiếng Việt](../vi/CONFIGURATION.md) · [中文](../zh/CONFIGURATION.md)

---

# Yapılandırma

Ayarlar `/data/adb/vddropbear/config` içinde bulunur (kurulumda `module/common/config.default`
dosyasından oluşturulur). **WebUI** bu dosyayı sizin için düzenler, elle de düzenleyebilirsiniz. Kabuk
olarak source edilir, bu yüzden `=` çevresinde boşluk olmadan `KEY=value` kullanın ve boşluk ya da `;` içeren
bir değeri tırnak içine alın. Ayarlar sır
değildir ve cihaz şifrelemeli depoda bulunur, sırlar (host key'ler, yetkili anahtarlar, parola özetleri) sır deposunda bulunur, asla burada değil.

Değişiklikleri daemon'u yeniden başlatarak uygulayın (WebUI'deki **Kaydet ve yeniden başlat** düğmesi bunu yapar). Gerçekten başlayan son
yapılandırma `config.good` içinde tutulur: yenisi başlayamazsa bağlantı noktası, bağlamalar, alım penceresi, host key türü ve
`START_IN_BFU` oradan geri gelir. Bunlar yenilerinden daha geniş olabilir,
bu yüzden bir oturum açma ya da yönlendirme izni o durumda yalnızca iki yapılandırma da izin veriyorsa açık kalır.

## Genel

| Anahtar | Varsayılan | Anlam |
|-----|---------|---------|
| `ENABLED` | `1` | Daemon'un çalışmasına izin verir. `0` her başlatmayı (önyükleme, Action, WebUI) engeller ve uygulandığında çalışan daemon'u ve oturumlarını durdurur. |
| `START_IN_BFU` | `0` | `0`: yalnızca ilk kilit açılışından sonra başlat (AFU), sırlar kimlik bilgisi şifrelemeli (CE) depoda kalır. `1`: ilk kilit açılışından önce de başlat (BFU), sırlar kilit açılmadan önce okunabilen cihaz şifrelemeli (DE) depoda bulunur. WebUI'de değiştirmek sırları taşır, elle düzenlemek taşımaz. |
| `PORT` | `2222` | Varsayılan dinleme bağlantı noktası (bağlama başına bağlantı noktaları bunu `LISTEN_ADDRESSES` içinde geçersiz kılabilir). |

## Dinleme / bağlamalar (birleştirilebilir)

Herhangi bir kombinasyona izin verilir, seçilen bağlamalar birleştirilir. Her şeyi temizlerseniz, VD
Dropbear her arayüz yerine loopback'e bağlanır.

| Anahtar | Varsayılan | Anlam |
|-----|---------|---------|
| `LISTEN_LOOPBACK` | `1` | `127.0.0.1` / `::1` üzerinde dinle. Yalnızca bu açıkken başka hiçbir makine bağlanamaz, ama cihazdaki her uygulama bağlanabilir. |
| `LISTEN_ALL` | `0` | Her arayüzde dinle (`0.0.0.0` / `::`), cihazı açığa çıkarır. |
| `LISTEN_IPV4` | `1` | IPv4 bağlamalarını dahil et. |
| `LISTEN_IPV6` | `1` | IPv6 bağlamalarını dahil et. |
| `LISTEN_ADDRESSES` | `""` | Ek belirli bağlamalar, virgülle ayrılmış: `addr` (`PORT` kullanır) veya `addr:port`, IPv4 ya da IPv6. |

Önyüklemede henüz var olmayan bir adresi (örneğin Wi-Fi hâlâ bağlanıyorsa), daemon başlamak için onu bekliyor olsa da diğer adreslerinde zaten çalışıyor olsa da, adres ortaya çıkar çıkmaz kendisi bağlar. Elle başlatmadan sonra durum, dinleyemediği adresleri gösterir: adresler var olduğunda daemon'u yeniden başlatın. Yalnızca IPv4 adresleri denetlenir: daemon başka bir adreste çalıştığı sürece eksik bir IPv6 adresi ne gösterilir ne de yeniden denenir.

> **USB üzerinden SSH (wifi yok, ADB yok).** Telefonda **USB bağlantı paylaşımı**'nı açın ve USB adresini (`ip addr` ile görün, yeni Android sürümleri onu değiştirir) `LISTEN_ALL` kapalıyken `LISTEN_ADDRESSES`'e ekleyin. Daemon'a o zaman yalnızca kablo üzerinden ulaşılır, bu büyük aktarımlarda genelde kablosuzdan daha hızlı ve kararlıdır. Adres, daemon başlarken bağlanır, bu yüzden önce bağlantı paylaşımını açın, sonra **Kaydet ve yeniden başlat** düğmesine basın.

## Kimlik

| Anahtar | Varsayılan | Anlam |
|-----|---------|---------|
| `HIDE_IDENT` | `1` | Geçerliyse `IDENT_STRING` değerini kullan. Diğer her durumda başlık nötrdür (`SSH-2.0-ssh`), `0` sürümü asla açığa çıkarmaz. |
| `IDENT_STRING` | `""` | Özel bir kimlik: `SSH-2.0-` ve bir ad, 64 karakterden kısa, boşluksuz ve başka `-` olmadan. Boş ya da geçersizse nötr varsayılan kullanılır. |

## Kimlik doğrulama

Oturum açma, kimlik doğruladığınız hesap olarak çalışır: varsayılan olarak **root** veya daha düşük ayrıcalıklı bir hesap (`shell`). Anahtarlar varsayılandır ve yalnızca root olarak oturum açar, `shell` parola gerektirir. Parolalar isteğe bağlıdır.

| Anahtar | Varsayılan | Anlam |
|-----|---------|---------|
| `PUBKEY_AUTH` | `1` | Açık anahtarla oturum açmaya izin ver (sır deposundaki yetkili anahtarları okur). |
| `PASSWORD_AUTH` | `0` | Parolayla oturum açmaya izin ver. Kapalıyken daemon, parola kimlik doğrulaması devre dışı olarak başlatılır. |
| `MAX_AUTH_TRIES` | `3` | Bağlantı başına izin verilen başarısız deneme sayısı. `0`, boş ya da geçersiz değer `3` anlamına gelir. |

## Oturum / ortam

| Anahtar | Varsayılan | Anlam |
|-----|---------|---------|
| `LOGIN_SHELL` | `""` | Oturum açma kabuğu (mutlak yol). Boş bırakılırsa hesabın varsayılanı kullanılır. |
| `HOME_DIR` | `/data/adb` | Oturumun `HOME` değeri ve başlangıç dizini (mutlak yol). Boş bırakılırsa root'un ev dizini (`/`) kullanılır. Varsayılan dizine yalnızca root girebilir. |
| `PASS_ENV` | `1` | Daemon'un platform ortamını (`BOOTCLASSPATH` vb.) oturum açma oturumlarına geçirir. SSH üzerinden çalıştırılan ve Android çerçevesine (`am`, `content`, `pm`) komut gönderen root işlem araçları için gereklidir. |
| `EXTRA_ENV` | `""` | Ek ortam, `'K=V;K2=V2'` (`PASS_ENV` açık olmalı). `NAME=value` biçiminde olmayan bir girdi atlanır. `DROPBEAR_` ile başlayan adlar yok sayılır. |
| `IDLE_TIMEOUT` | `0` | N saniye boşta kaldıktan sonra bağlantıyı kes. `0` devre dışı bırakır. |
| `KEEPALIVE` | `0` | Her N saniyede bir keepalive gönder. `0` devre dışı bırakır. |
| `RECEIVE_WINDOW` | `""` | Dropbear alım penceresi boyutu. Boş bırakılırsa varsayılan kullanılır. |

## Yönlendirme (varsayılan olarak kapalı)

| Anahtar | Varsayılan | Anlam |
|-----|---------|---------|
| `ALLOW_LOCAL_FORWARD` | `0` | Yerel (`-L`) bağlantı noktası yönlendirmesine izin ver. |
| `ALLOW_REMOTE_FORWARD` | `0` | Uzak (`-R`) bağlantı noktası yönlendirmesine izin ver. |
| `GATEWAY_PORTS` | `0` | Yönlendirilen uzak bağlantı noktalarının tüm arayüzlere bağlanmasına izin ver (`ALLOW_REMOTE_FORWARD` gerektirir). |

## Host key

| Anahtar | Varsayılan | Anlam |
|-----|---------|---------|
| `HOSTKEY_TYPE` | `ed25519` | Host key türü: `ed25519` veya `ecdsa`. İlk başlatmada sır deposunda oluşturulur. |

> **RSA, host key türü olarak kaldırıldı**: eski `ssh-rsa` (SHA-1) imzaları güvensizdir, `ed25519` ve `ECDSA` ise moderndir, çok daha güçlü ve hızlıdır.

> **v1.17'den önceki bir sürümün oluşturduğu `ecdsa` host key'i**, bu anahtarları üretme biçiminde kusur olan bir Dropbear'dan
> gelir (CVE-2026-146431). Yenisini almak için `hostkey_ecdsa` dosyasını sır deposundan silin ve daemon'u yeniden başlatın.

## Sır deposu

Burada yapılandırılmaz, `START_IN_BFU`'dan çözümlenir:

- **AFU (varsayılan):** `/data/misc_ce/0/vddropbear/secret`: kimlik bilgisi şifrelemeli, yalnızca cihazın
  kilidini açtıktan sonra kullanılabilir.
- **BFU:** `/data/adb/vddropbear/secret`: cihaz şifrelemeli, ilk kilit açılışından önce okunabilir.

Host key'i, `authorized_keys`'i ve `passwd` özet dosyasını barındırır. Parola özeti biçimi için bkz.
[BUILDING.md](BUILDING.md).

## Güncelleyici

**Güncellemeler** sekmesi kendi ayarlarını `/data/adb/vddropbear/vdlu/config` içinde tutar:

| Anahtar | Varsayılan | Anlam |
|-----|---------|---------|
| `auto_on_webui_open` | `1` | WebUI açıldığında güncellemeleri denetle ve kur. |
| `auto_on_reboot` | `1` | Aynısını her önyüklemede yap, daemon devre dışıyken bile. `0` iken, zaten yeniden başlatma bekleyen bir güncelleme yine de tamamlanır. |
| `silent_update` | `0` | Yeniden başlatma çubuğunu gösterme. |
| `boot_retry_interval` | `30` | Açılışta ağ yokken, `net_policy` ayarının izin verdiği bir ağ yokken veya bağlantı koptuğunda denemeler arasındaki saniye sayısı. Ağ var olduğu sürece her başarısız istekten sonra bekleme süresi iki katına çıkar, en fazla 15 dakika. |
| `boot_retry_minutes` | `1440` | Denemeye ne kadar devam edileceği. `0` yeniden denemeyi kapatır. |
| `net_policy` | `any` | İndirmeler için izin verilen ağ: `any`, `wifi` ya da `mobile`. Yeni sürüm için yapılan küçük denetim her ağda çalışır. |
| `source` | genel besleme | İmzalı beslemenin okunduğu yer. |
| `channel` | `stable` | Beslemenin sürüm kanalı. Yalnızca `stable` vardır. |
| `profile` | `hardened` | İmza zorunludur ve sürüm düşürmeler engellenir. Olduğu gibi bırakın. |

Güncelleyici kendi dosyalarını (modülün `vdlu/` klasörü) asla değiştirmez: yeni bir motor veya imzalama anahtarı yalnızca `.zip` kurularak gelir.
Yeni bir daemon ikili dosyası, daemon'un bir sonraki yeniden başlatılmasında etkili olur.

İki `auto_` anahtarını da `0` yaparsanız modül, siz bir düğmeye basmadıkça hiçbir ağ isteği yapmaz.

## Arayüz tercihleri

WebUI'nin dili, teması ve arayüz ölçeği bu yapılandırmanın parçası **değildir**. Bunlar kişisel
görüntüleme ayarlarıdır, WebUI tarafından cihazda tutulur ve **Ayarlar** sekmesindeki **Arayüz** bölümünde seçilir, daemon veya
yapılandırma dosyası üzerinde hiçbir etkisi yoktur. Bkz. [kullanıcı kılavuzu](USER-GUIDE.md).

<!-- doc-footer -->

---

> _Bu belgeler Claude (Anthropic) ile oluşturulmuş olup VD171 tarafından yürütülmektedir. Düzeltmeler ve iyileştirmeler memnuniyetle karşılanır, bkz. [CONTRIBUTING.md](CONTRIBUTING.md)._

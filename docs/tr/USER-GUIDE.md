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

> **Languages:** [English](../USER-GUIDE.md) · [العربية](../ar/USER-GUIDE.md) · [Čeština](../cs/USER-GUIDE.md) · [Deutsch](../de/USER-GUIDE.md) · [Español](../es/USER-GUIDE.md) · [فارسی](../fa/USER-GUIDE.md) · [Français](../fr/USER-GUIDE.md) · [हिन्दी](../hi/USER-GUIDE.md) · [Bahasa Indonesia](../id/USER-GUIDE.md) · [Italiano](../it/USER-GUIDE.md) · [日本語](../ja/USER-GUIDE.md) · [한국어](../ko/USER-GUIDE.md) · [Nederlands](../nl/USER-GUIDE.md) · [Polski](../pl/USER-GUIDE.md) · [Português](../pt/USER-GUIDE.md) · [Русский](../ru/USER-GUIDE.md) · [Svenska](../sv/USER-GUIDE.md) · [ไทย](../th/USER-GUIDE.md) · Türkçe · [Українська](../uk/USER-GUIDE.md) · [Tiếng Việt](../vi/USER-GUIDE.md) · [中文](../zh/USER-GUIDE.md)

---

# Kullanıcı kılavuzu

VD Dropbear, root'lu cihazınıza özel bir SSH sunucusu verir. Bu kılavuz, dosya aktarımı ve ilk kilit
açılışı öncesi (BFU) modu dahil olmak üzere sizi kurulumdan çalışan bir bağlantıya götürür.

> **Oturum açma varsayılan olarak tam bir root kabuğu verir.** Parolalar yerine anahtarları tercih edin,
> yalnızca güvendiğiniz ağlara bağlayın ve bağlantı noktasını bir neden olmadan asla açık internete
> açmayın.

## 1. Kur

Modül zip'ini **KernelSU**, **APatch** veya **Magisk** yöneticisinde flash'layın (veya bir kabuktan
`ksud module install` / `apd module install` ile) ve cihazı yeniden başlatın, yönetici modülü ancak o zaman etkinleştirir. Sonra
modülün **WebUI**'sini açın. Magisk'in kendi WebUI'si yoktur: sayfayı KsuWebUIStandalone veya WebUI X gibi,
modül WebUI'lerini gösteren bir uygulamayla açın.

## 2. Bir anahtar ekle (önerilir)

WebUI'de, **Yetkili anahtarlar** altında, açık anahtarınızı (`ssh-ed25519 AAAA... you@host`) yapıştırın ve
**Anahtar ekle** düğmesine basın. Anahtarlar varsayılandır ve en güvenli giriş yoludur.

Yoksa, bilgisayarınızda bir anahtar oluşturmak için:

```sh
ssh-keygen -t ed25519 -C "you@host"
cat ~/.ssh/id_ed25519.pub     # bunu WebUI'ye yapıştırın
```

## 3. Ya da bir parola belirle

Parolayla oturum açma varsayılan olarak kapalıdır (oturum açma varsayılan olarak root'tur, bu yüzden anahtarlar
tercih edilir). Etkinleştirmek için ayarlarda **Parolayla oturum açma** seçeneğini açın, sonra **Parolalı hesaplar**
altında oturum açma kullanıcısı için bir parola belirleyin. Özet, tarayıcınızda PBKDF2 ile hesaplanır,
parolanın kendisi asla sayfadan çıkmaz.

## 4. Bir bağlantı noktası ve nerede dinleneceğini seç

**Ayarlar** sekmesinde **Port**'u ayarlayın ve bağlamaları seçin. Varsayılan olarak VD Dropbear yalnızca
**loopback** üzerinde dinler, buna başka hiçbir makine erişemez. LAN'ınız veya bir VPN için cihazın o ağdaki
adresini **Ek bağlamalar** alanına ekleyin. Maruziyeti anlamadıkça **Tüm arayüzlerde dinle** seçeneğinden kaçının.

Uygulamak için **Kaydet ve yeniden başlat** düğmesine basın. Açık SSH oturumları yeniden başlatmada kapanmaz. Daemon yeni bağlantı noktası
veya adreslerle başlayamazsa, eski ve yeni parola ve yönlendirme seçeneklerinden daha sıkı olanlarla, çalışan son adresleri dinlemeye
geri döner ve WebUI bunu bildirir.

## 5. Bağlan

```sh
ssh -p 2222 root@<device-ip>
sftp -P 2222 root@<device-ip>
scp -P 2222 file root@<device-ip>:/sdcard/
rsync -e 'ssh -p 2222' -av ./dir/ root@<device-ip>:/sdcard/dir/
```

`sftp-server`, `scp` ve `rsync` paket içinde gelir, böylece SFTP, `sshfs`, GUI istemcileri ve
yedeklemeler aynı bağlantı üzerinden çalışır.

### USB ile bağlanma (wifi yok, ADB yok)

Hiç ağ olmadan daha hızlı ve kararlı aktarımlar için daemon'a USB kablosuyla **USB bağlantı paylaşımı (tethering)** üzerinden ulaşın, ADB veya USB hata ayıklama olmadan:

1. Kabloyu takın, ardından telefonda **USB bağlantı paylaşımı**'nı açın (Ayarlar -> Ağ -> Erişim noktası ve bağlantı paylaşımı).
2. Telefon yalnızca USB'den oluşan küçük bir ağa katılır. Adresini `ip addr` ile bulun: eski Android sürümleri her zaman
   `192.168.42.129` kullanır, yeniler her seferinde başka bir adres seçer.
3. Bağlantı paylaşımı hâlâ açıkken, yukarıdaki 4. adımda bu adresi **Ek bağlamalar** (`LISTEN_ADDRESSES`) alanına ekleyin ve **tüm arayüzler**'i kapalı bırakın, böylece daemon yalnızca kablo üzerinden yanıt verir.

Sonra kablosuz adres yerine USB adresine bağlanın:

```sh
ssh -p 2222 root@192.168.42.129
scp -P 2222 file root@192.168.42.129:/sdcard/
```

`192.168.42.129` yerine cihazınızın gösterdiği adresi yazın.


## 6. İlk kilit açılışından önce (BFU)

Varsayılan olarak daemon, sırları kimlik bilgisi şifrelemeli depoda bulunduğu için yalnızca cihazın kilidini
bir kez açtıktan **sonra** başlar (AFU). Bu koruma, kilit ekranında bir PIN, desen veya parola gerektirir. İlk kilit açılışından **önce** SSH'ye ihtiyacınız varsa
(örneğin bir yeniden başlatmadan sonra bir cihazın kilidini uzaktan açmak için) **İlk kilit açılışından önce başlat (BFU)**
seçeneğini açın. WebUI o zaman anahtarları, parolaları ve host key'i kilit açılmadan önce okunabilen
cihaz şifrelemeli depoya taşır: bilinçli, belgelenmiş bir ödünleşme. Kapatmak onları geri taşır. README'deki [Güvenlik modeli](../../README.tr.md#güvenlik-modeli) bölümüne bakın.

## 7. Daemon'u denetleme

- **WebUI:** **Başlat**, **Yeniden başlat** (açık oturumlar sürer), **Durdur** (onları da kapatır) ve canlı durum (çalışıyor, PID, port, mod, host key parmak izi).
- **Yönetici Action düğmesi:** daemon'u başlatır ya da zaten çalışıyorsa durumunu bildirir.
- Ayrıca önyüklemede otomatik olarak başlar (siz devre dışı bırakmadıkça).

## 8. Arayüzü kişiselleştir

**Ayarlar** sekmesinin en üstündeki **Arayüz** bölümü, daemon'a dokunmadan WebUI'yi size göre uyarlar:

- **Dil.** 22 dil arasından seçin. Düzen, sağdan sola yazımları (Arapça, Farsça) otomatik olarak takip
  eder.
- **Tema.** **Sistem** (cihazı takip eder), **Koyu** ve **Açık** arasında geçiş yapın.
- **Arayüz ölçeği.** Ekranınıza uyması için tüm arayüzü büyütün veya küçültün.

Her seçim cihazda saklanır ve WebUI'yi bir sonraki açışınızda uygulanır. Bunların hiçbiri SSH
daemon'unun nasıl çalıştığını değiştirmez.

## 9. Güncellemeler

Modül kendini imzalı bir beslemeden günceller ve bu **varsayılan olarak açıktır**: önyüklemede ve WebUI'yi açtığınızda
denetler ve kurar. **Güncellemeler** sekmesinde iki anahtar, elle denetim, bir ağ politikası (herhangi biri,
yalnızca Wi-Fi, yalnızca mobil) ve bir sessiz mod bulunur. Tüm anahtarlar için bkz.
[Yapılandırma](CONFIGURATION.md).

## Sorun giderme

- **Başlamıyor.** `/data/adb/vddropbear/state/daemon.log`'u kontrol edin. **Etkin** seçeneğinin açık
  olduğundan ve bir host key oluşturulabildiğinden emin olun. Dinlediği adresler önyüklemede henüz yoksa, biri ortaya çıkar çıkmaz kendiliğinden başlar.
- **Anahtar reddedildi.** Açık anahtar satırının istemcinizin sunduğuyla tam olarak aynı olduğunu ve
  kullanıcı adının `root` olduğunu doğrulayın: anahtarla oturum açma yalnızca root için çalışır.
- **Başka bir makineden bağlanamıyorum.** Muhtemelen hâlâ yalnızca loopback'e bağlısınız. Cihazın
  adresini **Ek bağlamalar** alanına ekleyin ve **Kaydet ve yeniden başlat** düğmesine basın.
- **SFTP/scp başarısız oluyor ama kabuk çalışıyor.** Dosya aktarım araçları Android 9 ve üzeri için derlenmiştir. `shell` ve `system` için de çalışırlar: böyle bir oturum `/` dizininde başlar ve tam yolları kullanır. WebUI durumu algılanan ABI'yi gösterir.

<!-- doc-footer -->

---

> _Bu belgeler Claude (Anthropic) ile oluşturulmuş olup VD171 tarafından yürütülmektedir. Düzeltmeler ve iyileştirmeler memnuniyetle karşılanır, bkz. [CONTRIBUTING.md](CONTRIBUTING.md)._

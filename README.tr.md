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
  <a href="https://github.com/VD171/VD-dropbear/wiki/tr-Home">Wiki</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/tr-USER-GUIDE">Kullanıcı kılavuzu</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/tr-CONFIGURATION">Yapılandırma</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/tr-ARCHITECTURE">Mimari</a> ·
  <a href="https://github.com/VD171/VD-dropbear/wiki/tr-AI-AGENTS">Yapay zeka ajanları</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="https://xdaforums.com/t/VD-Dropbear.4808524/">XDA thread</a>
</p>

> **Languages:** [English](README.md) · [العربية](README.ar.md) · [Čeština](README.cs.md) · [Deutsch](README.de.md) · [Español](README.es.md) · [فارسی](README.fa.md) · [Français](README.fr.md) · [हिन्दी](README.hi.md) · [Bahasa Indonesia](README.id.md) · [Italiano](README.it.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Nederlands](README.nl.md) · [Polski](README.pl.md) · [Português](README.pt.md) · [Русский](README.ru.md) · [Svenska](README.sv.md) · [ไทย](README.th.md) · Türkçe · [Українська](README.uk.md) · [Tiếng Việt](README.vi.md) · [中文](README.zh.md)

**KernelSU / APatch / Magisk modülü olarak paketlenmiş, bağımsız ve tamamen yapılandırılabilir bir
[Dropbear](https://matt.ucc.asn.au/dropbear/) SSH sunucusu.** Kendi başına çalışır ve başka hiçbir modüle bağlı değildir.

> ⚠️ **Bir oturum varsayılan olarak tam bir ROOT kabuğu açar.** Buna cihazın anahtarları gibi davranın:
> parolalar yerine açık anahtarları tercih edin ve bağlantı noktasını açık İnternet'ten uzak tutun.

## Ekran görüntüleri

<p align="center">
  <img src="screenshots/status.png" width="24%" alt="Status"> <img src="screenshots/settings.png" width="24%" alt="Settings"> <img src="screenshots/keys.png" width="24%" alt="Keys"> <img src="screenshots/passwords.png" width="24%" alt="Passwords">
</p>

## Neden

Android'in kendi telefonunuzda bir kabuk elde etmeye yönelik yerleşik yolu ADB'dir (USB hata
ayıklama) ve bunu açmak hem müdahaleci hem de sizi ele veren bir şeydir. `adb_enabled` ve
`development_settings_enabled`, herkesin okuyabildiği ayarlardır, herhangi bir uygulama, SDK ya da
dolandırıcılık karşıtı / RASP kütüphanesi bunları okuyabilir, bağlantı günlüğe kaydedilir ve ADB'nin
açık olduğunu ya da bir zamanlar açık olduğunu gizlemenin desteklenen bir yolu yoktur. Bu açığa çıkma,
root'suz, stok bir telefonda bile peşinizi bırakmaz: bir kabuk elde etmek için bunu ilan etmeniz gerekir.

VD Dropbear, gizliliğinizi koruyan alternatiftir. Root'lu bir cihazda size gerçek bir SSH sunucusu verir, ağ
üzerinden root kabuğu, SFTP ve rsync, `adb_enabled` izi olmadan, USB hata ayıklama bayrağı olmadan,
sürümü gizleyen bir başlıkla ve sizin denetlediğiniz kimlik bilgileriyle. Erişiminiz
size ait kalır, cihazdaki herhangi bir şeyin okuyabileceği, herkese açık "hata ayıklanıyorum"
bayrağına dönüşmez.

## Özellikler

- **Her zaman tek bir daemon.** Önyüklemede ve yöneticinin **Action** düğmesiyle başlar. Dilediğiniz an WebUI üzerinden **başlatabilir / durdurabilir / yeniden başlatabilirsiniz**, asla
  birden fazla örnek olmaz.
- **Her şey yapılandırılabilir**, WebUI üzerinden (ya da `/data/adb/vddropbear/config`):
  - bağlantı noktası ve loopback / tümü / IPv4 / IPv6 / belirli adreslere bağlama
  - **ilk kilit açmadan önce (BFU) ya da yalnızca ondan sonra (AFU) başlatma**, tek bir düğme
  - açık anahtar ve/veya parola ile kimlik doğrulama, en fazla kimlik doğrulama denemesi
  - oturum açma kabuğu, `HOME`, ek ortam değişkenleri
  - boşta kalma zaman aşımı, keepalive, alım penceresi
  - yerel / uzak bağlantı noktası yönlendirme ve ağ geçidi bağlantı noktaları (tümü varsayılan olarak **kapalı**)
  - host key türü (ed25519 / ecdsa)
- **Gizli sürüm başlığı.** SSH protokolü *bir* başlık ister, bu yüzden tümüyle kaldırılamaz, ancak
  VD Dropbear onu ne sunucuyu ne de sürümünü belirten bir başlıkla değiştirir. Anahtar değişiminden bunun bir
  Dropbear olduğu yine de anlaşılabilir, yani gizlenen yazılım değil, sürümdür.
- **Sırlar makul biçimde saklanır** (bkz. [Güvenlik modeli](#güvenlik-modeli)).
- **Kendi kimlik bilgilerinizi getirin.** Yetkili anahtarlar ve parolalı hesaplar ekleyin. Bir oturum,
  kimlik doğrulaması yaptığınız hesap olarak çalışır: varsayılan olarak **root** ya da parolayla daha düşük
  ayrıcalıklı bir Android hesabı (`shell`, `system`). Anahtarla oturum açma yalnızca root için çalışır. WebUI
  en az 12 karakterlik bir parola ister ve onu asla düz metin olarak saklamaz.
- **Dosya aktarımı ve eşitleme yerleşik olarak gelir.** Paket `sftp-server`, `scp` ve `rsync`
  içerir, böylece SFTP, sshfs, grafik arayüzlü istemciler ve yedeklemelerin hepsi aynı bağlantı
  üzerinden çalışır.
- **USB üzerinden SSH, ADB yok.** USB bağlantı paylaşımını açın ve daemon'u USB adresine bağlayın: kablo üzerinden aynı oturum, büyük aktarımlarda wifi'den daha hızlı ve kararlı.
- **Her cihaz ve emülatör.** `arm64-v8a`, `armeabi-v7a`, `x86`, `x86_64`. Daemon, Android 7.0 ve üzeri için, dosya aktarım araçları Android 9 için derlenir.
- **Yerelleştirilmiş, tema destekli WebUI.** Arayüz 22 dil konuşur (Arapça ve Farsça için sağdan sola
  yazımın farkında), **Sistem / Koyu / Açık** temaları ve ayarlanabilir bir arayüz ölçeği ile. Her
  seçim cihazda hatırlanır, hepsi **Ayarlar** sekmesindeki **Arayüz** bölümünde.

## Yapay zeka ajanları

Sürekli açık bir SSH uç noktası, telefonunuzu **otonom bir yapay zeka ajanının doğrudan
çalıştırabileceği** bir şeye dönüştürür. Bir kabuğu ya da bir SSH bağlantısını yönetebilen herhangi
bir ajan (Claude Code, aider, döngüde bir LLM bulunan bir betik, kendi otomasyonunuz) cihazda ağ
üzerinden gerçek bir root oturumu elde eder, USB kablosu olmadan ve ADB'nin kendini ele veren hata
ayıklama bayraklarının hiçbiri olmadan. Ajan, sıradan, Linux benzeri bir kabuk görür ve şunları yapabilir:

- dosyaları okuyup düzenleyebilir, ayarları değiştirebilir, modülleri, paketleri ve hizmetleri yönetebilir;
- günlükleri eleyebilir, çıktıları çekebilir ve istendiğinde tanılama ya da adli inceleme çalıştırabilir;
- `scp` / `sftp` / `rsync` üzerinden dosyaları her iki yönde taşıyıp eşitleyebilir (yedeklemeler, geçişler ya da ilk kurulum için);
- root'lu bir cihaz filosunun tamamını tek bir yerden yönetebilir, her birine kendi anahtarıyla erişilir.

Proje **yapay zeka dostu** olacak biçimde kurulduğu için (belgelenmiş bir yapılandırma dosyası,
açık bir çalışma zamanı [ortam sözleşmesi](patches/README.md), öngörülebilir yollar ve düz metin
durum bilgisi) bir ajan, tahminde bulunmadan nasıl kullanılacağını kendi keşfedebilir.

> **Varsayılan olarak root'tur, o yüzden ona root gibi davranın.** Varsayılan bir oturum root olarak
> açılır, ancak daha düşük ayrıcalıklı bir hesap (`shell`, `system`) ile de oturum açabilirsiniz
> (aşağıdaki uyarıya bakın). Bir ajana erişim verdiğinizde ona kendi kimlik bilgisini verin (kişisel
> anahtarınızı değil) ve bağlamaları güvendiğiniz ağlarla (bir VPN adresi ya da ajan cihazın kendisinde çalışıyorsa loopback, asla açık internet değil)
> sınırlayın. Erişimini sınırlamak için onu `shell` gibi daha düşük ayrıcalıklı bir hesaba yönlendirin, bu
> hesap parolayla oturum açmayı gerektirir, aksi hâlde parola ile kimlik doğrulamayı kapalı tutun. Bir anahtarı
> kaldırmak yeni oturumları engeller, WebUI'deki **Durdur** ise açık olan tüm oturumları da kapatır.

## Kurulum

Modül zip'ini KernelSU, APatch ya da Magisk yöneticisinde (ya da komut satırından
`ksud module install` / `apd module install` ile) flash'layın ve cihazı yeniden başlatın, yönetici modülü ancak o zaman etkinleştirir. Ardından
**WebUI**'sini açın, bağlantı noktasını ayarlayın ve anahtarlarınızı ekleyin. Magisk'in kendi WebUI'si yoktur: sayfayı
KsuWebUIStandalone ya da WebUI X gibi, modül WebUI'lerini gösteren bir uygulamayla açın.

## Güvenlik modeli

### Sırlar nerede durur: BFU'ya karşı AFU

`/data/adb`, **cihaz şifrelemeli (DE)** depolamadır: kullanıcı telefonun kilidini açmadan *önce*
çözülür (Before First Unlock), bu nedenle oradaki her şey kilit açılmadan okunabilir. `/data/misc_ce`
ise **kimlik bilgisi şifrelemeli (CE)** depolamadır: Android, kullanıcı kilidi açana dek onu şifreli
tutar (After First Unlock).

- **AFU modu (varsayılan, `START_IN_BFU=0`):** daemon kilidin açılmasını bekler ve host key'ini, `authorized_keys` dosyasını ve parola özetlerini CE depolamasından okur. En
  yüksek koruma, SSH yalnızca cihazın önyüklemeden bu yana en az bir kez kilidi açıldıktan sonra çalışır.
- **BFU modu (`START_IN_BFU=1`):** daemon kilit açılmadan önce başlar, böylece erkenden
  SSH ile bağlanabilirsiniz (örneğin cihazın kilidini uzaktan açmak için). Sırları o zaman DE
  depolamasında durur ve kilit açılmadan okunabilir, bu, bilinçli ve belgelenmiş bir ödünleşmedir.
  Bunu yalnızca kilit açılmadan SSH'a ihtiyacınız varsa etkinleştirin.

Modu WebUI'den değiştirmek anahtarları, parolaları ve host key'i diğer depoya taşır, böylece geride
okunabilir hiçbir şey kalmaz. Yapılandırma dosyasını elle düzenlerseniz onları kendiniz taşıyın.

CE'nin üstüne kendi şifrelememizi bilinçli olarak **eklemiyoruz**: o zaten kullanıcının kimlik
bilgisiyle şifrelidir ve başka bir şifre katmanı eklemek, bir yerde durması gereken bir anahtar
gerektirirdi (DE'de açıkta olurdu, onu kullanıcının kimlik bilgisinden türetmek de yalnızca CE'yi
yeniden uygulamak olurdu). Bu, gerçek bir koruma değil, yanlış bir güvenlik duygusu sağlardı.

### Parolalar

Parolayla oturum açma **varsayılan olarak kapalıdır**, çünkü bir oturum varsayılan olarak root'tur ve anahtarlar çok
daha güvenlidir. Bir parola belirlediğinizde WebUI en az 12 karakter ister ve yalnızca bir özet
saklar, asla düz metin değil.

## Derleme

Sunucu ikili dosyası, **upstream [mkj/dropbear](https://github.com/mkj/dropbear)**'den
küçük ve denetlenebilir bir yama kümesiyle derlenir (bkz. [`patches/`](patches/)): nötr/yapılandırılabilir
bir kimlik dizesi, `authorized_keys` ve parola dosyası için yapılandırmadan okunan yollar,
oturumun ev dizini ile oturum açma kabuğu için bir yama, Android'de oturum açma kabuğu olarak kabul edilen
`/system/bin/sh` ve `authorized_keys` içindeki `command="..."` değerinde artık seçenek listesini bitirmeyen
kaçışlı tırnak. Ayrıca: paketle gelen araçların klasörünün, root olmayan ve `/data/adb` içine giremeyen bir oturuma açık tanımlayıcı olarak verilmesi. İkili dosyalar `scripts/build.sh` ile yerelde yeniden
derlenip commit edilir; sha256 değerleri `module/bin/PROVENANCE.json` içindedir ve CI zip dosyasını oluşturmadan önce bunları denetler. Bkz. [`.github/workflows/`](.github/workflows/) ve
[`CONTRIBUTING.md`](CONTRIBUTING.md).

## Artımlı güncellemeler (VDLU)

VD Dropbear, **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate) (VDLU)** motorunu içerir (`module/vdlu/` içine gömülü): modül yalnızca değişen dosyaları çekerek kendini günceller (içerik adresli bloblar + imzalı bir `manifest.json`), tüm `.zip` dosyasını yeniden indirmek yerine. **Hardened** profili: ed25519 imzası zorunludur ve sürüm düşürmeler engellenir, tam `.zip` yedek olarak geçerli kalır.

- **Varsayılan olarak açık:** önyüklemede (arka planda, önyüklemeyi asla takmadan) ve WebUI'yi açtığınızda imzalı beslemeyi denetler ve değişenleri kurar. Her iki seçenek de **Güncellemeler** sekmesindedir.
- **LIVE** (yeniden başlatma yok): dosyalar yerinde değiştirilir. Erişilebilir bir besleme yoksa bir no-op.
- **Durum** `/data/adb/vddropbear/vdlu/`, modülün dışında: ayarlar ve indirilenler bir reflash'ı atlatır, yarım kalan güncelleme atlatmaz.
- **WebUI:** ilerleme toast'ı, iptali, ağ politikası ve sessiz modu olan bir **Güncellemeler** paneli.

## Belgeler

<!-- vd-docs -->
- **[Wiki](https://github.com/VD171/VD-dropbear/wiki/tr-Home)**: çevrimiçi göz atılabilen tüm belgeler.
- **[Kullanıcı kılavuzu](https://github.com/VD171/VD-dropbear/wiki/tr-USER-GUIDE)**: kurulum, anahtarlar, parolalar, bağlanma, dosya aktarımı, BFU/AFU.
- **[Yapılandırma](https://github.com/VD171/VD-dropbear/wiki/tr-CONFIGURATION)**: her ayar, varsayılan değerleriyle.
- **[Mimari](https://github.com/VD171/VD-dropbear/wiki/tr-ARCHITECTURE)** ve **[Dosya yapısı](https://github.com/VD171/VD-dropbear/wiki/tr-FILE-STRUCTURE)**: modülün ve daemon'un nasıl çalıştığı ve her şeyin nerede olduğu.
- **[Yapay zeka ajanları](https://github.com/VD171/VD-dropbear/wiki/tr-AI-AGENTS)**: SSH üzerinden otonom bir ajanı güvenle kullanma.
- **[Derleme](https://github.com/VD171/VD-dropbear/wiki/tr-BUILDING)**: derleme ve Android crypt()/çapraz derleme hikâyesi.
- **[Katkıda bulunma](CONTRIBUTING.md)** ve **[Güvenlik](SECURITY.md)**.
- **[Changelog](CHANGELOG.md)** ve **[Davranış kuralları](CODE_OF_CONDUCT.md)**.

Her wiki sayfası, yukarıdaki seçicideki her dile de çevrilmiştir, aynı kaynaklar [`docs/`](docs/) altında bulunur.
<!-- /vd-docs -->

## Ayrıca bkz.

- **[COPG-VD](https://github.com/VD171/COPG-VD)**: tüm cihaz çapında, uygulama başına kapsam ve WebUI ile genel cihaz parmak izi sahteleme.
- **[VDBackup](https://github.com/VD171/VD-Backup)**: root ile tam uygulama ve veri yedekleme ve geri yükleme, tamamen bir WebUI üzerinden yönetilir.
- **[VDGoogle](https://github.com/VD171/VD-Google)**: Google hizmetleriniz (RCS, Wallet, Play Integrity doğrulamaları), cihazınızda root ile okunur.
- **[VDInstaller](https://github.com/VD171/VD-Installer)**: tekli, toplu ve bölünmüş APK'lar için sorunsuz bir root yandan yükleme kurucusu, Play Protect doğrulayıcı anahtarı ve yükleme kaynağı sahteleme ile.
- **[VDInfos](https://github.com/VD171/VD-Infos)**: her öğeyi onu okuyabilen her yöntemle okuyup yan yana karşılaştıran bir cihaz yöntemi hata ayıklayıcısı.
- **[VDLiveUpdate](https://github.com/VD171/VDLiveUpdate)**: KernelSU, APatch ve Magisk modüllerine gömülü, flash'sız, artımlı bir kendi kendini güncelleme motoru.
- **[VDModules](https://github.com/VD171/VD-Modules)**: VD171'in Android ekosisteminin evi ve kataloğu.
- **[@VictorGabriel7Dev/build.prop](https://github.com/VictorGabriel7Dev/build.prop)**: Pixel `build.prop` parmak izlerinden oluşan bir veri kümesi ([@T3SL4](https://github.com/0x11DFE) fork'u).
- **[@VictorGabriel7Dev/mtproto-store](https://github.com/VictorGabriel7Dev/mtproto-store)**: Telegram'ı küçük bir Go CLI üzerinden nesne deposu olarak kullanın.

## İletişim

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

## Lisans

VD Dropbear'ın kendi kodu **Apache-2.0**'dır, bkz. [LICENSE](LICENSE). Modül ayrıca üçüncü taraf
ikili dosyalarını da paketler: [Dropbear](https://matt.ucc.asn.au/dropbear/) (MIT tarzı), OpenSSH'in
`sftp-server` ve `scp`'si (BSD) ve `rsync` (GPL-3.0), her biri kendi lisansı altındadır, rsync için
GPL'ye nasıl uyduğumuz dahil, bkz. [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md). Apache-2.0
kodumuz bundan etkilenmez (GPL ikili dosyası yalnızca bir araya getirilmiştir, bağlanmamıştır).

## Ticari markalar

VD Dropbear, bağımsız ve resmi olmayan bir projedir, herhangi bir üçüncü tarafla bağlantılı değildir
ve onlar tarafından onaylanmamıştır. "Android", Google LLC'nin ticari markasıdır. "SSH", SSH
Communications Security'nin tescilli ticari markasıdır. VD Dropbear tamamen sizin cihazınızda çalışır.

## Etiketler

`SSH` `Dropbear` `KernelSU` `Magisk` `APatch` `root` `sshd` `remote-access` `openssh-alternative` `Android` `BFU` `VD-dropbear`

---

📣 **Güncellemeler için kanala katılın:** @Priv8_VD https://t.me/Priv8_VD

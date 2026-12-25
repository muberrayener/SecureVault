# SecureVault – Yazılım Gereksinimleri Belirtimi (SRS)

**Belge Sürümü:** 1.2  
**Tarih:** 25 Aralık 2026  
**Proje Adı:** SecureVault – Password Manager & Authenticator  
**Belge Türü:** Software Requirements Specification (SRS)

---

# 1. Giriş

## 1.1. Amaç

Bu belge SecureVault mobil uygulamasının gereksinimlerini, kapsamını, güvenlik tasarımını ve teknik kısıtlarını tanımlar.

SecureVault; kullanıcının parolalarını, TOTP doğrulama kodlarını ve Wi-Fi bilgilerini cihazında şifreli olarak saklayan ve isteğe bağlı olarak buluta şifreli yedek alan bir parola yöneticisi ve authenticator uygulamasıdır.

## 1.2. Kapsam

- Master Password ile korunan şifreli kasa.
- Parola kayıtları ve parola üretici.
- TOTP doğrulama kodları (QR kod ile ekleme).
- Wi-Fi bilgileri.
- Biyometrik kilit açma ve otomatik kilit.
- Firebase hesabı ile şifreli bulut yedekleme ve geri yükleme.
- İnternet olmadan tam kullanım.

## 1.3. Teknolojiler

| Alan | Teknoloji / Paket |
|---|---|
| Mobil uygulama | Flutter / Dart (Android ve iOS) |
| State management | Riverpod |
| Yerel veritabanı | SQLite / Drift |
| Güvenli yerel depolama | flutter_secure_storage |
| Şifreleme | cryptography (AES-256-GCM, Argon2id) |
| Biyometri | local_auth |
| QR tarama / üretme | mobile_scanner / qr_flutter |
| Hesap | Firebase Authentication |
| Bulut yedek | Cloud Firestore |

Desteklenen en düşük sürümler: Android 8.0 (API 26) ve iOS 15.0.

## 1.4. Terimler

| Terim | Açıklama |
|---|---|
| Kasa | Kullanıcının şifreli kayıtlarının tamamı |
| Kasa Anahtarı | Kasa verilerini şifreleyen, cihazda rastgele üretilen 256 bitlik anahtar |
| Master Password | Kasa Anahtarını koruyan ana parola. Firebase hesap parolasından ayrıdır |
| TOTP | Zamana dayalı tek kullanımlık parola (RFC 6238) |
| AES-256-GCM | Şifreleme ve bütünlük doğrulaması sağlayan algoritma |
| Argon2id | Paroladan anahtar türeten algoritma (KDF) |
| Zero-knowledge | Sunucunun (Firebase) kasa içeriğini ve anahtarını hiçbir zaman görememesi |
| SSID | Wi-Fi ağ adı |

---

# 2. Genel Açıklama

## 2.1. Ürün Yapısı

SecureVault yalnızca mobil uygulamadan oluşur; ayrı bir backend yazılmaz.

- Tüm veriler cihazda, SQLite/Drift veritabanında şifreli olarak tutulur.
- Şifreleme ve şifre çözme yalnızca cihazda yapılır.
- Firebase yalnızca hesap girişi ve şifreli yedeğin saklanması için kullanılır.

## 2.2. Kullanıcı

Sistemde tek kullanıcı türü vardır. Uygulama hesap açmadan kullanılabilir; hesap yalnızca bulut yedekleme için gereklidir.

## 2.3. Çalışma Ortamı

- Kasa ile ilgili tüm işlemler internet olmadan çalışır.
- Giriş, yedekleme ve geri yükleme internet gerektirir.

## 2.4. Kısıtlar

- Uygulama Flutter/Dart ile geliştirilecektir.
- Kayıtlar arası senkronizasyon yapılmayacak; bulut yedek tek parça olarak yüklenip indirilecektir.
- Master Password unutulursa kasa kurtarılamaz.
- Uygulama Wi-Fi taraması yapmayacak ve ağa otomatik bağlanmayacaktır.

---

# 3. İşlevsel Gereksinimler

Öncelikler: **Must** (zorunlu), **Should** (önemli).

## 3.1. Kasa Kurulumu ve Kilit

| ID | Gereksinim | Öncelik |
|---|---|---|
| FR-01 | Kullanıcı ilk açılışta en az 12 karakterlik bir Master Password belirlemelidir. | Must |
| FR-02 | Sistem kurulumda kullanıcıyı "Master Password unutulursa veriler kurtarılamaz" diye uyarmalıdır. | Must |
| FR-03 | Kullanıcı kasayı Master Password ile açabilmelidir. | Must |
| FR-04 | Kullanıcı Master Password'ünü değiştirebilmelidir (eski Master Password gerekir). | Must |
| FR-05 | Kasa, uygulama arka plana alındığında ve 5 dakika işlem yapılmadığında otomatik kilitlenmelidir. | Must |
| FR-06 | Kullanıcı biyometrik kilit açmayı ayarlardan açıp kapatabilmelidir. | Should |

## 3.2. Parola Kayıtları

| ID | Gereksinim | Öncelik |
|---|---|---|
| FR-07 | Kullanıcı başlık, kullanıcı adı, parola, web adresi ve not içeren parola kaydı ekleyebilmelidir. | Must |
| FR-08 | Kullanıcı parola kayıtlarını listeleyebilmeli, görüntüleyebilmeli, düzenleyebilmeli ve silebilmelidir. | Must |
| FR-09 | Kullanıcı parolayı gösterip gizleyebilmelidir. | Must |
| FR-10 | Sistem uzunluğu ve karakter türleri seçilebilen rastgele parola üretebilmelidir. | Must |

## 3.3. TOTP

| ID | Gereksinim | Öncelik |
|---|---|---|
| FR-11 | Kullanıcı TOTP hesabını QR kod (`otpauth://` URI) tarayarak ekleyebilmelidir. | Must |
| FR-12 | Kullanıcı TOTP hesabını gizli anahtarı elle girerek ekleyebilmelidir. | Must |
| FR-13 | Sistem RFC 6238'e uygun, HMAC-SHA1, 6 haneli, 30 saniyelik kodlar üretmeli ve kalan süreyi göstermelidir. | Must |
| FR-14 | Kullanıcı TOTP kayıtlarını listeleyebilmeli, düzenleyebilmeli ve silebilmelidir. | Must |

## 3.4. Wi-Fi Kayıtları

| ID | Gereksinim | Öncelik |
|---|---|---|
| FR-15 | Kullanıcı SSID, parola, güvenlik türü (Açık / WEP / WPA2 / WPA3) ve not içeren Wi-Fi kaydı ekleyebilmelidir. | Must |
| FR-16 | Kullanıcı Wi-Fi kayıtlarını listeleyebilmeli, görüntüleyebilmeli, düzenleyebilmeli ve silebilmelidir. | Must |
| FR-17 | Sistem Wi-Fi kaydı için bağlantı QR kodu gösterebilmelidir. | Should |
| FR-26 | Kullanıcı yeni Wi-Fi kaydını, telefonun Wi-Fi paylaşım QR kodunu tarayarak doldurabilmelidir. Kurumsal (EAP) ağlar desteklenmez. | Should |

Not: İşletim sistemleri başka uygulamaların Wi-Fi ayarlarındaki parolaları okumasına izin vermez. FR-26, kullanıcının paylaşım QR kodunu taratmasıyla bu boşluğu kapatır.

## 3.5. Ortak Özellikler

| ID | Gereksinim | Öncelik |
|---|---|---|
| FR-18 | Kullanıcı tüm kayıtlarda başlığa veya SSID'ye göre arama yapabilmelidir. | Must |
| FR-19 | Kullanıcı parola, TOTP kodu ve Wi-Fi parolasını panoya kopyalayabilmelidir. Pano 30 saniye sonra temizlenmelidir. | Must |

## 3.6. Hesap ve Bulut Yedekleme

| ID | Gereksinim | Öncelik |
|---|---|---|
| FR-20 | Kullanıcı e-posta ve parola ile Firebase hesabı oluşturabilmeli, giriş ve çıkış yapabilmelidir. | Must |
| FR-21 | Kullanıcı Firebase hesap parolasını e-posta ile sıfırlayabilmelidir. Bu işlem kasayı açmaz. | Must |
| FR-22 | Giriş yapmış kullanıcı "Yedekle" ile kasasının şifreli kopyasını buluta yükleyebilmelidir. Yeni yedek eskisinin yerine geçer. | Must |
| FR-23 | Kullanıcı "Geri Yükle" ile yedeği indirip Master Password ile açabilmelidir. Geri yükleme, onay alındıktan sonra cihazdaki kasanın yerine geçer. Yeni cihazda geri yükleme kurulum ekranından da başlatılabilir. | Must |
| FR-24 | Ayarlarda son yedeğin tarihi gösterilmelidir. | Must |
| FR-25 | Kullanıcı hesabını silebilmelidir. Hesapla birlikte buluttaki yedek de silinir; cihazdaki kasa kalır. | Should |

---

# 4. İşlevsel Olmayan Gereksinimler

Tüm işlevsel olmayan gereksinimler zorunludur.

| ID | Kategori | Gereksinim |
|---|---|---|
| NFR-01 | Güvenlik | Kasa verileri cihazda ve yedekte AES-256-GCM ile şifrelenmelidir. |
| NFR-02 | Güvenlik | Master Password hiçbir yerde saklanmamalı ve cihazdan dışarı gönderilmemelidir. |
| NFR-03 | Güvenlik | Firebase yalnızca şifreli veriyi görebilmelidir (zero-knowledge). |
| NFR-04 | Güvenlik | Her kullanıcı Firestore'da yalnızca kendi yedeğine erişebilmelidir. |
| NFR-05 | Güvenlik | Uygulama son uygulamalar ekranında içeriği gizlemelidir. Android'de ekran görüntüsü alınması da engellenmelidir (iOS buna izin vermez). |
| NFR-06 | Güvenlik | Parolalar ve TOTP sırları log kayıtlarına yazılmamalıdır. |
| NFR-07 | Performans | Kasa Master Password ile en fazla 2 saniyede açılmalıdır. |
| NFR-08 | Performans | 1.000 kayıtlık kasada listeleme 1 saniye, arama 300 ms içinde tamamlanmalıdır. |
| NFR-09 | Kullanılabilirlik | Parolalar ve sırlar varsayılan olarak gizli gösterilmelidir. |
| NFR-10 | Kullanılabilirlik | Hatalarda kullanıcıya Türkçe ve anlaşılır mesaj gösterilmelidir. |
| NFR-11 | Bakım | Şifreleme ve TOTP üretimi birim testleriyle test edilmelidir. |

---

# 5. Güvenlik ve Şifreleme Tasarımı

## 5.1. Anahtarlar

1. İlk kurulumda cihaz rastgele bir **Kasa Anahtarı** üretir.
2. Master Password'den Argon2id ile (rastgele salt kullanılarak) bir anahtar türetilir.
3. Kasa Anahtarı bu türetilen anahtarla AES-256-GCM ile şifrelenir.
4. Şifreli Kasa Anahtarı ve salt cihazda saklanır. Master Password saklanmaz.
5. Her kayıt Kasa Anahtarı ile AES-256-GCM kullanılarak şifrelenir.

**Master Password değiştirme:** Yalnızca Kasa Anahtarı yeni parola ile yeniden şifrelenir, kayıtlar yeniden şifrelenmez. Eski yedekler eski Master Password ile açılır; bu nedenle değişiklikten sonra uygulama kullanıcıya yeni yedek almayı önerir.

**Biyometri:** Açıldığında Kasa Anahtarı, Android Keystore / iOS Keychain ile korunan flutter_secure_storage'a kaydedilir ve biyometrik doğrulama sonrası buradan okunur. Kapatıldığında bu kayıt silinir.

## 5.2. Bulut Yedek

Yedek, Firestore'da `backups/{uid}` adlı tek bir belgedir:

| Alan | İçerik |
|---|---|
| `kdf` | Argon2id parametreleri |
| `salt` | Argon2id salt değeri |
| `encryptedVaultKey` | Master Password ile şifrelenmiş Kasa Anahtarı |
| `encryptedData` | Tüm kayıtların Kasa Anahtarı ile şifrelenmiş hali |
| `createdAt` | Yedek tarihi |
| `formatVersion` | Yedek biçimi sürümü |

Firestore güvenlik kuralı:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /backups/{uid} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
    }
  }
}
```

Firestore belgesi en fazla 1 MB olabilir; bu, binlerce kayıt için yeterlidir.

## 5.3. Kurtarma

- Firebase hesap parolası ile Master Password birbirinden bağımsızdır. Hesap parolasını sıfırlamak kasayı açmaz.
- Master Password unutulursa ne cihazdaki kasa ne de buluttaki yedek açılabilir. Kullanıcı kasayı silip yeniden kurabilir.

---

# 6. Veritabanı Tasarımı

Ayrıntılı şema, alan kuralları ve veri akışları için bkz. [veri_modeli.md](veri_modeli.md).

## 6.1. Yerel (Drift)

| Tablo | Alanlar |
|---|---|
| vault_items | `id`, `type` (password / totp / wifi), `encrypted_content`, `created_at`, `updated_at` |

Kaydın tüm alanları (başlık dahil) JSON olarak `encryptedContent` içinde şifreli tutulur. Kasa açıldığında kayıtlar bellekte çözülür; arama bellekte yapılır.

Şifreli Kasa Anahtarı, salt ve ayarlar flutter_secure_storage'da tutulur.

## 6.2. Bulut (Firestore)

Yalnızca `backups/{uid}` belgesi (bkz. 5.2).

---

# 7. Ekranlar

| Ekran | İçerik |
|---|---|
| Kurulum | Master Password belirleme ve uyarı |
| Kilit | Master Password veya biyometri ile açma |
| Ana sayfa | Parolalar, TOTP, Wi-Fi sekmeleri ve arama |
| Kayıt formu | Kayıt ekleme ve düzenleme; parola üretici |
| QR tarayıcı | TOTP QR kodu tarama |
| Kayıt detayı | Göster/gizle, kopyala, Wi-Fi QR kodu |
| Ayarlar | Biyometri, Master Password değiştirme, hesap, yedekle/geri yükle |
| Hesap | Kayıt ol, giriş yap, parola sıfırla |

---

# 8. Kullanım Senaryoları

## UC-01: İlk Kurulum

1. Kullanıcı uygulamayı ilk kez açar.
2. Master Password belirler ve uyarıyı onaylar.
3. Kasa oluşturulur ve ana sayfa açılır.

## UC-02: Parola Kaydı Ekleme

1. Kullanıcı Parolalar sekmesinde "Ekle"ye dokunur.
2. Bilgileri girer veya parola ürettirir.
3. Kayıt şifrelenip saklanır.

## UC-03: TOTP Ekleme

1. Kullanıcı TOTP sekmesinde QR kodu tarar veya anahtarı elle girer.
2. Kayıt şifrelenip saklanır.
3. Kod ve kalan süre gösterilir.

## UC-04: Wi-Fi Kaydı Ekleme

1. Kullanıcı Wi-Fi sekmesinde "+" düğmesine dokunur.
2. Ağ adını (SSID), parolayı ve güvenlik türünü elle girer ya da "QR kodundan doldur"a dokunup telefonun Wi-Fi paylaşım QR kodunu tarar.
3. QR kod tarandıysa ağ adı, parola ve güvenlik türü otomatik doldurulur. Kurumsal (EAP) ağların QR kodu reddedilir.
4. Kayıt şifrelenip saklanır ve listede görünür.

## UC-05: Wi-Fi Ağını Paylaşma

1. Kullanıcı Wi-Fi sekmesinde bir kayda dokunur; parola varsayılan olarak gizli gösterilir.
2. "Bağlantı QR kodunu göster"e dokunur.
3. Başka bir cihaz bu QR kodu kamerasıyla tarar ve parolayı yazmadan ağa bağlanır.
4. İsterse parolayı listedeki kopyalama düğmesiyle panoya kopyalar; pano 30 saniye sonra temizlenir.

## UC-06: Bulut Yedekleme

1. Kullanıcı Ayarlar'da hesabına giriş yapar.
2. "Yedekle"ye dokunur.
3. Şifreli kasa Firestore'a yüklenir ve yedek tarihi güncellenir.

## UC-07: Yeni Telefona Geri Yükleme

1. Kullanıcı yeni telefonda uygulamayı açar ve "Yedekten geri yükle"yi seçer.
2. Hesabına giriş yapar.
3. Yedek indirilir; kullanıcı Master Password'ünü girer.
4. Kasa açılır ve kayıtlar cihaza yazılır.

---

# 9. Önceliklendirme

**Must Have:** Master Password ve otomatik kilit; parola, TOTP ve Wi-Fi kayıtları; arama; pano temizleme; parola üretici; Firebase hesabı; bulut yedekleme ve geri yükleme.

**Should Have:** Biyometrik kilit açma, Wi-Fi QR kodu gösterme ve QR koddan içe aktarma, hesap silme.

---

# 10. Kapsam Dışı

- Kendi backend sunucusu.
- Organizasyonlar, roller ve ortak kasa.
- Cihazlar arası otomatik senkronizasyon.
- Recovery Key ve PIN.
- Kategoriler, favoriler ve parola güvenliği analizi.
- SHA256/SHA512 veya 8 haneli TOTP.
- Wi-Fi taraması ve ağa otomatik bağlanma.
- Wi-Fi ayarlarına girilen veya kayıtlı Wi-Fi parolalarını okuma (işletim sistemi izin vermez; yerine FR-26).
- Otomatik doldurma: başka uygulamalarda ve tarayıcıda parola önerme ve "Parolayı kaydetmek ister misiniz?" penceresi (Android Autofill Service, iOS Credential Provider). Gerekçe: [ADR-0010](adr/0010-otomatik-doldurma-kapsam-disi.md).
- Dosyaya dışa/içe aktarma.
- Web ve masaüstü uygulamaları.

---

# 11. Kabul Kriterleri

| # | Kriter | İlgili Gereksinim |
|---|---|---|
| 1 | Kullanıcı Master Password belirleyip kasayı açabilir; yanlış parola ile kasa açılmaz. | FR-01, FR-03 |
| 2 | Uygulama arka plana alınınca kasa kilitlenir. | FR-05 |
| 3 | Kullanıcı parola, TOTP ve Wi-Fi kayıtlarını ekleyip düzenleyip silebilir. | FR-07 – FR-16 |
| 4 | QR kod taranarak eklenen TOTP hesabı doğru kod üretir (RFC 6238 test vektörleri). | FR-11, FR-13 |
| 5 | Kopyalanan parola 30 saniye sonra panodan silinir. | FR-19 |
| 6 | Uygulama internet olmadan tüm kasa işlemlerini yapabilir. | 2.3 |
| 7 | Yerel veritabanında ve Firestore'da kayıtlar açık metin olarak bulunmaz. | NFR-01, NFR-03 |
| 8 | Bir kullanıcı başka bir kullanıcının yedeğini okuyamaz. | NFR-04 |
| 9 | Yedek, başka bir telefonda Master Password ile geri yüklenebilir. | FR-22, FR-23 |
| 10 | Firebase hesap parolası sıfırlandığında kasa açılmaz. | FR-21 |
| 11 | Android'in Wi-Fi paylaşım QR kodu taranınca ağ adı, parola ve güvenlik türü doğru doldurulur. | FR-26 |

---

# 12. Değişiklik Yönetimi

Yeni bir gereksinim ortaya çıktığında etkisi ve önceliği değerlendirilir, bu belgeye eklenir ve belge sürümü artırılır.

| Sürüm | Tarih | Açıklama |
|---|---|---|
| 1.0 | 21.12.2026 | İlk sürüm |
| 1.1 | 23.12.2026 | Wi-Fi QR koddan içe aktarma (FR-26) eklendi; otomatik doldurma ve Wi-Fi ayarlarından parola okuma kapsam dışı olarak yazıldı |
| 1.2 | 25.12.2026 | Wi-Fi kullanım senaryoları (UC-04, UC-05) eklendi; sonraki senaryolar UC-06 ve UC-07 olarak yeniden numaralandı. FR-23'e yeni cihazda kurulum ekranından geri yükleme notu eklendi |

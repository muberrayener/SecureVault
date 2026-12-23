# SecureVault – Veri Modeli

**Belge Sürümü:** 1.0  
**Tarih:** 21 Aralık 2026  
**İlgili belgeler:** [Gereksinim Belgesi](gereksinim_belgesi.md), [ADR-0003](adr/0003-yerel-oncelikli-tek-belge-yedek.md), [ADR-0004](adr/0004-istemci-tarafli-sifreleme.md), [ADR-0005](adr/0005-drift-tek-tablo.md)

---

# 1. Verinin Tutulduğu Yerler

| Yer | Ne tutulur | Şifreli mi |
|---|---|---|
| SQLite / Drift (`vault_items`) | Kasa kayıtları | İçerik şifreli; tür ve tarihler açık |
| flutter_secure_storage | Şifreli Kasa Anahtarı, salt, KDF parametreleri, ayarlar | Android Keystore / iOS Keychain ile korunur |
| Bellek (RAM) | Kasa açıkken Kasa Anahtarı ve çözülmüş kayıtlar | Açık; kilitlenince silinir |
| Firestore (`backups/{uid}`) | Kasanın şifreli yedeği | Evet |
| Firebase Authentication | E-posta adresi ve hesap parolası (Firebase tarafından yönetilir) | Firebase yönetir |

Master Password hiçbir yerde saklanmaz.

---

# 2. Şifreli Veri Biçimi

Uygulamadaki tüm şifreli alanlar aynı biçimi kullanır:

```
EncryptedBlob = base64( nonce (12 bayt) || ciphertext || mac (16 bayt) )
```

- Algoritma: AES-256-GCM.
- Her şifrelemede yeni rastgele nonce üretilir; aynı nonce iki kez kullanılmaz.
- Çözme sırasında MAC doğrulanamazsa veri bozuk veya anahtar yanlış kabul edilir ve işlem durur.

---

# 3. Anahtarlar

| Anahtar | Boyut | Nasıl elde edilir | Nerede durur |
|---|---|---|---|
| Kasa Anahtarı | 256 bit | Kurulumda rastgele üretilir | Şifreli olarak secure storage ve yedekte; açık hali yalnızca bellekte |
| Sarmalama Anahtarı | 256 bit | Argon2id(Master Password, salt, parametreler) | Yalnızca bellekte, kısa süre |
| Salt | 16 bayt | Kurulumda ve her Master Password değişikliğinde rastgele | Secure storage ve yedek |

**KDF parametreleri (başlangıç değerleri):**

```json
{
  "algorithm": "argon2id",
  "memoryKiB": 19456,
  "iterations": 2,
  "parallelism": 1
}
```

Parametreler gerçek cihazda ölçülüp kasa açılışı 2 saniyeyi geçmeyecek şekilde ayarlanabilir. Parametreler verinin yanında saklandığı için değişiklik eski yedekleri bozmaz.

---

# 4. Güvenli Depolama (flutter_secure_storage)

| Anahtar | Tür | Açıklama |
|---|---|---|
| `vault.salt` | base64 | Argon2id salt değeri |
| `vault.kdf` | JSON | KDF parametreleri (bkz. Bölüm 3) |
| `vault.encryptedKey` | EncryptedBlob | Sarmalama Anahtarı ile şifrelenmiş Kasa Anahtarı |
| `vault.biometricKey` | base64 | Açık Kasa Anahtarı; yalnızca biyometri açıksa bulunur ([ADR-0008](adr/0008-biyometri-keystore.md)) |
| `settings.biometricEnabled` | `true` / `false` | Biyometri açık mı |
| `settings.lastBackupAt` | ISO 8601 | Bu cihazdan alınan veya geri yüklenen son yedeğin zamanı. Firebase'den çıkış yapılınca ve hesap silinince silinir; başka bir hesabın yedeği sanılmasın diye |

`vault.encryptedKey` yoksa uygulama "kurulum yapılmamış" kabul edilir ve kurulum ekranını açar.

**iOS:**
- Kayıtlar `KeychainAccessibility.first_unlock_this_device` ile yazılır; iCloud Anahtar Zinciri'ne ve başka cihazlara taşınmaz.
- iOS, Keychain kayıtlarını uygulama silindiğinde silmez. Bu yüzden uygulama açılışında yerel veritabanı dosyası yoksa (ilk kurulum veya yeniden kurulum), secure storage'daki tüm kayıtlar silinir. Kural iki platformda da uygulanır; Android'de etkisi yoktur.

---

# 5. Yerel Veritabanı

## 5.1. Tablo: `vault_items`

| Sütun | Tür | Kısıt | Açıklama |
|---|---|---|---|
| `id` | TEXT | PRIMARY KEY | UUID v4 |
| `type` | TEXT | NOT NULL, `password` / `totp` / `wifi` | Kayıt türü |
| `encrypted_content` | TEXT | NOT NULL | Kayıt içeriğinin EncryptedBlob hali |
| `created_at` | INTEGER | NOT NULL | Oluşturulma zamanı (UTC, Unix milisaniye) |
| `updated_at` | INTEGER | NOT NULL | Son güncelleme zamanı (UTC, Unix milisaniye) |

Silme işlemi kaydı tablodan kalıcı olarak siler.

## 5.2. Drift Tanımı

```dart
class VaultItems extends Table {
  TextColumn get id => text()();
  TextColumn get type => text()
      .check(type.isIn(const ['password', 'totp', 'wifi']))();
  TextColumn get encryptedContent => text()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
```

## 5.3. Eşdeğer SQL

```sql
CREATE TABLE vault_items (
  id                TEXT    NOT NULL PRIMARY KEY,
  type              TEXT    NOT NULL CHECK (type IN ('password', 'totp', 'wifi')),
  encrypted_content TEXT    NOT NULL,
  created_at        INTEGER NOT NULL,
  updated_at        INTEGER NOT NULL
);
```

---

# 6. Kayıt İçerikleri

`encrypted_content` çözüldüğünde aşağıdaki JSON nesnelerinden biri elde edilir.

## 6.1. Parola (`password`)

```json
{
  "title": "GitHub",
  "username": "ornek@posta.com",
  "password": "x7#kP2...",
  "url": "https://github.com",
  "note": ""
}
```

| Alan | Zorunlu | En fazla | Kural |
|---|---|---|---|
| `title` | Evet | 100 karakter | Boş olamaz |
| `username` | Hayır | 200 karakter | |
| `password` | Evet | 500 karakter | Boş olamaz |
| `url` | Hayır | 500 karakter | |
| `note` | Hayır | 2.000 karakter | |

## 6.2. TOTP (`totp`)

```json
{
  "issuer": "Google",
  "accountName": "ornek@posta.com",
  "secret": "JBSWY3DPEHPK3PXP"
}
```

| Alan | Zorunlu | En fazla | Kural |
|---|---|---|---|
| `issuer` | Evet | 100 karakter | Listede başlık olarak gösterilir |
| `accountName` | Hayır | 200 karakter | |
| `secret` | Evet | 128 karakter | Base32 (A–Z, 2–7); boşluklar silinir, büyük harfe çevrilir |

Algoritma (HMAC-SHA1), hane sayısı (6) ve süre (30 sn) sabittir; kayıtta tutulmaz. QR koddaki `otpauth://` URI bu değerlerden farklıysa kayıt reddedilir ve kullanıcıya "desteklenmeyen TOTP ayarı" mesajı gösterilir.

## 6.3. Wi-Fi (`wifi`)

```json
{
  "ssid": "Ev_Agi",
  "password": "parola123",
  "securityType": "wpa2",
  "note": ""
}
```

| Alan | Zorunlu | En fazla | Kural |
|---|---|---|---|
| `ssid` | Evet | 32 karakter | Boş olamaz |
| `password` | Güvenlik türü `open` değilse | 63 karakter | |
| `securityType` | Evet | | `open` / `wep` / `wpa2` / `wpa3` |
| `note` | Hayır | 2.000 karakter | |

Wi-Fi QR kodu biçimi: `WIFI:T:<WPA|WEP|nopass>;S:<ssid>;P:<parola>;;`. WPA2 ve WPA3 için `T:WPA` kullanılır. Açık ağda `P:` alanı yazılmaz. SSID ve parolada `\ ; , : "` karakterleri ters eğik çizgiyle kaçırılır (ör. `a;b` → `a\;b`).

**QR koddan içe aktarma (FR-26):** Aynı biçim okunur. Alanlar herhangi bir sırada olabilir; `H:` (gizli ağ) gibi tanınmayan alanlar yok sayılır. Tür eşlemesi:

| QR `T:` değeri | `securityType` |
|---|---|
| `WPA`, `WPA2` | `wpa2` |
| `SAE`, `WPA3` | `wpa3` |
| `WEP` | `wep` |
| `nopass`, boş veya yok | `open` |
| `WPA2-EAP` veya `E:` alanı var | Reddedilir (kurumsal ağ) |

Okunan değerler Bölüm 6.3'teki kurallarla doğrulanır; kurala uymayan kod reddedilir.

---

# 7. Bulut Yedek (Firestore)

## 7.1. Belge: `backups/{uid}`

`uid`, Firebase Authentication kullanıcı kimliğidir. Her kullanıcının tek bir yedek belgesi vardır.

| Alan | Firestore türü | Açıklama |
|---|---|---|
| `formatVersion` | number | Yedek biçimi sürümü; şu an `1` |
| `createdAt` | timestamp | Yedeğin alındığı zaman |
| `kdf` | map | KDF parametreleri (bkz. Bölüm 3) |
| `salt` | string | base64 salt |
| `encryptedVaultKey` | string | Şifreli Kasa Anahtarı (EncryptedBlob) |
| `encryptedData` | string | Kayıtların Kasa Anahtarı ile şifrelenmiş hali (EncryptedBlob) |

## 7.2. `encryptedData` İçeriği

`encryptedData` çözüldüğünde `vault_items` tablosunun satırları olduğu gibi elde edilir. Kayıt içerikleri zaten şifreli olduğu için ayrıca çözülmez:

```json
{
  "items": [
    {
      "id": "3f1c2a9e-...",
      "type": "password",
      "encryptedContent": "base64...",
      "createdAt": 1766300000000,
      "updatedAt": 1766300000000
    }
  ]
}
```

Dış şifreleme, kayıt sayısı, türleri ve tarihlerinin Firebase'de görünmesini engeller.

## 7.3. Boyut Sınırı

Firestore belgesi en fazla 1 MiB olabilir. Yedekleme öncesinde belge boyutu hesaplanır; 900 KiB'ı aşıyorsa yedekleme yapılmaz ve kullanıcıya hata mesajı gösterilir.

## 7.4. Güvenlik Kuralı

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

Diğer tüm yollar varsayılan olarak kapalıdır.

---

# 8. Veri Akışları

## 8.1. Kurulum

1. Kullanıcı Master Password belirler.
2. Rastgele Kasa Anahtarı ve salt üretilir.
3. Master Password + salt → Argon2id → Sarmalama Anahtarı.
4. Kasa Anahtarı, Sarmalama Anahtarı ile şifrelenir.
5. `vault.salt`, `vault.kdf`, `vault.encryptedKey` secure storage'a yazılır.

## 8.2. Kasayı Açma

1. Master Password + `vault.salt` → Argon2id → Sarmalama Anahtarı.
2. `vault.encryptedKey` çözülür. MAC hatası → "Master Password yanlış".
3. Kasa Anahtarı bellekte tutulur; `vault_items` satırları çözülüp belleğe alınır.

## 8.3. Kayıt Ekleme / Düzenleme

1. Form verisi JSON'a çevrilir ve Bölüm 6'daki kurallarla doğrulanır.
2. JSON, Kasa Anahtarı ile şifrelenir.
3. `vault_items`'a yazılır; `updated_at` güncellenir.
4. Bellekteki liste güncellenir.

## 8.4. Kilitleme

Kasa Anahtarı ve çözülmüş kayıtlar bellekten silinir. Veritabanı ve secure storage değişmez.

## 8.5. Master Password Değiştirme

1. Eski Master Password ile kasa açılarak doğrulanır.
2. Yeni salt üretilir; yeni Master Password → Argon2id → yeni Sarmalama Anahtarı.
3. Aynı Kasa Anahtarı yeni Sarmalama Anahtarı ile şifrelenir.
4. `vault.salt` ve `vault.encryptedKey` güncellenir; `vault.biometricKey` silinir.
5. Kullanıcıya yeni yedek alması önerilir (eski yedek eski Master Password ile açılır).

## 8.6. Yedekleme

1. Tüm `vault_items` satırları okunur ve Bölüm 7.2'deki JSON oluşturulur.
2. JSON, Kasa Anahtarı ile şifrelenir → `encryptedData`.
3. Belge `backups/{uid}` yoluna yazılır (varsa üzerine yazılır).
4. `settings.lastBackupAt` güncellenir.

## 8.7. Geri Yükleme

Geri yükleme iki yerden başlatılır:

- **Ayarlar:** Kasa açıkken. Yedek, cihazdaki kasanın yerine geçer; 5. adımda onay istenir.
- **Kurulum ekranı (yeni cihaz):** Cihazda kasa yokken. Kullanıcı giriş yapar ve yedek kasa olarak kurulur. Değiştirilecek bir kasa olmadığı için onay istenmez.

1. `backups/{uid}` sunucudan indirilir (cihazdaki önbellek kullanılmaz). Belge yoksa "yedek bulunamadı" gösterilir.
2. `formatVersion` desteklenmiyorsa işlem durur.
3. Kullanıcı Master Password'ünü girer; belgedeki `salt` ve `kdf` ile Kasa Anahtarı çözülür.
4. `encryptedData` çözülür ve her kaydın içeriği Kasa Anahtarı ile çözülerek doğrulanır. Çözülemeyen bir kayıt varsa yedek bozuk sayılır.
5. Kullanıcı onay verirse tek bir veritabanı işleminde (transaction) `vault_items` boşaltılır ve yedekteki satırlar yazılır.
6. Secure storage'daki `vault.salt`, `vault.kdf`, `vault.encryptedKey` yedektekilerle değiştirilir; `vault.biometricKey` silinir. `vault.encryptedKey` en son yazılır. Yeni cihazda veritabanı dosyası anahtardan önce oluştuğu için yarıda kalan bir geri yükleme, açılıştaki temizlik kuralıyla (Bölüm 4) sıfırlanır.
7. `settings.lastBackupAt` yedeğin tarihiyle güncellenir ve kasa, yedekteki kayıtlarla açık hale gelir.

Herhangi bir adım başarısız olursa cihazdaki mevcut kasa değişmeden kalır.

---

# 9. Veri Yaşam Döngüsü

| Olay | Yerel kasa | Buluttaki yedek | Firebase hesabı |
|---|---|---|---|
| Kayıt silme | Kayıt silinir | Bir sonraki yedekte yer almaz | Değişmez |
| Firebase'den çıkış | Kalır (`settings.lastBackupAt` silinir) | Kalır | Kalır |
| Hesap silme | Kalır | Silinir | Silinir |
| Kasayı sıfırlama | Tüm kayıtlar ve secure storage silinir | Kalır | Değişmez |
| Uygulamayı kaldırma | Silinir. iOS'ta Keychain kayıtları kalır, ama yeniden kurulumda ilk açılışta silinir (bkz. Bölüm 4) | Kalır | Kalır |

Hesap silinirken önce hesap parolası yeniden doğrulanır (Firebase, hesap silmek için yakın zamanda giriş yapılmış olmasını ister), sonra `backups/{uid}` belgesi, en son Firebase hesabı silinir. Parola önce doğrulandığı için yedeğin silinip hesabın silinemediği durum büyük ölçüde önlenir.

---

# 10. Kişisel Veriler (KVKK)

- Uygulamanın işlediği tek açık kişisel veri, Firebase Authentication'daki **e-posta adresidir**.
- Kasa içerikleri cihazda ve yedekte şifrelidir; geliştirici veya Google tarafından okunamaz.
- Kullanıcı hesabını silerek buluttaki tüm verisini silebilir.
- Uygulama analiz, reklam veya izleme verisi toplamaz.

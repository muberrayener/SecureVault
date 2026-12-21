# ADR-0008: Biyometri, Kasa Anahtarını Keystore korumalı depoda tutacak

**Durum:** Kabul edildi  
**Tarih:** 21.12.2026  
**Not:** iOS'ta Android Keystore'un yerini iOS Keychain alır; bkz. [ADR-0009](0009-ios-destegi.md).

## Bağlam

Kullanıcının kasayı her seferinde uzun Master Password ile açması zahmetli. Biyometrik doğrulama (parmak izi, yüz) hızlı açma sağlar. Ancak biyometri bir şifreleme anahtarı üretmez; Kasa Anahtarının bir yerde saklanması gerekir.

## Karar

- Biyometri isteğe bağlıdır ve ayarlardan açılır. Açarken Master Password istenir.
- Açıldığında çözülmüş Kasa Anahtarı `flutter_secure_storage`'a yazılır. Bu depo Android'de Android Keystore ile korunan şifreli bir alandır.
- Kasa açılırken önce `local_auth` ile biyometrik doğrulama yapılır, başarılı olursa Kasa Anahtarı bu depodan okunur.
- Biyometri kapatıldığında, Master Password değiştiğinde veya yedekten geri yükleme yapıldığında bu kayıt silinir ve biyometri kapanır.
- Biyometrik doğrulama başarısız olursa veya iptal edilirse Master Password istenir.

## Sonuçlar

- Kasa tek dokunuşla açılabilir; Master Password'e her seferinde gerek kalmaz.
- Güvenlik, Android Keystore'un ve cihazın kilit ekranının gücüne dayanır. Root'lu bir cihazda veya `local_auth` atlatılırsa Kasa Anahtarı okunabilir. Bu risk ders projesi için kabul edildi.
- Daha güçlü bir çözüm, anahtarı yalnızca biyometrik doğrulamayla açılabilen bir Keystore anahtarı ile sarmalamaktır (`BiometricPrompt` + `CryptoObject`). Bu native kod gerektirdiği için ilk sürümde yapılmayacak.

## Değerlendirilen Alternatifler

- **PIN:** Ayrı bir anahtar türetme ve deneme sınırı mantığı gerektiriyor; kapsam dışı bırakıldı.
- **Biyometri olmaması:** En güvenli ve en basit, ama kullanılabilirliği düşük.

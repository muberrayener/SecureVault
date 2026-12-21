# ADR-0004: Şifreleme cihazda yapılacak: AES-256-GCM ve Argon2id

**Durum:** Kabul edildi  
**Tarih:** 21.12.2026

## Bağlam

Uygulama parola ve TOTP sırları gibi çok hassas veriler saklıyor. Bu veriler hem cihazda hem de Firebase'deki yedekte korunmalı. Firebase'in veya veritabanına erişen birinin içeriği görememesi (zero-knowledge) gerekiyor.

## Karar

- Tüm şifreleme ve şifre çözme cihazda yapılacak. Firebase'e yalnızca şifreli veri gider.
- Şifreleme algoritması **AES-256-GCM**. Her şifreleme işleminde rastgele 12 baytlık nonce üretilir.
- Master Password'den anahtar türetmek için **Argon2id** kullanılacak. Başlangıç parametreleri: 19 MiB bellek, 2 iterasyon, 1 paralellik (OWASP'nin önerdiği alt sınır), 16 baytlık rastgele salt.
- Anahtar hiyerarşisi:
  1. Kurulumda rastgele 256 bitlik **Kasa Anahtarı** üretilir.
  2. Master Password + salt → Argon2id → **Sarmalama Anahtarı**.
  3. Kasa Anahtarı, Sarmalama Anahtarı ile AES-256-GCM kullanılarak şifrelenir ve öyle saklanır.
  4. Kayıtlar Kasa Anahtarı ile şifrelenir.
- Kriptografi için `cryptography` paketi kullanılacak; algoritmalar elle yazılmayacak.
- Argon2id parametreleri verinin yanında saklanacak. Böylece cihazda ölçüm yapıldıktan sonra (hedef: kasa en fazla 2 saniyede açılmalı) parametreler değiştirilebilir ve eski yedekler yine açılabilir.

## Sonuçlar

- Firebase, veritabanı dosyası veya yedek ele geçirilse bile Master Password olmadan içerik okunamaz.
- Master Password değiştirildiğinde yalnızca Kasa Anahtarı yeniden şifrelenir; kayıtlar yeniden şifrelenmez.
- Arama şifreli veri üzerinde yapılamaz; kasa açılınca kayıtlar bellekte çözülür ve arama bellekte yapılır.
- Master Password unutulursa veri kurtarılamaz ([ADR-0007](0007-kurtarma-yok.md)).

## Değerlendirilen Alternatifler

- **SQLCipher ile tüm veritabanı dosyasını şifreleme:** Kolay, ama yedeğin ayrıca şifrelenmesi gerekiyor ve native bağımlılık ekliyor.
- **PBKDF2:** Daha hızlı ve yaygın, ama GPU saldırılarına karşı Argon2id'den zayıf.
- **Firebase'in kendi şifrelemesine güvenmek:** Google'ın verileri görebilmesi anlamına gelir; zero-knowledge sağlamaz.

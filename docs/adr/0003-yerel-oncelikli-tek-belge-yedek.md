# ADR-0003: Veri cihazda tutulacak, bulut yalnızca tek belgelik yedek olacak

**Durum:** Kabul edildi  
**Tarih:** 21.12.2026

## Bağlam

Parola yöneticisi ve authenticator internet olmadan da çalışmalı; kullanıcı TOTP koduna her an erişebilmeli. Kayıt bazında cihazlar arası senkronizasyon ise sürüm takibi, silinen kayıtların izlenmesi ve çakışma çözümü gerektiriyor.

## Karar

- Asıl veri her zaman cihazdaki yerel veritabanıdır. Tüm kasa işlemleri internet olmadan çalışır.
- Senkronizasyon yapılmayacak. Kullanıcı "Yedekle" dediğinde kasanın tamamı tek bir şifreli paket olarak Firestore'daki `backups/{uid}` belgesine yazılır; yeni yedek eskisinin yerine geçer.
- "Geri Yükle" yedeği indirir ve onay alındıktan sonra cihazdaki kasanın tamamını onunla değiştirir.
- Yedekleme kullanıcı tarafından elle başlatılır.

## Sonuçlar

- Çakışma, birleştirme ve kayıt sürümleme mantığı gerekmiyor.
- İki cihaz aynı anda kullanılırsa son yüklenen yedek geçerli olur; diğer cihazdaki değişiklikler yedeğe girmez.
- Kullanıcı yedek almayı unutursa son yedekten sonraki değişiklikler telefonla birlikte kaybolabilir. Ayarlarda son yedek tarihi gösterilerek bu risk azaltılır.
- Firestore belgesi en fazla 1 MiB olabilir; bu, binlerce kayıt için yeterli.

## Değerlendirilen Alternatifler

- **Firestore'da kayıt başına belge ve gerçek zamanlı senkronizasyon:** Çoklu cihaz desteği sağlar, ama çevrimdışı birleştirme ve çakışma yönetimi projeyi haftalarca uzatır.
- **Otomatik yedekleme (her değişiklikte):** Kullanıcı deneyimi daha iyi, ama ağ hataları, yeniden deneme ve arka plan işleri ekler. İleride eklenebilir.

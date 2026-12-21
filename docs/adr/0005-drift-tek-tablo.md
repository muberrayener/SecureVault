# ADR-0005: Yerel veritabanı Drift, tüm kayıtlar tek tabloda şifreli

**Durum:** Kabul edildi  
**Tarih:** 21.12.2026

## Bağlam

Uygulamada üç kayıt türü var: parola, TOTP ve Wi-Fi. Her türün alanları farklı. Tüm alanlar hassas kabul ediliyor ve şifreli saklanmalı. Şifreli alanlar üzerinde SQL ile arama veya sıralama yapılamıyor.

## Karar

- Yerel veritabanı **SQLite** olacak; erişim **Drift** paketiyle yapılacak.
- Tüm kayıtlar tek bir `vault_items` tablosunda tutulacak.
- Kayıt türü `type` sütununda açık olarak, kaydın tüm alanları (başlık dahil) JSON olarak şifrelenip `encrypted_content` sütununda tutulacak.
- Kasa açılınca tüm kayıtlar çözülüp bellekte tutulacak; listeleme, arama ve sıralama bellekte yapılacak.
- Şifreli Kasa Anahtarı, salt ve ayarlar veritabanında değil, `flutter_secure_storage`'da tutulacak.

Ayrıntılı şema: [veri_modeli.md](../veri_modeli.md).

## Sonuçlar

- Tek tablo, tek şema; yeni bir kayıt türü veya alan eklemek için tablo değişikliği (migration) gerekmez.
- Başlıklar bile şifreli olduğu için veritabanı dosyası tek başına bilgi sızdırmaz. Yalnızca kayıt sayısı, türü ve tarihleri görülebilir.
- Binlerce kayda kadar bellekte arama hızlıdır (hedef: 1.000 kayıtta 300 ms).
- Çok büyük kasalarda (on binlerce kayıt) bu yaklaşım yavaşlayabilir; ders projesi için bu beklenmiyor.

## Değerlendirilen Alternatifler

- **Tür başına ayrı tablo, sütun bazında şifreleme:** Daha "ilişkisel", ama üç tablo, üç şema ve daha fazla kod demek; arama yine bellekte yapılmak zorunda.
- **Hive / Isar:** Basit anahtar-değer depoları; ancak Drift daha aktif geliştiriliyor ve SQL bilgisi derste daha faydalı.
- **Tek bir şifreli JSON dosyası:** En basiti, ama her değişiklikte tüm dosyanın yeniden yazılması gerekir ve ders açısından veritabanı kullanımı gösterilmemiş olur.

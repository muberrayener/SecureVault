# ADR-0002: Kendi backend yerine Firebase Auth ve Firestore kullanılacak

**Durum:** Kabul edildi  
**Tarih:** 21.12.2026

## Bağlam

Uygulamanın kullanıcı hesabı ve bulut yedekleme özelliğine ihtiyacı var. İlk planda Serverpod, PostgreSQL ve Docker ile kendi backend'imizi yazmak vardı. Bu, projenin mobil olmayan kısmını büyütüyor ve dönem içinde bitirmeyi zorlaştırıyordu.

## Karar

Ayrı bir backend yazılmayacak.

- Hesap işlemleri (kayıt, giriş, çıkış, parola sıfırlama, hesap silme) **Firebase Authentication** ile yapılacak.
- Şifreli yedek **Cloud Firestore**'da kullanıcı başına tek bir belge olarak saklanacak.
- Firebase Storage kullanılmayacak; yeni projelerde ücretli plan gerektirebiliyor.

## Sonuçlar

- Sunucu kodu, sunucu barındırma ve veritabanı yönetimi yok.
- Erişim kontrolü birkaç satırlık Firestore güvenlik kuralıyla sağlanıyor.
- Firebase'in ücretsiz planı proje için yeterli.
- Google'a ve Firebase SDK'sına bağımlılık oluşuyor. Veriler cihazda şifrelendiği için ([ADR-0004](0004-istemci-tarafli-sifreleme.md)) Firebase içerikleri göremiyor.
- Organizasyon ve ortak kasa gibi sunucu tarafı mantık gerektiren özellikler kapsam dışı kaldı.

## Değerlendirilen Alternatifler

- **Serverpod + PostgreSQL:** Tam kontrol sağlıyor, ama iş yükü haftalarca artıyor.
- **Supabase:** Firebase'e benzer, ama Flutter entegrasyonu ve ders kaynakları daha az.
- **Backend'siz, yalnızca yerel:** En basit seçenek; ancak telefon kaybolunca veriler de kayboluyor ve uygulamada hesap sistemi olmuyor.

# ADR-0001: Mobil uygulama Flutter ile, Android öncelikli geliştirilecek

**Durum:** Kısmen değiştirildi: [ADR-0009](0009-ios-destegi.md) (uygulama artık iOS'u da hedefliyor)  
**Tarih:** 21.12.2026

## Bağlam

Proje bir mobil programlama dersi kapsamında geliştiriliyor. Uygulamanın kamera (QR tarama), biyometri, güvenli depolama ve yerel veritabanı gibi cihaz özelliklerini kullanması gerekiyor. Geliştirme süresi sınırlı.

## Karar

Uygulama Flutter/Dart ile geliştirilecek. İlk sürüm yalnızca Android'i hedefleyecek; en düşük sürüm Android 8.0 (API 26).

## Sonuçlar

- Gereken tüm cihaz özellikleri için olgun Flutter paketleri var (mobile_scanner, local_auth, flutter_secure_storage).
- Tek kod tabanı; ileride iOS'a geçiş kolay olur.
- iOS test edilmeyecek; iOS'a özgü ayarlar (Info.plist izinleri, Keychain) ilk sürümde yapılmayacak.

## Değerlendirilen Alternatifler

- **Kotlin (native Android):** Platforma daha yakın, ama iOS'a taşınamaz ve arayüz geliştirme daha uzun sürer.
- **React Native:** Benzer çapraz platform avantajı var; ancak ders ve ekip Dart/Flutter'a odaklı.

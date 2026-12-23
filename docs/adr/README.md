# Mimari Karar Kayıtları (ADR)

Bu klasör SecureVault projesinde alınan önemli mimari kararları ve gerekçelerini içerir.

Her karar ayrı bir dosyadır. Bir karar değişirse eski dosya silinmez; durumu "Yerini aldı: ADR-XXXX" olarak güncellenir ve yeni bir ADR yazılır.

| No | Karar | Durum |
|---|---|---|
| [0001](0001-flutter-android.md) | Mobil uygulama Flutter ile, Android öncelikli geliştirilecek | Kısmen değiştirildi: 0009 |
| [0002](0002-firebase-backend-yerine.md) | Kendi backend yerine Firebase Auth ve Firestore kullanılacak | Kabul edildi |
| [0003](0003-yerel-oncelikli-tek-belge-yedek.md) | Veri cihazda tutulacak, bulut yalnızca tek belgelik yedek olacak | Kabul edildi |
| [0004](0004-istemci-tarafli-sifreleme.md) | Şifreleme cihazda yapılacak: AES-256-GCM ve Argon2id | Kabul edildi |
| [0005](0005-drift-tek-tablo.md) | Yerel veritabanı Drift, tüm kayıtlar tek tabloda şifreli | Kabul edildi |
| [0006](0006-riverpod.md) | State management için Riverpod kullanılacak | Kabul edildi |
| [0007](0007-kurtarma-yok.md) | Master Password unutulursa kurtarma olmayacak | Kabul edildi |
| [0008](0008-biyometri-keystore.md) | Biyometri, Kasa Anahtarını Keystore korumalı depoda tutacak | Kabul edildi |
| [0009](0009-ios-destegi.md) | Uygulama iOS'ta da çalışacak | Kabul edildi |
| [0010](0010-otomatik-doldurma-kapsam-disi.md) | Otomatik doldurma ilk sürümde yapılmayacak | Kabul edildi |

## Şablon

```markdown
# ADR-XXXX: Başlık

**Durum:** Önerildi | Kabul edildi | Yerini aldı: ADR-YYYY
**Tarih:** GG.AA.YYYY

## Bağlam
Hangi sorun veya ihtiyaç bu kararı gerektirdi?

## Karar
Ne yapılacak?

## Sonuçlar
Bu kararın olumlu ve olumsuz etkileri.

## Değerlendirilen Alternatifler
Neden seçilmediklerine kısa notlarla.
```

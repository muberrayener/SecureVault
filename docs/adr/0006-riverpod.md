# ADR-0006: State management için Riverpod kullanılacak

**Durum:** Kabul edildi  
**Tarih:** 21.12.2026

## Bağlam

Uygulamada birden çok ekranın paylaştığı durumlar var: kasanın kilitli/açık olması, bellekte çözülmüş kayıt listesi, arama sorgusu, Firebase oturum durumu. Bu durumların ekranlar arasında tutarlı yönetilmesi ve test edilebilmesi gerekiyor.

## Karar

State management için **Riverpod** kullanılacak.

Temel provider'lar:

| Provider | Görevi |
|---|---|
| `vaultLockProvider` | Kasa kilitli mi açık mı; açıkken Kasa Anahtarını bellekte tutar |
| `vaultItemsProvider` | Çözülmüş kayıt listesi |
| `searchQueryProvider` | Arama metni |
| `authStateProvider` | Firebase oturum durumu |
| `backupProvider` | Yedekleme/geri yükleme işleminin durumu ve son yedek tarihi |

Kasa kilitlendiğinde `vaultLockProvider` Kasa Anahtarını ve `vaultItemsProvider` çözülmüş kayıtları bellekten temizler.

## Sonuçlar

- Bağımlılıklar provider'lar üzerinden verildiği için testte sahte (mock) servis kullanmak kolay.
- Kilitlenince tüm hassas durumun tek noktadan temizlenmesi sağlanır.
- Ekip için öğrenme eğrisi Provider veya setState'e göre biraz daha yüksek.

## Değerlendirilen Alternatifler

- **Provider:** Daha basit, ama Riverpod onun geliştirilmiş hali ve `BuildContext`'e bağımlı değil.
- **Bloc:** Güçlü, ama bu boyutta bir proje için çok fazla hazırlık kodu gerektiriyor.
- **setState:** Ekranlar arası paylaşılan durum için yetersiz.

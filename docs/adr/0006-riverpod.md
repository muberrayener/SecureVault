# ADR-0006: State management için Riverpod kullanılacak

**Durum:** Kabul edildi  
**Tarih:** 21.12.2026  
**Not:** 29.12.2026'da provider listesi koda göre güncellendi; karar değişmedi.

## Bağlam

Uygulamada birden çok ekranın paylaştığı durumlar var: kasanın kilitli/açık olması, bellekte çözülmüş kayıt listesi, Firebase oturum durumu, son yedek tarihi. Bu durumların ekranlar arasında tutarlı yönetilmesi ve test edilebilmesi gerekiyor.

## Karar

State management için **Riverpod** kullanılacak.

Temel provider'lar:

| Provider | Görevi |
|---|---|
| `vaultControllerProvider` | Kasanın durumu (`VaultState`): yükleniyor, kurulmamış, kilitli veya açık. Açıkken çözülmüş kayıt listesini de içerir. Kurulum, kilit, kayıt, yedekleme ve geri yükleme işlemleri `VaultController` üzerinden yapılır |
| `authUserProvider` | Oturum açmış Firebase kullanıcısı; oturum yoksa `null` |
| `backupDocumentProvider` | Geri yükleme ekranı için hesaptaki yedek belgesi |
| `lastBackupAtProvider` | Son yedek tarihi |

Servisler de provider'larla verilir (`vaultRepositoryProvider`, `vaultKeyStoreProvider`, `authServiceProvider`, `backupServiceProvider` vb.). Tanımları `lib/features/vault/providers.dart` ve `lib/features/account/account_providers.dart` dosyalarındadır.

Kilit durumu ve kayıt listesi ayrı provider'lara bölünmez. Çözülmüş kayıtlar yalnızca `VaultUnlocked` durumunun içinde bulunur; böylece kasa kilitliyken kayıt listesine erişilemez. Kasa Anahtarı bu durumun parçası değildir, `VaultController` içinde özel bir alanda tutulur ve arayüze açılmaz.

Kasa kilitlendiğinde `VaultController` anahtar referansını bırakır ve durumu `VaultLocked` yapar; çözülmüş kayıtlar da durumla birlikte bırakılır.

Yalnızca tek ekranı ilgilendiren durumlar provider'a konmaz, `setState` ile yönetilir: arama metni, seçili sekme, form alanları ve işlem sürüyor göstergeleri.

## Sonuçlar

- Bağımlılıklar provider'lar üzerinden verildiği için testte sahte (mock) servis kullanmak kolay.
- Kilitlenince Kasa Anahtarı ve çözülmüş kayıtlar tek noktadan bırakılır. Bellekteki baytlar sıfırlanmaz; belleğin geri kazanılması Dart'ın çöp toplayıcısına kalır.
- Ekip için öğrenme eğrisi Provider veya setState'e göre biraz daha yüksek.

## Değerlendirilen Alternatifler

- **Provider:** Daha basit, ama Riverpod onun geliştirilmiş hali ve `BuildContext`'e bağımlı değil.
- **Bloc:** Güçlü, ama bu boyutta bir proje için çok fazla hazırlık kodu gerektiriyor.
- **setState:** Ekranlar arası paylaşılan durum için yetersiz; yalnızca ekran içi durumlarda kullanılıyor.

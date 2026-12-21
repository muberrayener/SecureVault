# ADR-0009: Uygulama iOS'ta da çalışacak

**Durum:** Kabul edildi  
**Tarih:** 21.12.2026  
**Değiştirdiği karar:** [ADR-0001](0001-flutter-android.md) (yalnızca Android hedefi)

## Bağlam

[ADR-0001](0001-flutter-android.md)'de ilk sürümün yalnızca Android'i hedeflemesine karar verilmişti. Uygulamanın iOS'ta da çalışması istendi. Kullanılan tüm paketler (Firebase, Drift, flutter_secure_storage, local_auth, mobile_scanner) iOS'u destekliyor.

## Karar

- Uygulama Android ve iOS'u hedefleyecek. En düşük iOS sürümü **15.0** (güncel Firebase SDK'sının alt sınırı).
- iOS bağımlılıkları CocoaPods yerine **Swift Package Manager** ile yönetilecek (Flutter'ın varsayılanı).
- Paket kimliği iki platformda da `com.securevault.securevault`.
- iOS izin metinleri `Info.plist`'e eklenecek: kamera (`NSCameraUsageDescription`) ve Face ID (`NSFaceIDUsageDescription`).
- Firebase ayarları platforma göre ayrı tutulacak (`FIREBASE_ANDROID_*`, `FIREBASE_IOS_*`); bkz. `.env.example`.

### Platform farkları

| Konu | Android | iOS |
|---|---|---|
| Güvenli depolama | Android Keystore | iOS Keychain |
| Ekran görüntüsü | `FLAG_SECURE` ile engellenir | Engellenemez |
| Son uygulamalar ekranı | `FLAG_SECURE` ile gizlenir | Uygulama ön planda değilken Flutter'da örtü gösterilir (`PrivacyCover`) |
| Biyometri | Parmak izi / yüz | Face ID / Touch ID |
| Uygulama silinince güvenli depolama | Silinir | **Kalır** |

### Keychain'in uygulama silindikten sonra kalması

iOS, Keychain kayıtlarını uygulama silindiğinde silmez. Yeniden kurulumda veritabanı boşken eski `vault.*` anahtarları bulunur ve uygulama kasayı kurulmuş sanar. Bu nedenle:

- Uygulama açılışında yerel veritabanı dosyası yoksa (ilk kurulum veya yeniden kurulum), secure storage'daki tüm kayıtlar silinir.
- Keychain kayıtları `first_unlock_this_device` erişim düzeyiyle yazılır; iCloud Anahtar Zinciri'ne ve başka cihazlara taşınmaz.

Ayrıntılar: [veri_modeli.md](../veri_modeli.md), Bölüm 4.

## Sonuçlar

- Uygulama iki platformda tek kod tabanıyla çalışır.
- iOS derlemesi ve testi yalnızca macOS ve Xcode ile yapılabilir. Windows'ta geliştiren ekip iOS'u Mac erişimi olduğunda test etmelidir.
- Gerçek bir iPhone'a kurmak için Apple geliştirici hesabı ile imzalama gerekir; simülatörde imzasız çalışır. Simülatörde kamera olmadığı için QR tarama yalnızca gerçek cihazda test edilebilir.
- iOS'ta ekran görüntüsü engellenemediği için NFR-05 iOS'ta yalnızca son uygulamalar ekranında içeriğin gizlenmesi olarak karşılanır.

## Değerlendirilen Alternatifler

- **Yalnızca Android'de kalmak:** Daha az test yükü, ama iPhone kullanıcıları uygulamayı kullanamaz.
- **CocoaPods:** Hâlâ çalışıyor, ama Flutter varsayılan olarak Swift Package Manager'a geçti ve ek kurulum (Ruby, pod) gerektiriyor.

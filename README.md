# SecureVault

Parola yöneticisi ve authenticator (TOTP) mobil uygulaması. Veriler cihazda şifreli tutulur; isteğe bağlı olarak Firebase'e şifreli yedek alınır.

## Belgeler

- [Gereksinim Belgesi (SRS)](docs/gereksinim_belgesi.md)
- [Veri Modeli](docs/veri_modeli.md)
- [Mimari Karar Kayıtları (ADR)](docs/adr/README.md)

## Gereksinimler

- Flutter 3.47+ (Dart 3.13+)
- **Android:** Android SDK; en düşük hedef Android 8.0 (API 26)
- **iOS:** macOS ve Xcode; en düşük hedef iOS 15.0. iOS derlemesi Windows'ta yapılamaz.

## Kurulum

```bash
flutter pub get
dart run build_runner build   # Drift kodunu üretir (lib/data/app_database.g.dart)
cp .env.example .env          # Windows: copy .env.example .env
flutter run --dart-define-from-file=.env
```

VS Code'da F5, `.vscode/launch.json` üzerinden `.env` dosyasını otomatik kullanır. `.env` dosyası yoksa çalıştırma hata verir; değerler boş olsa bile dosya bulunmalıdır.

Veritabanı tablosu değiştiğinde `dart run build_runner build` yeniden çalıştırılmalıdır.

### iOS'ta çalıştırma (macOS)

```bash
open -a Simulator
flutter run --dart-define-from-file=.env
```

- iOS bağımlılıkları Swift Package Manager ile yönetilir; CocoaPods gerekmez.
- Gerçek bir iPhone'a kurmak için Xcode'da `ios/Runner.xcworkspace` açılıp **Signing & Capabilities** bölümünden bir geliştirici hesabı (Team) seçilmelidir. Simülatör için gerekmez.
- Simülatörde kamera olmadığı için QR tarama yalnızca gerçek cihazda test edilebilir.

## Firebase Kurulumu

Giriş ve bulut yedekleme için bir kez yapılır. Yapılmazsa uygulama Firebase olmadan çalışır.

1. [Firebase konsolunda](https://console.firebase.google.com) yeni bir proje oluşturun.
2. Projeye paket kimliği `com.securevault.securevault` olan iki uygulama ekleyin:
   - **Android** → `google-services.json` dosyasını indirin.
   - **iOS** → `GoogleService-Info.plist` dosyasını indirin.
3. **Authentication → Sign-in method** bölümünden **E-posta/Parola**'yı açın.
4. **Firestore Database** oluşturun ve **Rules** sekmesine [veri_modeli.md, Bölüm 7.4](docs/veri_modeli.md#74-güvenlik-kuralı)'teki kuralı yapıştırın.
5. İndirilen iki dosyadaki değerleri `.env` dosyasına yazın. Hangi değerin nereden alınacağı `.env.example` içinde açıklanmıştır. Değerleri tırnak içine almayın. Bu iki dosyanın projeye eklenmesine gerek yoktur; `.gitignore` onları dışarıda tutmadığı için proje klasörüne de koymayın.

`.env` derleme sırasında okunur; değer değiştirdikten sonra uygulama durdurulup yeniden başlatılmalıdır (hot reload yetmez).

### Hesap ve yedekleme kullanımı

- **Hesap:** Ayarlar → Hesap ve Yedekleme → *Giriş yap veya hesap oluştur*. Hesap parolası Master Password'den ayrıdır ve yalnızca buluttaki şifreli yedeğe erişimi korur.
- **Yedekle:** Kasanın tamamı şifreli tek bir belge olarak `backups/{uid}` yoluna yazılır; eski yedeğin yerine geçer. Son yedek tarihi aynı ekranda görünür.
- **Geri Yükle:** Ayarlardan (cihazdaki kasanın yerine geçer, onay istenir) veya yeni cihazda kurulum ekranındaki *Yedekten geri yükle* düğmesinden yapılır. Yedeği aldığınız sırada geçerli olan Master Password gerekir.
- **Hesabı sil:** Önce buluttaki yedek, sonra Firebase hesabı silinir. Cihazdaki kasa kalır.

Firebase ayarları verilmezse bu seçeneklerin hiçbiri görünmez.

## Proje Yapısı

```
lib/
  main.dart              Uygulama girişi (Firebase, açılış temizliği)
  app.dart               MaterialApp ve kasa durumuna göre ekran seçimi
  bootstrap.dart         Veritabanı yoksa güvenli depolamayı temizler
  config/env.dart        .env değerleri (Firebase ayarları)
  core/                  Şifreleme, TOTP, otpauth URI, Wi-Fi QR, biyometri, parola üretici, pano
  domain/vault_item.dart Kayıt türleri, JSON ve doğrulama kuralları
  data/                  Drift veritabanı, güvenli depolama, Kasa Anahtarı, kayıt deposu,
                         Firebase hesabı (auth_service), bulut yedek (backup_store, backup_service)
  features/
    vault/               Kasa durumu (Riverpod), provider'lar, otomatik kilit
    setup/               Kurulum ekranı (yedekten geri yükleme seçeneğiyle)
    unlock/              Kilit ekranı
    home/                Ana ekran ve sekmeler
    passwords/           Parola listesi, ayrıntı, form, parola üretici
    totp/                TOTP listesi, form
    wifi/                Wi-Fi listesi, ayrıntı ve QR kodu, form
    settings/            Ayarlar, Master Password değiştirme
    account/             Giriş/kayıt, geri yükleme ekranı, ayarlardaki hesap ve yedekleme bölümü
  ui/                    Tema, logo, ortak arayüz parçaları, QR tarayıcı
test/                    Birim ve widget testleri
tool/                    Logo PNG'lerini üreten betik
assets/branding/         Uygulama simgesi ve açılış ekranı görselleri
android/                 Android projesi
ios/                     iOS projesi
docs/                    SRS, veri modeli, ADR'ler
```

## Tema ve Logo

Renkler ve bileşen stilleri `lib/ui/theme.dart` içindedir; uygulama sistemin açık/koyu moduna uyar. Logo `lib/ui/app_logo.dart` içinde kodla çizilir. Logo değişirse simge ve açılış ekranı şu komutlarla yeniden üretilir:

```bash
flutter test tool/generate_branding_test.dart   # assets/branding/*.png
dart run flutter_launcher_icons                 # Android ve iOS uygulama simgeleri
dart run flutter_native_splash:create           # Android ve iOS açılış ekranı
```

## Notlar

- `android/gradle.properties` içinde `kotlin.incremental=false` ayarlıdır. Proje ve Flutter paket önbelleği farklı sürücülerdeyse (ör. D: ve C:) Kotlin artımlı derlemesi hata verdiği için kapatıldı.
- Android'de uygulama ekran görüntüsü alınmasını engeller (`FLAG_SECURE`) ve Android'in otomatik yedeğini kapatır (`allowBackup="false"`).
- iOS ekran görüntüsünün engellenmesine izin vermez. Uygulama ön planda değilken içerik `PrivacyCover` ile gizlenir; böylece son uygulamalar ekranında görünmez.
- iOS'ta Keychain kayıtları uygulama silindikten sonra da kalır. Yeniden kurulumda bunların nasıl temizleneceği [veri_modeli.md, Bölüm 4](docs/veri_modeli.md#4-güvenli-depolama-flutter_secure_storage)'te açıklanmıştır.

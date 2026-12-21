# SecureVault

Parola yöneticisi ve authenticator (TOTP) mobil uygulaması. Veriler cihazda şifreli tutulur; isteğe bağlı olarak Firebase'e şifreli yedek alınır.

## Belgeler

- [Gereksinim Belgesi (SRS)](docs/gereksinim_belgesi.md)
- [Veri Modeli](docs/veri_modeli.md)
- [Mimari Karar Kayıtları (ADR)](docs/adr/README.md)

## Gereksinimler

- Flutter 3.47+ (Dart 3.13+)
- Android SDK, en düşük hedef Android 8.0 (API 26)

## Kurulum

```bash
flutter pub get
dart run build_runner build   # Drift kodunu üretir (lib/data/app_database.g.dart)
flutter run
```

Veritabanı tablosu değiştiğinde `dart run build_runner build` yeniden çalıştırılmalıdır.

## Firebase Kurulumu

Giriş ve bulut yedekleme için bir kez yapılır:

1. [Firebase konsolunda](https://console.firebase.google.com) yeni bir proje oluşturun.
2. **Authentication → Sign-in method** bölümünden **E-posta/Parola**'yı açın.
3. **Firestore Database** oluşturun ve **Rules** sekmesine [veri_modeli.md, Bölüm 7.4](docs/veri_modeli.md#74-güvenlik-kuralı)'teki kuralı yapıştırın.
4. FlutterFire CLI'yi kurup projeyi bağlayın:

   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure --platforms=android
   ```

   Bu komut `lib/firebase_options.dart` dosyasını oluşturur.

5. `lib/main.dart` içinde `runApp`'ten önce Firebase'i başlatın:

   ```dart
   WidgetsFlutterBinding.ensureInitialized();
   await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
   ```

## Proje Yapısı

```
lib/
  main.dart              Uygulama girişi
  data/
    app_database.dart    Drift veritabanı ve vault_items tablosu
docs/                    SRS, veri modeli, ADR'ler
```

## Notlar

- `android/gradle.properties` içinde `kotlin.incremental=false` ayarlıdır. Proje ve Flutter paket önbelleği farklı sürücülerdeyse (ör. D: ve C:) Kotlin artımlı derlemesi hata verdiği için kapatıldı.
- Uygulama ekran görüntüsü alınmasını engeller (`FLAG_SECURE`) ve Android'in otomatik yedeğini kapatır (`allowBackup="false"`).

# ADR-0010: Otomatik doldurma ilk sürümde yapılmayacak

**Durum:** Kabul edildi  
**Tarih:** 23.12.2026

## Bağlam

Kullanıcı bir uygulamada veya tarayıcıda parola girdiğinde "Parolayı SecureVault'a kaydetmek ister misiniz?" penceresinin çıkması ve giriş ekranlarında kayıtlı parolaların önerilmesi istendi. Wi-Fi ayarlarına girilen parolaların da yakalanması soruldu.

Bu özellik işletim sisteminin otomatik doldurma altyapısıyla yapılır:

- **Android:** Autofill Service. Kullanıcı SecureVault'u ayarlardan otomatik doldurma hizmeti olarak seçer. Android, giriş formları gönderildiğinde hizmete kaydetme isteği iletir.
- **iOS:** Credential Provider Extension (AutoFill). Ayrı bir Swift uygulama eklentisidir.

Wi-Fi ayarlarındaki parolalar için ise böyle bir altyapı yok: Android ve iOS, gizlilik nedeniyle başka uygulamaların bu parolaları okumasına izin vermez.

## Karar

- Otomatik doldurma (kaydetme penceresi ve parola önerme) ilk sürümde yapılmayacak.
- Wi-Fi ayarlarından parola okuma yapılmayacak; bu teknik olarak mümkün değil.
- Bunun yerine Wi-Fi kaydı, telefonun Wi-Fi paylaşım QR kodu taranarak doldurulabilecek (FR-26). Bu özellik mevcut QR tarayıcıyı kullanır ve tamamen Flutter içinde kalır.

## Gerekçe

- **Native kod:** Flutter'da otomatik doldurma için güncel ve bakımı süren bir paket yok. Android hizmeti Kotlin ile, iOS eklentisi Swift ile yazılmalı. Bu, bir mobil programlama dersi projesinde Flutter dışında büyük bir kod tabanı demek.
- **Zero-knowledge tasarımla çakışma ([ADR-0004](0004-istemci-tarafli-sifreleme.md)):** Kasa kilitliyken Kasa Anahtarı bellekte değildir. Yakalanan parolayı kaydetmek için hizmetin kullanıcıya kasayı açtırması ve şifrelemeyi Kotlin/Swift tarafında da aynı biçimde yapması gerekir. Bu, şifreleme kodunun iki ayrı dilde tutulması anlamına gelir.
- **iOS kısıtları:** Apple'ın üçüncü taraf parola yöneticilerinin Safari'de yeni girilen parolaları kaydetmesine ne ölçüde izin verdiği ayrıca araştırılmalı.
- **Süre:** Tahmini 1–2 hafta ek iş; SRS'teki zorunlu gereksinimlerin (Firebase hesap ve yedekleme) önüne geçer.

## Sonuçlar

- Kullanıcı parolaları SecureVault'a elle ekler ve kopyala-yapıştır ile kullanır. Kopyalanan değer 30 saniye sonra panodan silinir (FR-19).
- Wi-Fi kayıtları elle veya paylaşım QR koduyla eklenir.
- İleride eklenmek istenirse yeni bir ADR yazılmalı. Önce Android Autofill Service, sonra iOS ele alınabilir.

## Değerlendirilen Alternatifler

- **Yalnızca Android Autofill Service:** iOS'tan daha kolay, ama yine de Kotlin ile hizmet, kasa açma ekranı ve Kotlin'de AES-GCM gerektirir.
- **Paylaşım menüsü (Share intent):** Kullanıcı başka bir uygulamadan metni "Paylaş → SecureVault" ile gönderir. Basit, ama parolalar için doğal bir akış değil ve paylaşılan metin başka uygulamalara da görünebilir.

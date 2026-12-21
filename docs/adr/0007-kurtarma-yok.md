# ADR-0007: Master Password unutulursa kurtarma olmayacak

**Durum:** Kabul edildi  
**Tarih:** 21.12.2026

## Bağlam

Zero-knowledge şifrelemede ([ADR-0004](0004-istemci-tarafli-sifreleme.md)) Master Password hiçbir yerde saklanmaz. Bu yüzden Master Password unutulursa veriyi açmanın tek yolu ayrı bir kurtarma mekanizmasıdır (örneğin Recovery Key). Recovery Key, ikinci bir anahtar sarmalama, bir kez gösterme ekranı, yeniden oluşturma akışı ve deneme sınırı gerektiriyor.

## Karar

- İlk sürümde Recovery Key veya başka bir kurtarma mekanizması olmayacak.
- Master Password unutulursa hem cihazdaki kasa hem de buluttaki yedek kalıcı olarak açılamaz.
- Kullanıcı kurulumda bu konuda açıkça uyarılır ve uyarıyı onaylamadan devam edemez.
- Kullanıcı kasayı silip sıfırdan kurabilir.
- Firebase hesap parolasını sıfırlamak kasayı açmaz; iki parola birbirinden bağımsızdır.

## Sonuçlar

- Kod ve test yükü azalır; güvenlik modeli basit ve anlaşılır kalır.
- Hiç kimse (geliştirici, Google) kullanıcının verisini açamaz.
- Master Password'ünü unutan kullanıcı tüm verisini kaybeder. TOTP kayıtları da kaybolacağı için kullanıcı ilgili hesaplarda iki adımlı doğrulamayı yeniden kurmak zorunda kalır.

## Değerlendirilen Alternatifler

- **Recovery Key:** Kullanıcı dostu, ama yukarıdaki ek akışların hepsini gerektiriyor. İleride bu ADR'nin yerini alacak yeni bir ADR ile eklenebilir; Kasa Anahtarı yapısı buna uygundur (Kasa Anahtarının ikinci bir kopyası Recovery Key ile şifrelenir).
- **Sunucuda anahtar emaneti:** Zero-knowledge ilkesini bozar.

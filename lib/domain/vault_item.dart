/// Kasa kayıtları ve içerikleri. Alan kuralları: docs/veri_modeli.md, Bölüm 6.
library;

enum VaultItemType { password, totp, wifi }

/// Bir kaydın şifrelenen içeriği.
sealed class VaultContent {
  const VaultContent();

  VaultItemType get type;

  /// Listede ve aramada kullanılan başlık.
  String get displayTitle;

  Map<String, Object> toJson();

  /// Kurala uymayan ilk alan için hata mesajı; geçerliyse null.
  String? validate();

  static VaultContent fromJson(VaultItemType type, Map<String, dynamic> json) =>
      switch (type) {
        VaultItemType.password => PasswordContent.fromJson(json),
        VaultItemType.totp => TotpContent.fromJson(json),
        VaultItemType.wifi => WifiContent.fromJson(json),
      };
}

/// Ortak doğrulama yardımcısı.
String? checkLength(
  String value,
  String label,
  int max, {
  bool required = false,
}) {
  if (required && value.trim().isEmpty) return '$label boş olamaz.';
  if (value.length > max) return '$label en fazla $max karakter olabilir.';
  return null;
}

class PasswordContent extends VaultContent {
  const PasswordContent({
    required this.title,
    this.username = '',
    required this.password,
    this.url = '',
    this.note = '',
  });

  static const maxTitle = 100;
  static const maxUsername = 200;
  static const maxPassword = 500;
  static const maxUrl = 500;
  static const maxNote = 2000;

  final String title;
  final String username;
  final String password;
  final String url;
  final String note;

  @override
  VaultItemType get type => VaultItemType.password;

  @override
  String get displayTitle => title;

  @override
  Map<String, Object> toJson() => {
        'title': title,
        'username': username,
        'password': password,
        'url': url,
        'note': note,
      };

  factory PasswordContent.fromJson(Map<String, dynamic> json) =>
      PasswordContent(
        title: json['title'] as String,
        username: json['username'] as String? ?? '',
        password: json['password'] as String,
        url: json['url'] as String? ?? '',
        note: json['note'] as String? ?? '',
      );

  @override
  String? validate() =>
      checkLength(title, 'Başlık', maxTitle, required: true) ??
      checkLength(username, 'Kullanıcı adı', maxUsername) ??
      checkLength(password, 'Parola', maxPassword, required: true) ??
      checkLength(url, 'Web adresi', maxUrl) ??
      checkLength(note, 'Not', maxNote);
}

class TotpContent extends VaultContent {
  const TotpContent({
    required this.issuer,
    this.accountName = '',
    required this.secret,
  });

  static const maxIssuer = 100;
  static const maxAccountName = 200;
  static const maxSecret = 128;

  static final _base32 = RegExp(r'^[A-Z2-7]+=*$');

  final String issuer;
  final String accountName;

  /// Base32, boşluksuz ve büyük harf.
  final String secret;

  /// Kullanıcının girdiği anahtardaki boşlukları siler ve büyük harfe çevirir.
  static String normalizeSecret(String input) =>
      input.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();

  @override
  VaultItemType get type => VaultItemType.totp;

  @override
  String get displayTitle => issuer;

  @override
  Map<String, Object> toJson() => {
        'issuer': issuer,
        'accountName': accountName,
        'secret': secret,
      };

  factory TotpContent.fromJson(Map<String, dynamic> json) => TotpContent(
        issuer: json['issuer'] as String,
        accountName: json['accountName'] as String? ?? '',
        secret: json['secret'] as String,
      );

  @override
  String? validate() {
    final lengthError =
        checkLength(issuer, 'Hizmet adı', maxIssuer, required: true) ??
            checkLength(accountName, 'Hesap adı', maxAccountName) ??
            checkLength(secret, 'Gizli anahtar', maxSecret, required: true);
    if (lengthError != null) return lengthError;
    if (!_base32.hasMatch(secret)) {
      return 'Gizli anahtar geçerli bir Base32 değeri değil.';
    }
    return null;
  }
}

enum WifiSecurity {
  open('Açık'),
  wep('WEP'),
  wpa2('WPA2'),
  wpa3('WPA3');

  const WifiSecurity(this.label);

  final String label;
}

class WifiContent extends VaultContent {
  const WifiContent({
    required this.ssid,
    this.password = '',
    required this.securityType,
    this.note = '',
  });

  static const maxSsid = 32;
  static const maxPassword = 63;
  static const maxNote = 2000;

  final String ssid;
  final String password;
  final WifiSecurity securityType;
  final String note;

  @override
  VaultItemType get type => VaultItemType.wifi;

  @override
  String get displayTitle => ssid;

  @override
  Map<String, Object> toJson() => {
        'ssid': ssid,
        'password': password,
        'securityType': securityType.name,
        'note': note,
      };

  factory WifiContent.fromJson(Map<String, dynamic> json) => WifiContent(
        ssid: json['ssid'] as String,
        password: json['password'] as String? ?? '',
        securityType:
            WifiSecurity.values.byName(json['securityType'] as String),
        note: json['note'] as String? ?? '',
      );

  @override
  String? validate() =>
      checkLength(ssid, 'Ağ adı (SSID)', maxSsid, required: true) ??
      checkLength(
        password,
        'Parola',
        maxPassword,
        required: securityType != WifiSecurity.open,
      ) ??
      checkLength(note, 'Not', maxNote);
}

/// Çözülmüş bir kasa kaydı.
class VaultItem {
  const VaultItem({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    required this.content,
  });

  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final VaultContent content;

  VaultItemType get type => content.type;
}

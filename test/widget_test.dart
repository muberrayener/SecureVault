import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:securevault/app.dart';
import 'package:securevault/data/app_database.dart';

import 'support/fakes.dart';

void main() {
  late InMemorySecureStore store;
  late AppDatabase db;

  setUp(() {
    store = InMemorySecureStore();
    db = memoryDatabase();
  });

  tearDown(() => db.close());

  /// Argon2id isolate'i ve veritabanı gerçek zamanlı çalıştığı için
  /// fake-async dışında beklenir.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
  }

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(store: store, db: db),
        child: const SecureVaultApp(),
      ),
    );
    await settle(tester);
  }

  /// Bekleyen zamanlayıcıları (otomatik kilit) temizlemek için ağacı kaldırır.
  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  }

  Future<void> createVault(WidgetTester tester) async {
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Master Password'),
        'master-parola-123');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Master Password (tekrar)'),
        'master-parola-123');
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.text('Kasayı Oluştur'));
    await settle(tester);
  }

  testWidgets('kurulum, parola ekleme, kilitleme ve açma', (tester) async {
    await pumpApp(tester);
    expect(find.text('Kasanızı oluşturun'), findsOneWidget);

    // Kısa Master Password reddedilir.
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Master Password'), 'kisa');
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.text('Kasayı Oluştur'));
    await tester.pump();
    expect(find.text('Master Password en az 12 karakter olmalıdır.'),
        findsOneWidget);
    await tester.tap(find.byType(Checkbox));
    await tester.pump();

    await createVault(tester);
    expect(find.text('Henüz parola kaydı yok.\nEklemek için + düğmesine dokunun.'),
        findsOneWidget);

    // Parola ekle.
    await tester.tap(find.byTooltip('Parola ekle'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Başlık'), 'GitHub');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Kullanıcı adı'), 'ornek');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Parola'), 'cok-gizli');
    await tester.tap(find.text('Kaydet'));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.text('GitHub'), findsOneWidget);

    // Ayrıntı ekranında parola varsayılan olarak gizli.
    await tester.tap(find.text('GitHub'));
    await tester.pumpAndSettle();
    expect(find.text('cok-gizli'), findsNothing);
    await tester.tap(find.byTooltip('Göster'));
    await tester.pump();
    expect(find.text('cok-gizli'), findsOneWidget);

    // Arka plana alınınca kasa kilitlenir ve açık ekranlar kapanır.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Kasa kilitli'), findsOneWidget);
    expect(find.text('cok-gizli'), findsNothing);

    // Yanlış parola.
    await tester.enterText(find.byType(TextField), 'yanlis-parola-1');
    await tester.tap(find.text('Kilidi Aç'));
    await settle(tester);
    expect(find.text('Master Password yanlış.'), findsOneWidget);

    // Doğru parola.
    await tester.enterText(find.byType(TextField), 'master-parola-123');
    await tester.tap(find.text('Kilidi Aç'));
    await settle(tester);
    expect(find.text('GitHub'), findsOneWidget);

    await unmount(tester);
  });

  testWidgets('işlem yapılmayınca kasa otomatik kilitlenir', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(store: store, db: db),
        child: const SecureVaultApp(autoLockTimeout: Duration(minutes: 5)),
      ),
    );
    await settle(tester);
    await createVault(tester);
    expect(find.text('SecureVault'), findsOneWidget);

    await tester.pump(const Duration(minutes: 4));
    expect(find.text('Kasa kilitli'), findsNothing);

    await tester.pump(const Duration(minutes: 1));
    await tester.pump();
    expect(find.text('Kasa kilitli'), findsOneWidget);

    await unmount(tester);
  });

  /// Sayfa geçişini tamamlar. İlk kare geçişi başlatır, ikincisi bitirir.
  /// (TOTP listesindeki saniyelik zamanlayıcı yüzünden pumpAndSettle
  /// kullanılamaz.)
  Future<void> transition(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('Kaydet'));
    await settle(tester);
    await transition(tester);
  }

  testWidgets('TOTP hesabı elle eklenir ve kod gösterilir', (tester) async {
    await pumpApp(tester);
    await createVault(tester);

    await tester.tap(find.text('TOTP'));
    await tester.pump();
    expect(find.textContaining('Henüz TOTP hesabı yok'), findsOneWidget);

    await tester.tap(find.byTooltip('TOTP ekle'));
    await transition(tester);
    expect(find.text('QR kodu tara'), findsOneWidget);

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Hizmet adı'), 'Google');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Gizli anahtar'), 'geçersiz!');
    await tester.tap(find.text('Kaydet'));
    await tester.pump();
    expect(find.text('Gizli anahtar geçerli bir Base32 değeri değil.'),
        findsOneWidget);

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Gizli anahtar'),
        'jbsw y3dp ehpk 3pxp');
    await save(tester);

    expect(find.text('Google'), findsOneWidget);
    expect(find.byWidgetPredicate(
      (w) => w is Text && RegExp(r'^\d{3} \d{3}$').hasMatch(w.data ?? ''),
    ), findsOneWidget);

    await unmount(tester);
  });

  testWidgets('Wi-Fi kaydı eklenir ve QR kodu gösterilir', (tester) async {
    await pumpApp(tester);
    await createVault(tester);

    await tester.tap(find.text('Wi-Fi'));
    await tester.pump();
    await tester.tap(find.byTooltip('Wi-Fi ekle'));
    await transition(tester);

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Ağ adı (SSID)'), 'Ev_Agi');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Parola'), 'wifi-parolasi');
    await save(tester);
    expect(find.text('Ev_Agi'), findsOneWidget);
    expect(find.text('WPA2'), findsOneWidget);

    await tester.tap(find.text('Ev_Agi'));
    await transition(tester);
    expect(find.text('wifi-parolasi'), findsNothing);
    expect(find.byType(QrImageView), findsNothing);

    await tester.tap(find.text('Bağlantı QR kodunu göster'));
    await tester.pump();
    expect(find.byType(QrImageView), findsOneWidget);

    await unmount(tester);
  });

  testWidgets('biyometri açılır ve kasa biyometriyle açılır', (tester) async {
    final biometric = FakeBiometricAuth();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(store: store, db: db, biometric: biometric),
        child: const SecureVaultApp(),
      ),
    );
    await settle(tester);
    await createVault(tester);

    await tester.tap(find.byTooltip('Ayarlar'));
    await transition(tester);
    await settle(tester);
    await tester.tap(find.text('Biyometrik kilit açma'));
    await transition(tester);

    await tester.enterText(
        find.descendant(
            of: find.byType(AlertDialog), matching: find.byType(TextField)),
        'master-parola-123');
    await tester.tap(find.text('Devam'));
    await settle(tester);
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isTrue,
    );
    expect(biometric.prompts, 1);

    // Kilitle: kilit ekranı açılınca biyometri kendiliğinden istenir.
    Navigator.of(tester.element(find.byType(SwitchListTile))).pop();
    await transition(tester);
    await tester.tap(find.byTooltip('Kilitle'));
    await settle(tester);

    expect(biometric.prompts, 2);
    expect(find.text('Kasa kilitli'), findsNothing);
    expect(find.text('SecureVault'), findsOneWidget);

    // Doğrulama iptal edilirse kilit ekranında kalınır, düğme görünür.
    biometric.succeeds = false;
    await tester.tap(find.byTooltip('Kilitle'));
    await settle(tester);
    expect(find.text('Kasa kilitli'), findsOneWidget);
    expect(find.text('Biyometri ile aç'), findsOneWidget);
    expect(biometric.prompts, 3);

    biometric.succeeds = true;
    await tester.tap(find.text('Biyometri ile aç'));
    await settle(tester);
    expect(find.text('Kasa kilitli'), findsNothing);

    await unmount(tester);
  });

  testWidgets('arka plandayken içerik gizlenir', (tester) async {
    await pumpApp(tester);
    expect(find.byKey(const Key('privacy-cover')), findsNothing);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.byKey(const Key('privacy-cover')), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.byKey(const Key('privacy-cover')), findsNothing);

    await unmount(tester);
  });
}

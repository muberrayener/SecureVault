import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:securevault/data/app_database.dart';
import 'package:securevault/data/backup_store.dart';
import 'package:securevault/data/vault_key_store.dart';
import 'package:securevault/domain/vault_item.dart';
import 'package:securevault/features/account/account_providers.dart';
import 'package:securevault/features/vault/vault_controller.dart';

import '../support/fakes.dart';

void main() {
  late InMemorySecureStore store;
  late AppDatabase db;
  late FakeBiometricAuth biometric;
  late FakeBackupStore backups;
  late ProviderContainer container;

  ProviderContainer newContainer() {
    final c = ProviderContainer(
      overrides: testOverrides(
          store: store, db: db, biometric: biometric, backups: backups),
    );
    // Notifier'ın dinleyici olmadan atılmaması için.
    c.listen(vaultControllerProvider, (_, _) {});
    return c;
  }

  Future<VaultState> settledState(ProviderContainer c) async {
    while (c.read(vaultControllerProvider) is VaultLoading) {
      await Future<void>.delayed(Duration.zero);
    }
    return c.read(vaultControllerProvider);
  }

  VaultController controller() => container.read(vaultControllerProvider.notifier);

  setUp(() {
    store = InMemorySecureStore();
    db = memoryDatabase();
    biometric = FakeBiometricAuth();
    backups = FakeBackupStore();
    container = newContainer();
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  const content = PasswordContent(title: 'GitHub', password: 'gizli');

  test('kurulmamış kasa VaultNotSetUp ile başlar', () async {
    expect(await settledState(container), isA<VaultNotSetUp>());
  });

  test('kurulum kasayı boş ve açık hale getirir', () async {
    await settledState(container);
    await controller().setUp('master-parola-123');
    final state = container.read(vaultControllerProvider);
    expect(state, isA<VaultUnlocked>());
    expect((state as VaultUnlocked).items, isEmpty);
  });

  test('kilitle, yeniden aç: kayıtlar korunur', () async {
    await settledState(container);
    await controller().setUp('master-parola-123');
    await controller().add(content);

    controller().lock();
    expect(container.read(vaultControllerProvider), isA<VaultLocked>());

    await controller().unlock('master-parola-123');
    final state = container.read(vaultControllerProvider) as VaultUnlocked;
    expect(state.items.single.content.displayTitle, 'GitHub');
  });

  test('uygulama yeniden açıldığında kasa kilitli başlar', () async {
    await settledState(container);
    await controller().setUp('master-parola-123');
    await controller().add(content);
    container.dispose();

    container = newContainer();
    expect(await settledState(container), isA<VaultLocked>());
    await controller().unlock('master-parola-123');
    expect(
      (container.read(vaultControllerProvider) as VaultUnlocked).items,
      hasLength(1),
    );
  });

  test('yanlış parola kasayı açmaz', () async {
    await settledState(container);
    await controller().setUp('master-parola-123');
    controller().lock();

    await expectLater(
      controller().unlock('yanlis-parola-123'),
      throwsA(isA<WrongPasswordException>()),
    );
    expect(container.read(vaultControllerProvider), isA<VaultLocked>());
  });

  test('düzenleme ve silme', () async {
    await settledState(container);
    await controller().setUp('master-parola-123');
    final item = await controller().add(content);

    await controller()
        .edit(item, const PasswordContent(title: 'GitLab', password: 'x'));
    var state = container.read(vaultControllerProvider) as VaultUnlocked;
    expect(state.items.single.content.displayTitle, 'GitLab');

    await controller().delete(item.id);
    state = container.read(vaultControllerProvider) as VaultUnlocked;
    expect(state.items, isEmpty);
  });

  test('kilitliyken kayıt eklenemez', () async {
    await settledState(container);
    await controller().setUp('master-parola-123');
    controller().lock();
    expect(() => controller().add(content), throwsStateError);
  });

  group('biyometri', () {
    Future<void> setUpWithBiometrics() async {
      await settledState(container);
      await controller().setUp('master-parola-123');
      await controller().add(content);
      expect(await controller().enableBiometrics('master-parola-123'), isTrue);
    }

    test('açılır, kilitlenince durum korunur, biyometriyle açılır', () async {
      await setUpWithBiometrics();
      expect(
        (container.read(vaultControllerProvider) as VaultUnlocked)
            .biometricEnabled,
        isTrue,
      );

      controller().lock();
      final locked = container.read(vaultControllerProvider) as VaultLocked;
      expect(locked.biometricEnabled, isTrue);

      expect(await controller().unlockWithBiometrics(), isTrue);
      final state = container.read(vaultControllerProvider) as VaultUnlocked;
      expect(state.items.single.content.displayTitle, 'GitHub');
    });

    test('uygulama yeniden açılınca biyometri durumu okunur', () async {
      await setUpWithBiometrics();
      container.dispose();
      container = newContainer();
      final state = await settledState(container);
      expect((state as VaultLocked).biometricEnabled, isTrue);
    });

    test('doğrulama iptal edilirse kasa açılmaz', () async {
      await setUpWithBiometrics();
      controller().lock();
      biometric.succeeds = false;
      expect(await controller().unlockWithBiometrics(), isFalse);
      expect(container.read(vaultControllerProvider), isA<VaultLocked>());
    });

    test('açmak için doğru Master Password gerekir', () async {
      await settledState(container);
      await controller().setUp('master-parola-123');
      await expectLater(
        controller().enableBiometrics('yanlis-parola-123'),
        throwsA(isA<WrongPasswordException>()),
      );
      expect(biometric.prompts, 0);
    });

    test('cihazda biyometri yoksa açılamaz', () async {
      await settledState(container);
      await controller().setUp('master-parola-123');
      biometric.available = false;
      await expectLater(
        controller().enableBiometrics('master-parola-123'),
        throwsA(isA<BiometricUnavailableException>()),
      );
    });

    test('kapatılınca biyometriyle açılamaz', () async {
      await setUpWithBiometrics();
      await controller().disableBiometrics();
      controller().lock();
      expect(await controller().unlockWithBiometrics(), isFalse);
      expect(biometric.prompts, 1); // yalnızca etkinleştirirken
    });
  });

  group('Master Password değiştirme', () {
    test('yeni parola çalışır, eski çalışmaz, kayıtlar korunur', () async {
      await settledState(container);
      await controller().setUp('eski-parola-1234');
      await controller().add(content);

      await controller()
          .changeMasterPassword('eski-parola-1234', 'yeni-parola-1234');
      controller().lock();

      await expectLater(
        controller().unlock('eski-parola-1234'),
        throwsA(isA<WrongPasswordException>()),
      );
      await controller().unlock('yeni-parola-1234');
      expect(
        (container.read(vaultControllerProvider) as VaultUnlocked).items,
        hasLength(1),
      );
    });

    test('mevcut parola yanlışsa değişmez', () async {
      await settledState(container);
      await controller().setUp('eski-parola-1234');
      await expectLater(
        controller()
            .changeMasterPassword('yanlis-parola-12', 'yeni-parola-1234'),
        throwsA(isA<WrongPasswordException>()),
      );
      controller().lock();
      await controller().unlock('eski-parola-1234');
    });

    test('biyometri kapanır', () async {
      await settledState(container);
      await controller().setUp('eski-parola-1234');
      await controller().enableBiometrics('eski-parola-1234');
      await controller()
          .changeMasterPassword('eski-parola-1234', 'yeni-parola-1234');
      expect(
        (container.read(vaultControllerProvider) as VaultUnlocked)
            .biometricEnabled,
        isFalse,
      );
    });
  });

  group('yedekleme', () {
    const uid = 'kullanici-1';

    test('yedek alınır ve son yedek zamanı yenilenir', () async {
      await settledState(container);
      await controller().setUp('master-parola-123');
      await controller().add(content);
      expect(await container.read(lastBackupAtProvider.future), isNull);

      final createdAt = await controller().backup(uid);
      expect(backups.documents, contains(uid));
      expect(await container.read(lastBackupAtProvider.future), createdAt);
    });

    test('kilitliyken yedek alınamaz', () async {
      await settledState(container);
      await controller().setUp('master-parola-123');
      controller().lock();
      await expectLater(controller().backup(uid), throwsStateError);
      expect(backups.documents, isEmpty);
    });

    test('yeni cihazda geri yükleme kasayı kurar ve açar', () async {
      await settledState(container);
      await controller().setUp('master-parola-123');
      await controller().add(content);
      await controller().enableBiometrics('master-parola-123');
      await controller().backup(uid);
      container.dispose();
      await db.close();

      // Yeni telefon: boş depolama ve veritabanı, aynı bulut hesabı.
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      store = InMemorySecureStore();
      db = memoryDatabase();
      container = newContainer();
      expect(await settledState(container), isA<VaultNotSetUp>());

      final service = container.read(backupServiceProvider);
      final restored =
          await service.decrypt((await service.fetch(uid))!, 'master-parola-123');
      await controller().restore(restored);

      final state = container.read(vaultControllerProvider) as VaultUnlocked;
      expect(state.items.single.content.displayTitle, 'GitHub');
      expect(state.biometricEnabled, isFalse);

      // Kilitlenip aynı Master Password ile yeniden açılır.
      controller().lock();
      await controller().unlock('master-parola-123');
      expect(container.read(vaultControllerProvider), isA<VaultUnlocked>());
    });

    test('ağ hatasında kasa değişmez', () async {
      await settledState(container);
      await controller().setUp('master-parola-123');
      backups.nextError = const BackupException('Sunucuya ulaşılamadı.');
      await expectLater(
          controller().backup(uid), throwsA(isA<BackupException>()));
      expect(container.read(vaultControllerProvider), isA<VaultUnlocked>());
      expect(await container.read(lastBackupAtProvider.future), isNull);
    });
  });

  test('sıfırlama her şeyi siler', () async {
    await settledState(container);
    await controller().setUp('master-parola-123');
    await controller().add(content);
    controller().lock();

    await controller().reset();
    expect(container.read(vaultControllerProvider), isA<VaultNotSetUp>());
    expect(store.values, isEmpty);
    expect(await db.select(db.vaultItems).get(), isEmpty);
  });
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:securevault/data/app_database.dart';
import 'package:securevault/data/vault_key_store.dart';
import 'package:securevault/domain/vault_item.dart';
import 'package:securevault/features/vault/vault_controller.dart';

import '../support/fakes.dart';

void main() {
  late InMemorySecureStore store;
  late AppDatabase db;
  late ProviderContainer container;

  ProviderContainer newContainer() {
    final c = ProviderContainer(overrides: testOverrides(store: store, db: db));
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

import 'dart:async';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/vault_item.dart';
import 'providers.dart';

sealed class VaultState {
  const VaultState();
}

/// Kasanın kurulu olup olmadığı kontrol ediliyor.
final class VaultLoading extends VaultState {
  const VaultLoading();
}

final class VaultNotSetUp extends VaultState {
  const VaultNotSetUp();
}

final class VaultLocked extends VaultState {
  const VaultLocked();
}

final class VaultUnlocked extends VaultState {
  const VaultUnlocked(this.items);

  /// Çözülmüş kayıtlar; yalnızca kasa açıkken bellekte durur.
  final List<VaultItem> items;
}

final vaultControllerProvider =
    NotifierProvider<VaultController, VaultState>(VaultController.new);

/// Kasanın kilit durumu ve kayıtları (ADR-0006).
///
/// Kasa Anahtarı yalnızca bu sınıfta, yalnızca kasa açıkken tutulur.
/// Kilitlenince anahtar ve çözülmüş kayıtlar bellekten bırakılır.
class VaultController extends Notifier<VaultState> {
  SecretKey? _key;

  @override
  VaultState build() {
    ref.onDispose(() => _key = null);
    unawaited(Future.microtask(_init));
    return const VaultLoading();
  }

  Future<void> _init() async {
    final isSetUp = await ref.read(vaultKeyStoreProvider).isSetUp();
    if (!ref.mounted) return;
    state = isSetUp ? const VaultLocked() : const VaultNotSetUp();
  }

  /// İlk kurulum: Kasa Anahtarı oluşturulur ve kasa açılır.
  Future<void> setUp(String masterPassword) async {
    // Önce veritabanı açılır (dosya oluşur), sonra anahtar yazılır. Böylece
    // yarıda kalan bir kurulum, açılıştaki temizlik kuralıyla sıfırlanır.
    await ref.read(vaultRepositoryProvider).deleteAll();
    final key = await ref.read(vaultKeyStoreProvider).create(masterPassword);
    if (!ref.mounted) return;
    _key = key;
    state = const VaultUnlocked([]);
  }

  /// Parola yanlışsa WrongPasswordException fırlatır.
  Future<void> unlock(String masterPassword) async {
    final key = await ref.read(vaultKeyStoreProvider).unlock(masterPassword);
    final items = await ref.read(vaultRepositoryProvider).loadAll(key);
    if (!ref.mounted) return;
    _key = key;
    state = VaultUnlocked(items);
  }

  void lock() {
    if (state is! VaultUnlocked) return;
    _key = null;
    state = const VaultLocked();
  }

  /// Tüm kayıtları ve anahtarları kalıcı olarak siler.
  Future<void> reset() async {
    _key = null;
    await ref.read(vaultRepositoryProvider).deleteAll();
    await ref.read(vaultKeyStoreProvider).clear();
    if (!ref.mounted) return;
    state = const VaultNotSetUp();
  }

  Future<VaultItem> add(VaultContent content) async {
    final item =
        await ref.read(vaultRepositoryProvider).create(content, _requireKey());
    _setItems((items) => [...items, item]);
    return item;
  }

  Future<VaultItem> edit(VaultItem item, VaultContent content) async {
    final updated = await ref
        .read(vaultRepositoryProvider)
        .update(item, content, _requireKey());
    _setItems(
      (items) => [for (final i in items) i.id == item.id ? updated : i],
    );
    return updated;
  }

  Future<void> delete(String id) async {
    _requireKey();
    await ref.read(vaultRepositoryProvider).delete(id);
    _setItems((items) => [for (final i in items) if (i.id != id) i]);
  }

  SecretKey _requireKey() {
    final key = _key;
    if (key == null) throw StateError('Kasa kilitli.');
    return key;
  }

  /// İşlem sürerken kasa kilitlendiyse durumu değiştirmez.
  void _setItems(List<VaultItem> Function(List<VaultItem>) change) {
    final current = state;
    if (!ref.mounted || current is! VaultUnlocked) return;
    state = VaultUnlocked(change(current.items));
  }
}

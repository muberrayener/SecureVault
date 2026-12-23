import 'dart:async';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/backup_service.dart';
import '../../domain/vault_item.dart';
import '../account/account_providers.dart';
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
  const VaultLocked({this.biometricEnabled = false});

  final bool biometricEnabled;
}

final class VaultUnlocked extends VaultState {
  const VaultUnlocked(this.items, {this.biometricEnabled = false});

  /// Çözülmüş kayıtlar; yalnızca kasa açıkken bellekte durur.
  final List<VaultItem> items;
  final bool biometricEnabled;

  VaultUnlocked copyWith({List<VaultItem>? items, bool? biometricEnabled}) =>
      VaultUnlocked(
        items ?? this.items,
        biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      );
}

/// Cihazda biyometri yok veya kayıtlı parmak izi/yüz bulunmuyor.
class BiometricUnavailableException implements Exception {
  const BiometricUnavailableException();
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
    final keys = ref.read(vaultKeyStoreProvider);
    final isSetUp = await keys.isSetUp();
    final biometric = isSetUp && await keys.isBiometricEnabled();
    if (!ref.mounted) return;
    state = isSetUp
        ? VaultLocked(biometricEnabled: biometric)
        : const VaultNotSetUp();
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
    await _openWith(key);
  }

  /// Biyometri açık değilse, doğrulama iptal edilirse veya başarısız olursa
  /// false döner; kullanıcı Master Password ile devam eder.
  Future<bool> unlockWithBiometrics() async {
    final keys = ref.read(vaultKeyStoreProvider);
    if (!await keys.isBiometricEnabled()) return false;
    final ok = await ref
        .read(biometricAuthProvider)
        .authenticate('Kasanızın kilidini açın');
    if (!ok) return false;
    final key = await keys.readBiometricKey();
    if (key == null) return false;
    await _openWith(key);
    return true;
  }

  Future<void> _openWith(SecretKey key) async {
    final items = await ref.read(vaultRepositoryProvider).loadAll(key);
    final biometric =
        await ref.read(vaultKeyStoreProvider).isBiometricEnabled();
    if (!ref.mounted) return;
    _key = key;
    state = VaultUnlocked(items, biometricEnabled: biometric);
  }

  void lock() {
    final current = state;
    if (current is! VaultUnlocked) return;
    _key = null;
    state = VaultLocked(biometricEnabled: current.biometricEnabled);
  }

  /// Tüm kayıtları ve anahtarları kalıcı olarak siler.
  Future<void> reset() async {
    _key = null;
    await ref.read(vaultRepositoryProvider).deleteAll();
    await ref.read(vaultKeyStoreProvider).clear();
    if (!ref.mounted) return;
    state = const VaultNotSetUp();
  }

  /// Master Password doğrulanır, biyometrik doğrulama yapılır ve Kasa
  /// Anahtarı Keystore/Keychain'e yazılır (ADR-0008). Kullanıcı doğrulamayı
  /// iptal ederse false döner.
  Future<bool> enableBiometrics(String masterPassword) async {
    final current = _requireKey();
    final keys = ref.read(vaultKeyStoreProvider);
    // Yanlış parolada WrongPasswordException.
    await keys.unlock(masterPassword);
    final biometric = ref.read(biometricAuthProvider);
    if (!await biometric.isAvailable()) {
      throw const BiometricUnavailableException();
    }
    if (!await biometric.authenticate('Biyometrik kilit açmayı etkinleştirin')) {
      return false;
    }
    await keys.enableBiometric(current);
    _setUnlocked((s) => s.copyWith(biometricEnabled: true));
    return true;
  }

  Future<void> disableBiometrics() async {
    await ref.read(vaultKeyStoreProvider).disableBiometric();
    _setUnlocked((s) => s.copyWith(biometricEnabled: false));
  }

  /// Mevcut parola yanlışsa WrongPasswordException fırlatır. Biyometri
  /// kapatılır (veri_modeli.md, 8.5).
  Future<void> changeMasterPassword(String current, String newPassword) async {
    final key = _requireKey();
    final keys = ref.read(vaultKeyStoreProvider);
    await keys.unlock(current);
    await keys.changeMasterPassword(key, newPassword);
    _setUnlocked((s) => s.copyWith(biometricEnabled: false));
  }

  /// Açık kasanın şifreli kopyasını [uid] hesabına yükler (FR-22).
  Future<DateTime> backup(String uid) async {
    final createdAt =
        await ref.read(backupServiceProvider).backup(uid, _requireKey());
    ref.invalidate(lastBackupAtProvider);
    return createdAt;
  }

  /// Çözülmüş yedeği cihaza yazar ve kasayı yedekteki kayıtlarla açar
  /// (FR-23). Kurulmamış cihazda (yeni telefon) da çalışır. Biyometri
  /// kapatılır; kullanıcı isterse yeniden açar.
  Future<void> restore(RestoredVault vault) async {
    await ref.read(backupServiceProvider).apply(vault);
    ref.invalidate(lastBackupAtProvider);
    if (!ref.mounted) return;
    _key = vault.key;
    state = VaultUnlocked(vault.items);
  }

  Future<VaultItem> add(VaultContent content) async {
    final item =
        await ref.read(vaultRepositoryProvider).create(content, _requireKey());
    _setUnlocked((s) => s.copyWith(items: [...s.items, item]));
    return item;
  }

  Future<VaultItem> edit(VaultItem item, VaultContent content) async {
    final updated = await ref
        .read(vaultRepositoryProvider)
        .update(item, content, _requireKey());
    _setUnlocked(
      (s) => s.copyWith(
        items: [for (final i in s.items) i.id == item.id ? updated : i],
      ),
    );
    return updated;
  }

  Future<void> delete(String id) async {
    _requireKey();
    await ref.read(vaultRepositoryProvider).delete(id);
    _setUnlocked(
      (s) => s.copyWith(items: [for (final i in s.items) if (i.id != id) i]),
    );
  }

  SecretKey _requireKey() {
    final key = _key;
    if (key == null) throw StateError('Kasa kilitli.');
    return key;
  }

  /// İşlem sürerken kasa kilitlendiyse durumu değiştirmez.
  void _setUnlocked(VaultUnlocked Function(VaultUnlocked) change) {
    final current = state;
    if (!ref.mounted || current is! VaultUnlocked) return;
    state = change(current);
  }
}

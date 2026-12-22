import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../passwords/password_form_screen.dart';
import '../passwords/password_list.dart';
import '../settings/settings_screen.dart';
import '../totp/totp_form_screen.dart';
import '../totp/totp_list.dart';
import '../vault/vault_controller.dart';
import '../wifi/wifi_form_screen.dart';
import '../wifi/wifi_list.dart';

/// Parolalar, TOTP ve Wi-Fi sekmeleri ile arama (FR-18).
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _search = TextEditingController();
  int _tab = 0;

  static const _addTooltips = ['Parola ekle', 'TOTP ekle', 'Wi-Fi ekle'];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _add() {
    final Widget form = switch (_tab) {
      0 => const PasswordFormScreen(),
      1 => const TotpFormScreen(),
      _ => const WifiFormScreen(),
    };
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => form));
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(vaultControllerProvider);
    final items = state is VaultUnlocked ? state.items : const <Never>[];
    final query = _search.text.trim();

    return Scaffold(
      appBar: AppBar(
        title: const Text('SecureVault'),
        actions: [
          IconButton(
            tooltip: 'Ayarlar',
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Kilitle',
            icon: const Icon(Icons.lock),
            onPressed: () =>
                ref.read(vaultControllerProvider.notifier).lock(),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SearchBar(
              controller: _search,
              hintText: 'Ara',
              leading: const Icon(Icons.search),
              trailing: [
                if (_search.text.isNotEmpty)
                  IconButton(
                    tooltip: 'Temizle',
                    icon: const Icon(Icons.clear),
                    onPressed: () => setState(_search.clear),
                  ),
              ],
              onChanged: (_) => setState(() {}),
            ),
          ),
        ),
      ),
      body: switch (_tab) {
        0 => PasswordList(items: items, query: query),
        1 => TotpList(items: items, query: query),
        _ => WifiList(items: items, query: query),
      },
      floatingActionButton: FloatingActionButton(
        tooltip: _addTooltips[_tab],
        onPressed: _add,
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.key), label: 'Parolalar'),
          NavigationDestination(icon: Icon(Icons.pin), label: 'TOTP'),
          NavigationDestination(icon: Icon(Icons.wifi), label: 'Wi-Fi'),
        ],
      ),
    );
  }
}

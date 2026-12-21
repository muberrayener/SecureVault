import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../passwords/password_form_screen.dart';
import '../passwords/password_list.dart';
import '../vault/vault_controller.dart';

/// Parolalar, TOTP ve Wi-Fi sekmeleri ile arama.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _search = TextEditingController();
  int _tab = 0;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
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
        1 => const _ComingSoon('TOTP kodları'),
        _ => const _ComingSoon('Wi-Fi kayıtları'),
      },
      floatingActionButton: _tab == 0
          ? FloatingActionButton(
              tooltip: 'Parola ekle',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PasswordFormScreen(),
                ),
              ),
              child: const Icon(Icons.add),
            )
          : null,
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

class _ComingSoon extends StatelessWidget {
  const _ComingSoon(this.feature);

  final String feature;

  @override
  Widget build(BuildContext context) {
    return Center(child: Text('$feature bir sonraki aşamada eklenecek.'));
  }
}

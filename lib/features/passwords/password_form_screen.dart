import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/vault_item.dart';
import '../vault/vault_controller.dart';
import 'password_generator_sheet.dart';

/// Parola kaydı ekleme ve düzenleme (FR-07, FR-08).
class PasswordFormScreen extends ConsumerStatefulWidget {
  const PasswordFormScreen({super.key, this.item});

  /// Düzenlenecek kayıt; null ise yeni kayıt.
  final VaultItem? item;

  @override
  ConsumerState<PasswordFormScreen> createState() =>
      _PasswordFormScreenState();
}

class _PasswordFormScreenState extends ConsumerState<PasswordFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _username;
  late final TextEditingController _password;
  late final TextEditingController _url;
  late final TextEditingController _note;
  bool _obscure = true;
  bool _busy = false;

  bool get _isEdit => widget.item != null;

  @override
  void initState() {
    super.initState();
    final c = widget.item?.content as PasswordContent?;
    _title = TextEditingController(text: c?.title);
    _username = TextEditingController(text: c?.username);
    _password = TextEditingController(text: c?.password);
    _url = TextEditingController(text: c?.url);
    _note = TextEditingController(text: c?.note);
  }

  @override
  void dispose() {
    for (final c in [_title, _username, _password, _url, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _generate() async {
    final generated = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const PasswordGeneratorSheet(),
    );
    if (generated != null) {
      setState(() {
        _password.text = generated;
        _obscure = false;
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final content = PasswordContent(
      title: _title.text.trim(),
      username: _username.text.trim(),
      password: _password.text,
      url: _url.text.trim(),
      note: _note.text.trim(),
    );
    setState(() => _busy = true);
    try {
      final controller = ref.read(vaultControllerProvider.notifier);
      final item = widget.item;
      if (item == null) {
        await controller.add(content);
      } else {
        await controller.edit(item, content);
      }
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kayıt kaydedilemedi.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Parolayı düzenle' : 'Yeni parola'),
        actions: [
          TextButton(
            onPressed: _busy ? null : _save,
            child: const Text('Kaydet'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _textField(
              _title,
              'Başlık',
              PasswordContent.maxTitle,
              required: true,
              autofocus: !_isEdit,
            ),
            _textField(
              _username,
              'Kullanıcı adı',
              PasswordContent.maxUsername,
              keyboardType: TextInputType.emailAddress,
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: TextFormField(
                controller: _password,
                obscureText: _obscure,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: 'Parola',
                  border: const OutlineInputBorder(),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: _obscure ? 'Göster' : 'Gizle',
                        icon: Icon(_obscure
                            ? Icons.visibility
                            : Icons.visibility_off),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                      IconButton(
                        tooltip: 'Parola üret',
                        icon: const Icon(Icons.casino),
                        onPressed: _generate,
                      ),
                    ],
                  ),
                ),
                validator: (v) => checkLength(
                  v ?? '',
                  'Parola',
                  PasswordContent.maxPassword,
                  required: true,
                ),
              ),
            ),
            _textField(
              _url,
              'Web adresi',
              PasswordContent.maxUrl,
              keyboardType: TextInputType.url,
            ),
            _textField(
              _note,
              'Not',
              PasswordContent.maxNote,
              maxLines: 4,
            ),
          ],
        ),
      ),
    );
  }

  Widget _textField(
    TextEditingController controller,
    String label,
    int maxLength, {
    bool required = false,
    bool autofocus = false,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        autofocus: autofocus,
        maxLines: maxLines,
        keyboardType: keyboardType,
        autocorrect: false,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: (v) =>
            checkLength(v ?? '', label, maxLength, required: required),
      ),
    );
  }
}

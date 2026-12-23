import 'package:flutter/material.dart';

/// Bir parola sorar. Girilen parolayı, vazgeçilirse null döndürür.
Future<String?> showPasswordDialog(
  BuildContext context, {
  required String title,
  required String label,
  String? message,
  String? helperText,
  String confirmText = 'Devam',
  bool destructive = false,
}) =>
    showDialog<String>(
      context: context,
      builder: (_) => _PasswordDialog(
        title: title,
        label: label,
        message: message,
        helperText: helperText,
        confirmText: confirmText,
        destructive: destructive,
      ),
    );

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({
    required this.title,
    required this.label,
    required this.message,
    required this.helperText,
    required this.confirmText,
    required this.destructive,
  });

  final String title;
  final String label;
  final String? message;
  final String? helperText;
  final String confirmText;
  final bool destructive;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (_password.text.isNotEmpty) Navigator.pop(context, _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.message != null) ...[
            Text(widget.message!),
            const SizedBox(height: 16),
          ],
          TextField(
            controller: _password,
            obscureText: true,
            autofocus: true,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: widget.label,
              helperText: widget.helperText,
              helperMaxLines: 3,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          style: widget.destructive
              ? FilledButton.styleFrom(
                  backgroundColor: colors.error,
                  foregroundColor: colors.onError,
                )
              : null,
          onPressed: _submit,
          child: Text(widget.confirmText),
        ),
      ],
    );
  }
}

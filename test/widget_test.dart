import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:securevault/main.dart';

void main() {
  testWidgets('Uygulama açılır', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: SecureVaultApp()));
    expect(find.text('SecureVault'), findsOneWidget);
  });
}

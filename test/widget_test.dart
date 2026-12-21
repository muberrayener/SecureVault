import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:securevault/main.dart';

void main() {
  testWidgets('Uygulama açılır', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: SecureVaultApp()));
    expect(find.text('SecureVault'), findsOneWidget);
  });

  testWidgets('Uygulama ön planda değilken içerik gizlenir', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: SecureVaultApp()));
    expect(find.byIcon(Icons.lock), findsNothing);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.byIcon(Icons.lock), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.byIcon(Icons.lock), findsNothing);
  });
}

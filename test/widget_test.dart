// Basic widget test for the Catrin & Abi BSL app.

import 'package:catrin_abi_bsl/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Offline stand-in for Supabase auth: already signed in as a guest, with no
/// auth events and no network calls. Anything else the app asks of it throws
/// (via [Fake]), so a test can't silently reach the real backend.
class _FakeAuth extends Fake implements GoTrueClient {
  @override
  Stream<AuthState> get onAuthStateChange => const Stream.empty();

  @override
  User? get currentUser => const User(
    id: 'test-guest',
    appMetadata: {},
    userMetadata: {},
    aud: 'authenticated',
    createdAt: '2026-01-01T00:00:00Z',
    isAnonymous: true,
  );
}

void main() {
  testWidgets('App builds without errors', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(CatrinAbiApp(auth: _FakeAuth()));

    // Verify the app builds successfully
    expect(find.byType(CatrinAbiApp), findsOneWidget);

    // Tear down and let the splash screen's delay run out, so no timers are
    // left pending when the test ends.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
  });
}

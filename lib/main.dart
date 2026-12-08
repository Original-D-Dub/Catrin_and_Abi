import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'shared/services/audio_service.dart';
import 'shared/services/secure_auth_storage.dart';

/// Entry point for the Catrin & Abi BSL Learning App.
///
/// This app teaches children (ages 6-11) British Sign Language
/// finger-spelling through interactive games.
///
/// Features:
/// - Welcome screen with character introductions
/// - Card matching game (BSL signs to letters)
/// - Bilingual support (English/Welsh)
/// - Accessibility considerations for Deaf users
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Read the audio asset index in the background (not awaited), so sound
  // existence checks are ready before the first sound plays.
  AudioService.warmUpAssetIndex();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  await Supabase.initialize(
    url: 'https://dczagvdllqhzbiqljzfi.supabase.co',
    publishableKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImRjemFndmRsbHFoemJpcWxqemZpIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzU3MjEwNTMsImV4cCI6MjA5MTI5NzA1M30.-reWzVGeuc69wVDi9-PeLxjBFhxsGeKJPwjU9I5xV5U',
    // Keychain (iOS/macOS) / encrypted Keystore-backed (Android) session
    // storage, in place of the SDK's default plain SharedPreferences — the
    // JWT access token, refresh token, and PKCE code verifier stay
    // encrypted at rest.
    authOptions: FlutterAuthClientOptions(
      localStorage: SecureSessionStorage(),
      pkceAsyncStorage: SecurePkceStorage(),
    ),
  );

  runApp(const CatrinAbiApp());
}

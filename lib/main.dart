import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'firebase_options.dart';

import 'app.dart';
import 'core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase reads google-services.json (Android) / GoogleService-Info.plist (iOS).
  // If they are missing we show a setup screen instead of crashing.
  Object? firebaseError;
  try {
await Firebase.initializeApp(
  options: DefaultFirebaseOptions.currentPlatform,
);  } catch (e) {
    firebaseError = e;
  }

  runApp(
    firebaseError == null
        ? const ProviderScope(child: ResumeAiApp())
        : SetupRequiredApp(error: firebaseError),
  );
}

/// Shown only when Firebase is not configured yet.
class SetupRequiredApp extends StatelessWidget {
  const SetupRequiredApp({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ListView(
              children: [
                const Icon(Icons.settings_suggest_outlined, size: 48),
                const SizedBox(height: 16),
                Text('Firebase is not configured', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 12),
                const Text(
                  'Add your google-services.json (Android) or GoogleService-Info.plist (iOS) '
                  'and rebuild the app. Full steps are in README.md under "Firebase setup".',
                ),
                const SizedBox(height: 16),
                SelectableText('Details: $error', style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

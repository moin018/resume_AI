
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'firebase_options.dart';
import 'app.dart';
import 'core/theme/app_theme.dart';

// Emulator settings are OFF unless explicitly enabled when running Flutter.
const bool useFirebaseEmulators = bool.fromEnvironment(
  'USE_FIREBASE_EMULATORS',
  defaultValue: false,
);

const String emulatorHost = String.fromEnvironment(
  'FIREBASE_EMULATOR_HOST',
  defaultValue: '127.0.0.1',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  Object? firebaseError;

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    if (useFirebaseEmulators) {
      await FirebaseAuth.instance.useAuthEmulator(emulatorHost, 9099);

      FirebaseFirestore.instance.useFirestoreEmulator(
        emulatorHost,
        8080,
      );

      FirebaseFunctions.instanceFor(region: 'us-central1')
          .useFunctionsEmulator(emulatorHost, 5001);

      debugPrint('Connected to Firebase emulators at $emulatorHost');
    }
  } catch (e) {
    firebaseError = e;
  }

  runApp(
    firebaseError == null
        ? const ProviderScope(child: ResumeAiApp())
        : SetupRequiredApp(error: firebaseError),
  );
}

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
                Text(
                  'Firebase is not configured',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Add your Firebase configuration and rebuild the app. '
                  'Full steps are in README.md under "Firebase setup".',
                ),
                const SizedBox(height: 16),
                SelectableText(
                  'Details: $error',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

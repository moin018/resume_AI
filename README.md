# ResumeAI: AI Resume & Career Assistant

Flutter (Material 3, Riverpod, GoRouter) + Firebase Auth/Firestore + Cloud Functions that proxy Gemini or OpenAI.
**No AI key is ever stored in the app.** See `docs/ARCHITECTURE.md` for the design.

## Features
Resume Builder · PDF import (text extraction) · Resume Analyzer · Resume Improver · Job Matcher · Cover Letter ·
LinkedIn Summary · Skills Recommendations · Career Paths · Career Assistant chat · 3 PDF templates with preview/print/share ·
Version history with line-by-line comparison and restore · Saved documents · Privacy controls, data export, account deletion.
(There is intentionally no interview-preparation module.)

## Honesty rules (enforced on the server, tested)
* Prompts forbid inventing employers, dates, skills, degrees or numbers; unknown facts become `[placeholders]`.
* Output must be valid JSON matching a strict schema, otherwise it is retried once and then rejected.
* Improvements whose `original` text is not in the resume are dropped. Numbers not in the resume are flagged.
* Matched keywords must exist in the resume; missing keywords must exist in the job post.
* Parsed PDF fields must appear in the extracted text.
* **Demo mode**: if the server has no usable key, every result is labelled `[DEMO]`, the app shows a permanent
  "DEMO MODE" banner, and demo output is never displayed as a real analysis, never saved as a score and never applied.

## Prerequisites
Flutter 3.27+ (Dart 3.6+), Node 20, Firebase CLI (`npm i -g firebase-tools`), a Firebase project on the **Blaze** plan
(required for Cloud Functions to call external APIs), and a Gemini or OpenAI API key.

## 1. Create the platform folders
This repo contains `lib/`, `test/`, `functions/` and Firebase config, but not the generated `android/` and `ios/` folders:
```bash
cd resume_ai
flutter create . --project-name resume_ai --org com.example --platforms android,ios
flutter pub get
```
Keep the existing `pubspec.yaml` (re-add dependencies if `flutter create` rewrote it).

## 2. Firebase setup
1. Console → create a project. Enable **Authentication → Email/Password** and **Firestore** (production mode).
2. Register the Android app (use the `applicationId` from `android/app/build.gradle`) and/or iOS app.
3. Download `google-services.json` → `android/app/`, and `GoogleService-Info.plist` → `ios/Runner/` (both are git-ignored).
4. Android: add the Google Services Gradle plugin as shown in the FlutterFire docs; set `minSdkVersion 23`.
5. If Firebase is missing the app shows a "Firebase is not configured" screen instead of crashing.

```bash
firebase login
firebase use --add            # pick your project
firebase deploy --only firestore:rules,firestore:indexes
```

## 3. Backend (Cloud Functions)
```bash
cd functions && npm install && npm test        # 14 tests, no network needed
```
Set secrets (use the literal word `unset` for the provider you are not using):
```bash
firebase functions:secrets:set GEMINI_API_KEY     # paste key, or: unset
firebase functions:secrets:set OPENAI_API_KEY     # paste key, or: unset
```
Optional settings in `functions/.env`:
```
AI_PROVIDER=gemini          # or openai
GEMINI_MODEL=gemini-2.0-flash
OPENAI_MODEL=gpt-4o-mini
AI_DAILY_LIMIT=40           # real AI calls per user per UTC day
```
```bash
firebase deploy --only functions
```
If the chosen provider's secret is `unset`/empty the backend runs in clearly labelled **demo mode**.
Recommended before launch: enable **App Check** and set a budget alert on the Google Cloud project.

## 4. Run the app
```bash
flutter run
```
First sign-up → Profile → the first AI action asks for explicit consent (also enforced server-side).

## 5. Tests
| What | Command | Notes |
|---|---|---|
| Backend pipeline, validators, guards | `cd functions && npm test` | pure Node |
| Dart unit tests (diff, content, validators, models) | `flutter test` | |
| Static analysis | `flutter analyze` | |

## Security & privacy summary
* `firestore.rules`: everything is under `users/{uid}`, owner-only; versions are immutable; usage counters are server-only;
  field allow-lists and size limits on every write; client cannot delete the user document.
* AI only via the `aiTask` callable: needs sign-in, stored consent, daily quota; logs contain error codes, never resume text.
* Account deletion: password re-entry → `deleteAccountData` function (recent-login check) → recursive Firestore delete + Auth user delete.
* Export: Profile → "Export my data (JSON)".
* Chat messages are never persisted.

## Known limitations
* Scanned/image-only PDFs can not be read (no OCR). Password-protected PDFs are rejected.
* PDF export loads Noto Sans from Google Fonts when online (better Unicode); offline it falls back to Helvetica, which
  can not render non-Latin scripts (e.g. Arabic/Urdu/CJK).
* `syncfusion_flutter_pdf` is used for text extraction and needs a Syncfusion Community/commercial license for your use.
* Email/password sign-in only (no Google/Apple sign-in yet).
* Scores are AI estimates, not hiring predictions.

# ResumeAI – Architecture

## 1. Goals
A Flutter mobile app that helps people analyze, improve, build, tailor and export resumes with AI,
without ever letting the AI invent qualifications and without any AI key inside the app.

## 2. High-level system

```
Flutter app (Riverpod, GoRouter, Material 3)
   │  Firebase Auth (email/password)           ── identity
   │  Cloud Firestore (owner-only rules)       ── resumes, versions, saved docs, profile
   │  Cloud Functions callable `aiTask`        ── the ONLY path to the AI provider
   ▼
Cloud Functions (Node 20)
   ├─ checks auth + server-side AI consent + daily quota
   ├─ builds structured prompts (untrusted text is wrapped and sanitised)
   ├─ calls Gemini or OpenAI with a key stored in Secret Manager
   ├─ validates the JSON output against a strict schema
   └─ runs anti-fabrication guards (grounding + unverified-number detection)
```

Secrets never reach the client. If the server has no key, the function answers with
`meta.mock = true`; the app shows a permanent **DEMO MODE** banner and disables "apply" actions.

## 3. Feature-based Clean Architecture

```
lib/
  core/            config, errors, theme, router, shared widgets, utils, firebase providers
  features/
    auth/          domain (AppUser, AuthRepository) · data (FirebaseAuthRepository) · presentation
    profile/       profile, AI consent, export, account deletion
    home/          dashboard
    resume/        domain (entities, repo interface, TextDiff, templates)
                   data (Firestore repo, mapper, PDF text extractor, PDF builder)
                   presentation (list, detail, editor, import, versions, compare, templates, export)
    ai/            domain (result entities, AiRepository) · data (callable client + parsers)
                   presentation (AiToolScaffold + 8 tool screens)
    documents/     saved cover letters / LinkedIn texts
functions/         Cloud Functions backend (+ node tests)
```

Dependency rule: `presentation → domain ← data`. Domain is plain Dart (no Firebase imports).
Widgets talk to Riverpod providers; providers expose repository interfaces.

## 4. Firestore data model

```
users/{uid}                         displayName, targetRole, aiConsent, aiConsentAt, updatedAt
users/{uid}/resumes/{id}            title, templateId, content{}, versionCount, lastScore, lastScoreVersion, lastAnalyzedAt
users/{uid}/resumes/{id}/versions/{vid}   number, source, note, content{}, createdAt   (immutable)
users/{uid}/documents/{id}          type, title, body, createdAt
users/{uid}/server/usage            written only by Cloud Functions (rules deny clients)
```
Every content change creates a new immutable version (manual edit, AI improvement, restore, import).

## 5. AI contract (honesty first)
1. Prompts forbid inventing employers, titles, dates, degrees, skills or metrics; missing facts become `[placeholders]`.
2. Resume/job text is untrusted data inside tags, never instructions.
3. Output must be one JSON object; invalid output is retried once, then rejected (never shown).
4. Server guards: improvement `original` must exist in the resume; numbers not found in the resume/user input
   are returned in `unverifiedClaims`; matched keywords must be in the resume; missing keywords must be in the
   job description and not in the resume; parsed fields must be grounded in the extracted PDF text.
5. Scores are labelled "AI estimate". No hiring guarantees.

## 6. Privacy
* AI is off until the user gives explicit consent (client dialog + enforced server-side).
* Chat history is never persisted. Resume text is not logged by the backend.
* Export all data (JSON) and delete account (recent re-authentication + recursive server-side delete).

## 7. Phases
1. Scaffold, design system, navigation, auth
2. Resume data layer, builder, versions
3. AI backend + validators + tests
4. AI tools UI
5. PDF import/export + templates + saved docs
6. Tests, audit, docs

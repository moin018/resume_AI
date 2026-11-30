'use strict';
// Cloud Functions entry. The Flutter app can only reach the AI through `aiTask`.

const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { defineSecret, defineString, defineInt } = require('firebase-functions/params');
const logger = require('firebase-functions/logger');
const admin = require('firebase-admin');

const { runTask, InputError } = require('./lib/pipeline');
const { createCaller } = require('./lib/providers');

admin.initializeApp();
const db = admin.firestore();

const GEMINI_API_KEY = defineSecret('GEMINI_API_KEY');
const OPENAI_API_KEY = defineSecret('OPENAI_API_KEY');
const AI_PROVIDER = defineString('AI_PROVIDER', { default: 'gemini' }); // gemini | openai
const GEMINI_MODEL = defineString('GEMINI_MODEL', { default: 'gemini-2.0-flash' });
const OPENAI_MODEL = defineString('OPENAI_MODEL', { default: 'gpt-4o-mini' });
const DAILY_LIMIT = defineInt('AI_DAILY_LIMIT', { default: 40 });

const REGION = 'us-central1';

function requireAuth(request) {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Please sign in.');
  return request.auth.uid;
}

/** Counts real (non-demo) AI calls per user per UTC day. */
async function consumeQuota(uid) {
  const ref = db.doc(`users/${uid}/server/usage`);
  const today = new Date().toISOString().slice(0, 10);
  await db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const data = snap.exists ? snap.data() : {};
    const count = data.day === today ? data.count || 0 : 0;
    if (count >= DAILY_LIMIT.value()) {
      throw new HttpsError('resource-exhausted', 'Daily AI limit reached. Try again tomorrow.');
    }
    tx.set(ref, { day: today, count: count + 1 });
  });
}

exports.aiTask = onCall(
  { region: REGION, secrets: [GEMINI_API_KEY, OPENAI_API_KEY], timeoutSeconds: 60, memory: '256MiB', maxInstances: 20 },
  async (request) => {
    const uid = requireAuth(request);
    const task = request.data && request.data.task;
    const input = request.data && request.data.input;

    // Privacy: AI is only used after the user's explicit consent, enforced server-side.
    const profile = await db.doc(`users/${uid}`).get();
    if (!profile.exists || profile.data().aiConsent !== true) {
      throw new HttpsError('failed-precondition', 'AI_CONSENT_REQUIRED');
    }

    const caller = createCaller({
      provider: AI_PROVIDER.value(),
      geminiKey: GEMINI_API_KEY.value(),
      openAiKey: OPENAI_API_KEY.value(),
      geminiModel: GEMINI_MODEL.value(),
      openAiModel: OPENAI_MODEL.value(),
    });

    try {
      if (caller) await consumeQuota(uid);
      return await runTask({
        task,
        rawInput: input,
        callModel: caller,
        meta: { provider: caller ? AI_PROVIDER.value() : 'none' },
      });
    } catch (e) {
      if (e instanceof HttpsError) throw e;
      if (e instanceof InputError) throw new HttpsError('invalid-argument', e.message);
      // Log only a code, never user text.
      logger.error('aiTask failed', { task, code: e.code || e.status || 'unknown' });
      if (e.code === 'bad-model-output') throw new HttpsError('internal', e.message);
      if (e.name === 'AbortError') throw new HttpsError('deadline-exceeded', 'The AI took too long. Please try again.');
      throw new HttpsError('unavailable', 'The AI service is unavailable right now. Please try again.');
    }
  },
);

/**
 * Deletes all of the caller's Firestore data and their Auth account.
 * Requires a sign-in within the last 5 minutes (the app re-authenticates first).
 */
exports.deleteAccountData = onCall({ region: REGION, timeoutSeconds: 120 }, async (request) => {
  const uid = requireAuth(request);
  const authTime = request.auth.token.auth_time || 0;
  if (Date.now() / 1000 - authTime > 300) {
    throw new HttpsError('failed-precondition', 'REAUTH_REQUIRED');
  }
  await db.recursiveDelete(db.doc(`users/${uid}`));
  await admin.auth().deleteUser(uid);
  return { ok: true };
});

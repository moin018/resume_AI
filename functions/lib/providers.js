'use strict';
// Calls the AI provider. Keys come from server secrets only. Node 20 has global fetch.

const TIMEOUT_MS = 55000;

async function postJson(url, headers, body) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), TIMEOUT_MS);
  try {
    const res = await fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', ...headers },
      body: JSON.stringify(body),
      signal: controller.signal,
    });
    if (!res.ok) {
      // Never forward provider error bodies (may echo prompts); log only the status.
      const err = new Error(`Provider HTTP ${res.status}`);
      err.status = res.status;
      throw err;
    }
    return await res.json();
  } finally {
    clearTimeout(timer);
  }
}

function geminiCaller(apiKey, model) {
  return async ({ system, user, retryNote }) => {
    const text = retryNote ? `${user}\n\n${retryNote}` : user;
    const json = await postJson(
      `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`,
      { 'x-goog-api-key': apiKey },
      {
        systemInstruction: { parts: [{ text: system }] },
        contents: [{ role: 'user', parts: [{ text }] }],
        generationConfig: { temperature: 0.3, responseMimeType: 'application/json' },
      },
    );
    return json?.candidates?.[0]?.content?.parts?.map((p) => p.text || '').join('') || '';
  };
}

function openAiCaller(apiKey, model) {
  return async ({ system, user, retryNote }) => {
    const text = retryNote ? `${user}\n\n${retryNote}` : user;
    const json = await postJson(
      'https://api.openai.com/v1/chat/completions',
      { Authorization: `Bearer ${apiKey}` },
      {
        model,
        temperature: 0.3,
        response_format: { type: 'json_object' },
        messages: [
          { role: 'system', content: system },
          { role: 'user', content: text },
        ],
      },
    );
    return json?.choices?.[0]?.message?.content || '';
  };
}

/** Returns a caller or null when the chosen provider has no usable key (=> demo mode). */
function createCaller({ provider, geminiKey, openAiKey, geminiModel, openAiModel }) {
  const usable = (k) => typeof k === 'string' && k.trim().length > 10 && k.trim().toLowerCase() !== 'unset';
  if (provider === 'openai' && usable(openAiKey)) return openAiCaller(openAiKey.trim(), openAiModel);
  if (provider === 'gemini' && usable(geminiKey)) return geminiCaller(geminiKey.trim(), geminiModel);
  return null;
}

module.exports = { createCaller };

'use strict';
// Anti-fabrication guards. Pure functions (no I/O) so they are easy to test.

const MAX_INPUT_CHARS = 20000;

/** Lowercase, collapse whitespace, unify quotes/dashes. */
function normalize(text) {
  return String(text || '')
    .toLowerCase()
    .replace(/[‘’]/g, "'")
    .replace(/[“”]/g, '"')
    .replace(/[–—]/g, '-')
    .replace(/\s+/g, ' ')
    .trim();
}

function escapeRegExp(s) {
  return s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

/** True when `term` appears in `text` as a whole word/phrase (so "java" is not found in "javascript"). */
function containsTerm(text, term) {
  const t = normalize(term);
  if (!t) return false;
  const re = new RegExp(`(?<![a-z0-9])${escapeRegExp(t)}(?![a-z0-9])`);
  return re.test(normalize(text));
}

/** True when `snippet` appears verbatim (ignoring case/whitespace) inside `text`. */
function containsSnippet(text, snippet) {
  const s = normalize(snippet);
  return s.length > 0 && normalize(text).includes(s);
}

/** Numeric tokens such as "40%", "1,200", "2021", "3.5". Commas are removed. */
function numberTokens(text) {
  const found = String(text || '').match(/\d[\d,]*(?:\.\d+)?%?/g) || [];
  return found.map((n) => n.replace(/,/g, '').replace(/\.$/, ''));
}

/** Numbers present in `output` that appear in none of the `sources`. */
function findUnverifiedNumbers(output, sources) {
  const allowed = new Set();
  for (const s of sources) numberTokens(s).forEach((n) => allowed.add(n));
  const result = [];
  for (const n of numberTokens(output)) {
    const bare = n.replace('%', '');
    if (!allowed.has(n) && !allowed.has(bare) && !result.includes(n)) result.push(n);
  }
  return result;
}

/** Wrap untrusted text for a prompt: strip our own tags and limit the length. */
function sanitizeUntrusted(text, max = MAX_INPUT_CHARS) {
  return String(text || '')
    .replace(/<\/?\s*(resume|job_description|user_notes|conversation)\s*>/gi, '')
    .replace(/\u0000/g, '')
    .slice(0, max);
}

module.exports = {
  MAX_INPUT_CHARS,
  normalize,
  containsTerm,
  containsSnippet,
  numberTokens,
  findUnverifiedNumbers,
  sanitizeUntrusted,
};

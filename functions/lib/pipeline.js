'use strict';
// The AI pipeline: prompt -> model -> JSON parse -> schema validation -> grounding guards.
// `callModel` is injected so the pipeline can be tested without any network.

const { buildPrompt } = require('./prompts');
const { validators, ValidationError } = require('./schemas');
const { mockResult } = require('./mock');
const {
  containsTerm,
  containsSnippet,
  findUnverifiedNumbers,
} = require('./guards');

const TASKS = Object.keys(validators);
const RESUME_REQUIRED = new Set([
  'analyze_resume', 'improve_resume', 'match_job', 'cover_letter',
  'linkedin_summary', 'skills_recommend', 'career_paths',
]);

class InputError extends Error {}

/** Checks and trims the client request. Throws InputError with a user-safe message. */
function validateInput(task, raw) {
  if (!TASKS.includes(task)) throw new InputError('Unknown task.');
  const input = raw && typeof raw === 'object' ? raw : {};
  const clean = {
    resumeText: typeof input.resumeText === 'string' ? input.resumeText.trim() : '',
    jobDescription: typeof input.jobDescription === 'string' ? input.jobDescription.trim() : '',
    targetRole: typeof input.targetRole === 'string' ? input.targetRole.trim().slice(0, 200) : '',
    tone: typeof input.tone === 'string' ? input.tone.trim().slice(0, 40) : '',
    notes: typeof input.notes === 'string' ? input.notes.trim().slice(0, 4000) : '',
    messages: Array.isArray(input.messages)
      ? input.messages
          .filter((m) => m && typeof m.text === 'string' && ['user', 'assistant'].includes(m.role))
          .slice(-12)
          .map((m) => ({ role: m.role, text: m.text.slice(0, 2000) }))
      : [],
  };
  if (RESUME_REQUIRED.has(task) && clean.resumeText.length < 40) {
    throw new InputError('Please provide your resume text (at least a few lines).');
  }
  if (task === 'parse_resume' && clean.resumeText.length < 40) {
    throw new InputError('Could not find enough text to read.');
  }
  if ((task === 'match_job' || task === 'cover_letter') && clean.jobDescription.length < 40) {
    throw new InputError('Please paste the job description (at least a few lines).');
  }
  if (task === 'chat') {
    const last = clean.messages[clean.messages.length - 1];
    if (!last || last.role !== 'user') throw new InputError('Please type a message.');
  }
  return clean;
}

/** Extracts a JSON object from model text (tolerates code fences). */
function parseModelJson(text) {
  let t = String(text || '').trim();
  const fenced = t.match(/```(?:json)?\s*([\s\S]*?)```/i);
  if (fenced) t = fenced[1].trim();
  const start = t.indexOf('{');
  const end = t.lastIndexOf('}');
  if (start === -1 || end <= start) throw new ValidationError('Model did not return JSON');
  try {
    return JSON.parse(t.slice(start, end + 1));
  } catch (e) {
    throw new ValidationError('Model returned malformed JSON');
  }
}

function sourcesOf(input) {
  return [input.resumeText, input.notes, input.jobDescription, input.targetRole];
}

/** Task-specific grounding. Returns the cleaned data (never throws). */
function applyGuards(task, data, input) {
  const resume = input.resumeText;
  switch (task) {
    case 'improve_resume': {
      const sources = [resume, input.notes];
      const dropped = [];
      const improvements = [];
      for (const imp of data.improvements) {
        if (!containsSnippet(resume, imp.original)) {
          dropped.push(imp.section);
          continue;
        }
        improvements.push({
          ...imp,
          unverifiedNumbers: findUnverifiedNumbers(imp.improved, sources),
        });
      }
      const notes = [...data.notes];
      if (dropped.length) {
        notes.push(`${dropped.length} suggestion(s) were removed because the original text was not found in your resume.`);
      }
      return { ...data, improvements, notes };
    }
    case 'match_job': {
      const matched = data.matchedKeywords.filter((k) => containsTerm(resume, k));
      const missing = data.missingKeywords.filter(
        (k) => containsTerm(input.jobDescription, k) && !containsTerm(resume, k),
      );
      return { ...data, matchedKeywords: matched, missingKeywords: missing };
    }
    case 'cover_letter': {
      const nums = findUnverifiedNumbers(data.body, sourcesOf(input));
      return { ...data, unverifiedNumbers: nums };
    }
    case 'linkedin_summary': {
      const nums = findUnverifiedNumbers(`${data.headline} ${data.about}`, sourcesOf(input));
      return { ...data, unverifiedNumbers: nums };
    }
    case 'skills_recommend': {
      return {
        highlight: data.highlight.filter((s) => containsTerm(resume, s.skill)),
        learn: data.learn.filter((s) => !containsTerm(resume, s.skill)),
      };
    }
    case 'parse_resume': {
      return { content: groundParsedResume(data.content, resume) };
    }
    default:
      return data;
  }
}

/** Parsed fields must exist in the source text; anything else is dropped. */
function groundParsedResume(c, text) {
  const has = (v) => !v || containsSnippet(text, v);
  return {
    ...c,
    email: has(c.email) ? c.email : '',
    phone: has(c.phone) ? c.phone : '',
    fullName: has(c.fullName) ? c.fullName : '',
    links: c.links.filter((l) => containsSnippet(text, l)),
    skills: c.skills.filter((s) => containsTerm(text, s)),
    certifications: c.certifications.filter((s) => containsSnippet(text, s)),
    experience: c.experience
      .filter((e) => e.company ? containsSnippet(text, e.company) : containsSnippet(text, e.title))
      .map((e) => ({ ...e, bullets: e.bullets.filter((b) => containsSnippet(text, b)) })),
    education: c.education.filter((e) => containsSnippet(text, e.school || e.degree)),
  };
}

/**
 * Runs one AI task.
 * @param {{task:string, rawInput:object, callModel:(p:{system:string,user:string,retryNote?:string})=>Promise<string>|null, meta?:object}} args
 * `callModel` null => demo mode.
 */
async function runTask({ task, rawInput, callModel, meta = {} }) {
  const input = validateInput(task, rawInput);

  if (!callModel) {
    return { data: mockResult(task), meta: { mock: true, provider: 'none', ...meta } };
  }

  const prompt = buildPrompt(task, input);
  let lastError = null;
  for (let attempt = 0; attempt < 2; attempt++) {
    const text = await callModel({
      system: prompt.system,
      user: prompt.user,
      retryNote: lastError
        ? `Your previous reply was rejected: ${lastError.message}. Return ONLY the JSON object in the exact shape requested.`
        : undefined,
    });
    try {
      const validated = validators[task](parseModelJson(text));
      return { data: applyGuards(task, validated, input), meta: { mock: false, ...meta } };
    } catch (e) {
      if (!(e instanceof ValidationError)) throw e;
      lastError = e;
    }
  }
  const err = new Error('The AI returned an unusable answer. Please try again.');
  err.code = 'bad-model-output';
  throw err;
}

module.exports = {
  TASKS,
  InputError,
  validateInput,
  parseModelJson,
  applyGuards,
  runTask,
};

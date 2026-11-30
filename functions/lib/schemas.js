'use strict';
// Strict validation of model output. Anything that does not fit is rejected, never shown.

class ValidationError extends Error {}

function fail(msg) {
  throw new ValidationError(msg);
}

function obj(v, path) {
  if (v === null || typeof v !== 'object' || Array.isArray(v)) fail(`${path} must be an object`);
  return v;
}

function str(v, path, max = 2000, { optional = false } = {}) {
  if (v === undefined || v === null) {
    if (optional) return '';
    fail(`${path} is required`);
  }
  if (typeof v !== 'string') fail(`${path} must be a string`);
  return v.trim().slice(0, max);
}

function int(v, path, min, max) {
  const n = typeof v === 'string' ? Number(v) : v;
  if (typeof n !== 'number' || !Number.isFinite(n)) fail(`${path} must be a number`);
  return Math.min(max, Math.max(min, Math.round(n)));
}

function arr(v, path, maxItems = 30, { optional = false } = {}) {
  if (v === undefined || v === null) {
    if (optional) return [];
    fail(`${path} is required`);
  }
  if (!Array.isArray(v)) fail(`${path} must be an array`);
  return v.slice(0, maxItems);
}

function strArr(v, path, maxItems = 30, maxLen = 400, opts = {}) {
  return arr(v, path, maxItems, opts)
    .map((x, i) => str(x, `${path}[${i}]`, maxLen))
    .filter((x) => x.length > 0);
}

function nonEmpty(s, path) {
  if (!s) fail(`${path} must not be empty`);
  return s;
}

// ---- shared resume content shape (also used by the Flutter app) ----
function resumeContent(v, path = 'content') {
  const c = obj(v, path);
  return {
    fullName: str(c.fullName, `${path}.fullName`, 120, { optional: true }),
    email: str(c.email, `${path}.email`, 160, { optional: true }),
    phone: str(c.phone, `${path}.phone`, 40, { optional: true }),
    location: str(c.location, `${path}.location`, 120, { optional: true }),
    headline: str(c.headline, `${path}.headline`, 160, { optional: true }),
    links: strArr(c.links, `${path}.links`, 10, 200, { optional: true }),
    summary: str(c.summary, `${path}.summary`, 2000, { optional: true }),
    experience: arr(c.experience, `${path}.experience`, 20, { optional: true }).map((e, i) => {
      const p = `${path}.experience[${i}]`;
      obj(e, p);
      return {
        company: str(e.company, `${p}.company`, 160, { optional: true }),
        title: str(e.title, `${p}.title`, 160, { optional: true }),
        location: str(e.location, `${p}.location`, 120, { optional: true }),
        start: str(e.start, `${p}.start`, 40, { optional: true }),
        end: str(e.end, `${p}.end`, 40, { optional: true }),
        current: e.current === true,
        bullets: strArr(e.bullets, `${p}.bullets`, 15, 500, { optional: true }),
      };
    }),
    education: arr(c.education, `${path}.education`, 10, { optional: true }).map((e, i) => {
      const p = `${path}.education[${i}]`;
      obj(e, p);
      return {
        school: str(e.school, `${p}.school`, 160, { optional: true }),
        degree: str(e.degree, `${p}.degree`, 160, { optional: true }),
        field: str(e.field, `${p}.field`, 160, { optional: true }),
        start: str(e.start, `${p}.start`, 40, { optional: true }),
        end: str(e.end, `${p}.end`, 40, { optional: true }),
      };
    }),
    skills: strArr(c.skills, `${path}.skills`, 60, 60, { optional: true }),
    projects: arr(c.projects, `${path}.projects`, 15, { optional: true }).map((e, i) => {
      const p = `${path}.projects[${i}]`;
      obj(e, p);
      return {
        name: str(e.name, `${p}.name`, 160, { optional: true }),
        description: str(e.description, `${p}.description`, 800, { optional: true }),
        link: str(e.link, `${p}.link`, 200, { optional: true }),
      };
    }),
    certifications: strArr(c.certifications, `${path}.certifications`, 20, 160, { optional: true }),
  };
}

const validators = {
  analyze_resume(v) {
    const o = obj(v, 'result');
    return {
      score: int(o.score, 'score', 0, 100),
      summary: nonEmpty(str(o.summary, 'summary', 1200), 'summary'),
      strengths: strArr(o.strengths, 'strengths', 8),
      weaknesses: strArr(o.weaknesses, 'weaknesses', 8),
      sections: arr(o.sections, 'sections', 12, { optional: true }).map((s, i) => {
        obj(s, `sections[${i}]`);
        return {
          name: str(s.name, `sections[${i}].name`, 80),
          score: int(s.score, `sections[${i}].score`, 0, 100),
          feedback: str(s.feedback, `sections[${i}].feedback`, 600),
        };
      }),
      atsIssues: strArr(o.atsIssues, 'atsIssues', 10, 400, { optional: true }),
      suggestions: strArr(o.suggestions, 'suggestions', 10),
    };
  },

  improve_resume(v) {
    const o = obj(v, 'result');
    return {
      summary: str(o.summary, 'summary', 800, { optional: true }),
      improvements: arr(o.improvements, 'improvements', 15).map((s, i) => {
        obj(s, `improvements[${i}]`);
        return {
          section: str(s.section, `improvements[${i}].section`, 80),
          original: nonEmpty(str(s.original, `improvements[${i}].original`, 1200), `improvements[${i}].original`),
          improved: nonEmpty(str(s.improved, `improvements[${i}].improved`, 1200), `improvements[${i}].improved`),
          reason: str(s.reason, `improvements[${i}].reason`, 400, { optional: true }),
        };
      }),
      unverifiedClaims: strArr(o.unverifiedClaims, 'unverifiedClaims', 10, 300, { optional: true }),
      notes: strArr(o.notes, 'notes', 10, 300, { optional: true }),
    };
  },

  match_job(v) {
    const o = obj(v, 'result');
    return {
      matchScore: int(o.matchScore, 'matchScore', 0, 100),
      summary: nonEmpty(str(o.summary, 'summary', 1000), 'summary'),
      matchedKeywords: strArr(o.matchedKeywords, 'matchedKeywords', 40, 60),
      missingKeywords: strArr(o.missingKeywords, 'missingKeywords', 40, 60),
      recommendations: strArr(o.recommendations, 'recommendations', 10),
    };
  },

  cover_letter(v) {
    const o = obj(v, 'result');
    return {
      subject: str(o.subject, 'subject', 200, { optional: true }),
      body: nonEmpty(str(o.body, 'body', 5000), 'body'),
      placeholders: strArr(o.placeholders, 'placeholders', 15, 120, { optional: true }),
    };
  },

  linkedin_summary(v) {
    const o = obj(v, 'result');
    return {
      headline: str(o.headline, 'headline', 220),
      about: nonEmpty(str(o.about, 'about', 2600), 'about'),
      placeholders: strArr(o.placeholders, 'placeholders', 15, 120, { optional: true }),
    };
  },

  skills_recommend(v) {
    const o = obj(v, 'result');
    return {
      highlight: arr(o.highlight, 'highlight', 20).map((s, i) => {
        obj(s, `highlight[${i}]`);
        return {
          skill: nonEmpty(str(s.skill, `highlight[${i}].skill`, 60), `highlight[${i}].skill`),
          evidence: str(s.evidence, `highlight[${i}].evidence`, 300, { optional: true }),
        };
      }),
      learn: arr(o.learn, 'learn', 20).map((s, i) => {
        obj(s, `learn[${i}]`);
        const p = String(s.priority || 'medium').toLowerCase();
        return {
          skill: nonEmpty(str(s.skill, `learn[${i}].skill`, 60), `learn[${i}].skill`),
          reason: str(s.reason, `learn[${i}].reason`, 300, { optional: true }),
          priority: ['high', 'medium', 'low'].includes(p) ? p : 'medium',
        };
      }),
    };
  },

  career_paths(v) {
    const o = obj(v, 'result');
    return {
      paths: arr(o.paths, 'paths', 6).map((s, i) => {
        obj(s, `paths[${i}]`);
        return {
          title: nonEmpty(str(s.title, `paths[${i}].title`, 120), `paths[${i}].title`),
          fit: int(s.fit, `paths[${i}].fit`, 0, 100),
          whyFits: str(s.whyFits, `paths[${i}].whyFits`, 600),
          gaps: strArr(s.gaps, `paths[${i}].gaps`, 8, 200, { optional: true }),
          nextSteps: strArr(s.nextSteps, `paths[${i}].nextSteps`, 8, 250, { optional: true }),
        };
      }),
    };
  },

  chat(v) {
    const o = obj(v, 'result');
    return { reply: nonEmpty(str(o.reply, 'reply', 4000), 'reply') };
  },

  parse_resume(v) {
    const o = obj(v, 'result');
    return { content: resumeContent(o.content) };
  },
};

module.exports = { ValidationError, validators, resumeContent };

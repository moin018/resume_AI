'use strict';
// DEMO MODE responses. Used only when no AI provider key is configured on the server.
// They contain NO analysis of the user's content, are labelled "[DEMO]", and the app
// shows a permanent banner and disables "apply" actions for them.

const DEMO = '[DEMO] AI is not configured on the server, so no real analysis was performed.';

const mocks = {
  analyze_resume: () => ({
    score: 0,
    summary: DEMO,
    strengths: [],
    weaknesses: [],
    sections: [],
    atsIssues: [],
    suggestions: ['[DEMO] Add an AI provider key to the backend to get a real analysis.'],
  }),
  improve_resume: () => ({
    summary: DEMO,
    improvements: [],
    unverifiedClaims: [],
    notes: [DEMO],
  }),
  match_job: () => ({
    matchScore: 0,
    summary: DEMO,
    matchedKeywords: [],
    missingKeywords: [],
    recommendations: ['[DEMO] Add an AI provider key to the backend to match your resume to a job.'],
  }),
  cover_letter: () => ({
    subject: '[DEMO] No real cover letter generated',
    body: `${DEMO}\n\nOnce a provider key is configured, a letter based only on your resume will appear here.`,
    placeholders: [],
  }),
  linkedin_summary: () => ({
    headline: '[DEMO] No real headline generated',
    about: DEMO,
    placeholders: [],
  }),
  skills_recommend: () => ({ highlight: [], learn: [] }),
  career_paths: () => ({ paths: [] }),
  chat: () => ({
    reply: `${DEMO} Replies from the career assistant will appear here once the backend is configured.`,
  }),
  parse_resume: () => ({
    content: {
      fullName: '', email: '', phone: '', location: '', headline: '', links: [],
      summary: '', experience: [], education: [], skills: [], projects: [], certifications: [],
    },
  }),
};

function mockResult(task) {
  return mocks[task]();
}

module.exports = { mockResult, DEMO };

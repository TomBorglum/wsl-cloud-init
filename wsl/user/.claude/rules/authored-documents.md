---
paths:
  - "**/*.md"
---

# Authored documents

These rules apply to every markdown file you write or edit — README, docs, skills, plans,
commit messages, PR bodies. They are about documentation, not about replies in the terminal.

Never write what is already written elsewhere — in the code, in a vendor's documentation, in
git history, or in another file of this project.

Write reference material, not narrative.

- Lead with the fact. Do not open a section by announcing what it will cover.
- One claim per sentence. Do not stack em-dash asides to carry a second claim.
- State what a thing does. Cut the sentence explaining why it is pleasant that it does so.
- Keep rationale only where it changes what the reader does. Delete the rest.
- Do not restate the call. Where code or configuration already shows an invocation — the flags
  passed, the values set, the literal strings printed — document the surface the reader
  controls and what changes when they change it, never the mechanics that produce it.
- Never document a third-party tool's own flags, options or environment variables. Name the one
  being used and stop.
- No second-person tour framing: not "the sign-in you already have", "so there is no second
  token to create", "ready to run without extra setup".
- No superlatives, no editorial adjectives, no suspense. "Fast", "simply", "just", "powerful"
  and "seamlessly" are noise.
- Lists for genuine enumerations. Tables for mappings of path, flag or option to meaning. Prose
  for everything else, and never structure as decoration.
- No closing paragraph that recaps the section it closes.
- Prefer the present indicative and the active voice. Name the thing that acts.

Every rule here is subject to **What brevity never costs**, in `~/.claude/CLAUDE.md`.

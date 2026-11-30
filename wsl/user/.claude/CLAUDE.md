# Writing style

Never write what is already written elsewhere — in the code, in a vendor's documentation, in
git history, or in another file of this project.

The rules this expands into live in two path-scoped rule files, each loaded when a matching file
is read, written or edited:

| Rule file | Loads for |
| --- | --- |
| `~/.claude/rules/authored-documents.md` | Markdown: README, docs, skills, plans |
| `~/.claude/rules/code-comments.md` | Comments in shell, PowerShell, YAML, JSON, TOML, Python and the other code globs it names |

A code file neither file's globs match — an extensionless script, a language not listed — is
still governed by `~/.claude/rules/code-comments.md`. Read it.

## What brevity never costs

Never shorten by dropping any of these:

- A constraint, a warning, or a security note.
- An exact path, flag, command, environment variable or version.
- Verbatim error text or output.
- A rule in a skill or instruction file. Cut its narration, keep the rule, and keep its
  rationale where the rationale is what makes it followed.

Correctness and completeness outrank concision. When a rule here would cost either, ignore it.

---
paths:
  - "**/*.{sh,bash,zsh,ps1,psm1}"
  - "**/*.{yml,yaml,json,toml,ini,properties}"
  - "**/*.{py,ts,tsx,js,jsx,go,rs,java,kt}"
  - "**/*.{html,css,scss}"
  - "**/*.template"
  - "**/.*ignore"
  - "**/Dockerfile*"
  - "**/bin/*"
---

# Comments in code

These rules apply to comments in every file that carries code — shell, YAML, JSON, PowerShell,
Dockerfile, Python, and configuration of any kind.

Never write what is already written elsewhere — in the code, in a vendor's documentation, in
git history, or in another file of this project.

A comment records only what the code cannot state and no other document already states:

- A reason a plain reading of the code contradicts: why this value, why this order, why this
  workaround.
- A constraint the code cannot express: an invariant another file depends on, a required
  ordering, a safety or security requirement.
- A pointer needed to verify the line: an issue URL, a CVE, a specification section.

NEVER write a comment that:

- Explains what a third-party flag, environment variable, option, function or API does. Name
  the one being used and stop.
- Restates in other words the line, step or block it sits on.
- Repeats a name already on the line it annotates.
- Narrates the change rather than the code: "now also", "previously", "added so that". That
  belongs in the commit message and the pull request body.
- Speculates about a later version, an upstream rename, or a future caller.
- Announces what the block below it will do, or labels a section as a divider.
- Paraphrases what this project's own documentation already states.

One line is the default and two is the ceiling. A comment longer than the code it sits on means
the rationale belongs in documentation or in the commit message, not inline. A constraint, a
warning or a security note is exempt, per **What brevity never costs** in `~/.claude/CLAUDE.md`.

In a file you are editing, fix or delete an offending comment attached to a line you change.
Leave every other comment alone. Comment cleanup is not part of a feature diff.

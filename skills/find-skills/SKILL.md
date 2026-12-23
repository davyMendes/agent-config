---
name: find-skills
description: Helps users discover and install agent skills when they ask questions like "how do I do X", "find a skill for X", "is there a skill that can...", or express interest in extending capabilities. This skill should be used when the user is looking for functionality that might exist as an installable skill.
context: fork
model: haiku
background: false
---

# Find Skills

Find installable agent skills for: $ARGUMENTS

Do not install anything. Return recommendations only; the main conversation asks the user before installing.

## Steps

1. Pick 1–3 short keyword queries (e.g. `csharp`, `dotnet test`). Add `--owner <owner>` only if the request names a vendor.
2. Run all queries in ONE shell command and keep only result lines:
   `npx -y skills find "<q1>" 2>&1 | grep -E "installs|skills.sh"; npx -y skills find "<q2>" 2>&1 | grep -E "installs|skills.sh"`
3. Keep candidates with 1K+ installs, or from an official owner (anthropics, vercel-labs, microsoft, dotnet, github, openai). Drop the rest without further checks.
4. For at most 3 distinct repos among the finalists, run one command each:
   `gh api repos/<owner>/<repo> --jq '{stars: .stargazers_count, updated: .pushed_at}'`
   Do not fetch skills.sh, READMEs or SKILL.md files.
5. Reply with at most 5 options, each: name, one-line purpose, installs, source repo (stars, last update), install command `bunx skills add <owner/repo@skill> -g -a codex -a claude-code -y` and link `https://skills.sh/<owner>/<repo>/<skill>`. If the repo is a Claude Code plugin marketplace, give `/plugin marketplace add <owner/repo>` instead.

If nothing relevant is found, say so in one line.

---
description: Rebase my PR and its linear stack (if any), commit adaptations and verify. Unless --no-push, force-push with leases and correct stale titles and descriptions
argument-hint: "[#number | PR URL | branch] [--only] [--no-push]"
---

Follow the managed skill at `~/.agents/skills/update-pr/SKILL.md`. Update my PR and its stack (if it has one). Resolve conflicts, commit necessary adaptations, verify, force-push with explicit leases and update each selected PR’s title and description as needed. If the request below includes `--only`, update just the selected PR. If it includes `--no-push`, keep the result local and suggest any title or description edits without applying them.

Request: ${@:-Use the current branch's open PR.}

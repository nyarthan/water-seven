---
description: Rebase my PR and its linear stack (if any), commit necessary adaptations, verify and force-push with leases unless --no-push
argument-hint: "[#number | PR URL | branch] [--only] [--no-push]"
---

Follow the managed skill at `~/.agents/skills/update-pr/SKILL.md`. Update my PR and its stack (if it has one). Resolve conflicts, commit necessary adaptations, verify and force-push with explicit leases. If the request below includes `--only`, update just the selected PR. If it includes `--no-push`, keep the result local.

Request: ${@:-Use the current branch's open PR.}

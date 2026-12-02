# Review the confirmed change

Start with the complete preparation handoff. If the user asked for preparation only, stop at the handoff. Otherwise review read-only and report in chat. Changes to the target go back to intake; missing evidence is a coverage gap, not permission to change the comparison.

## Discover candidates

Use the local checkout checked in the handoff; report missing coverage instead of dispatching a lane that cannot read the confirmed comparison. Read trusted baseline guidance for the target. Pass each worker the same compact scope, cited requirements, checkout path, and only the applicable global and trusted project rules. The Pi review profile does not inherit checkout instructions automatically, so a proposed change to them does not govern its own review. Give fresh workers one lens or a related group of lenses; keep them independent. On Pi, use the Water Seven `reviewer` profile with the verified checkout root from the handoff as its working directory.

Cover these three lenses. For a small, low-risk change, one pass can cover all three. For substantial changes, run them independently in parallel; judge by behavior and affected contracts, not line count.

| Lens         | Investigate                                                                                                                                                                                                                   |
| ------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Correctness  | Whether the change delivers the agreed behavior, including affected callers, edge cases, failures, and regressions.                                                                                                           |
| Simplicity   | Whether the same contract can be met with materially less complexity. Explain what complexity could go away and what behavior would remain.                                                                                   |
| Test quality | Whether tests catch meaningful regressions, and whether their maintenance cost buys unique protection. Check missing or weak assertions, brittle implementation coupling, and redundant coverage, even when no tests changed. |

Add a conditional lens only when a specific change warrants it. Combine lenses that rely on the same evidence rather than spawning one worker per label.

| Lens              | Trigger and question                                                                                                                                                 |
| ----------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Conventions       | New patterns or multiple areas with different rules: what applicable rule or established practice matters here, and why? Avoid duplicating mechanical lint feedback. |
| Idioms            | A language or framework primitive is central: does the implementation honor its semantic model, such as Effect's errors, dependencies, and resource lifetime?        |
| Architecture      | New dependencies, changed ownership, or cross-system interactions: does the design fit the relevant load, data growth, or maintenance needs?                         |
| Module seams      | Responsibilities move or coordination grows: where should the seam sit, and what knowledge leaks across it?                                                          |
| Interface design  | A contract is created or expanded: what must callers know about valid states, ordering, errors, lifecycle, and compatibility?                                        |
| Operational risks | Changed security, performance, migration, or rollout assumptions: which concrete risk deserves its own investigation?                                                |

Use the harness's parallel delegation for independent passes. In Pi use `subagent` with named workflow `parallel` and `args.tasks` (`agent`, `task`, `cwd`, `label`), or launch a single `reviewer` directly.

**Keep workflow arguments small.** Repeat only a short common brief and each lens’s task. Give workers the inventory locator, not a pasted patch, full path list, policy file, or CI log. Before a Pi fan-out, keep serialized `args` under 12 KiB, leaving room below the 16 KiB limit; for example, in codemode `encodeURIComponent(JSON.stringify(args)).replace(/%[\dA-F]{2}/g, "x").length` counts UTF-8 bytes. If the arguments are too large, trim or split them before dispatch, without dropping scope or authority constraints.

Consume completion results rather than polling. While workers run, investigate only unanswered questions needed for synthesis; do not duplicate their review or pull raw logs into the parent. If delegation is unavailable, state the reduced independence and cover the required lenses directly where possible. If a delegated pass fails, account for the missing coverage; do not silently substitute a different runner or tool grant.

Each pass returns candidates and coverage gaps, not a final verdict. Ask for the change location, consequence, precise supporting evidence, uncertainty, and a small fix direction or discriminating check. A pass with nothing to suggest says **No candidates**. Lenses are places to look, not quotas, and consequential issues noticed outside the assigned lens are welcome.

## Verify candidates

Group duplicates by root cause. For each distinct candidate, trace the cited change and affected code path; look for guards, caller invariants, or tests that disprove it. Verify that the change introduces the issue, makes it reachable, or materially worsens it. For a claimed regression, cite the violated requirement, caller dependency, or established contract. A complete source trace can prove what changed; it does not, by itself, prove that the old behavior was required. Run focused checks only when authorized and safe. Label evidence as a source trace, an experiment on the actual target, or an approximation. For an approximation, say exactly what ran, which assumptions it models, and which runtime or conditions were not exercised. A convincing surrogate can support a plausible mechanism, but a claim that depends on unverified target behavior stays unresolved; it does not become a blocker just because the impact would be severe.

Verify small or already-local claims in the main session. When candidates require several independent investigations, optionally fan out to fresh `reviewer` verifiers that did not propose those candidates. Group candidates by shared code or evidence, not one launch per finding. Pass each group the exact comparison, candidate IDs, claims, and citations. Ask for **supported**, **disproved**, or **unresolved** for each ID, with short evidence, not raw diffs or logs.

The parent owns the assessment. Resolve conflicting conclusions and spot-check proposed blockers and weak claims. Report material unresolved questions as gaps, not findings. Agreement does not establish a claim. Exclude unrelated pre-existing issues from the findings. Apply the agreed feedback threshold only after verification; colleague-facing feedback can omit small optional improvements, not consequential findings.

## Report

Lead with **Needs changes**, **No blocking findings**, or **Review incomplete**. A material coverage gap rules out a clean assessment. Order verified findings by **Blocker**, **Should fix**, and **Optional**; give a precise location, a concrete consequence, and the smallest useful next step. Separate questions and verification gaps. Put material evidence limits in the first report, alongside the affected claim, not only in a follow-up. For example, “the local model reproduces the mechanism; the affected browser build wasn’t run,” not “the browser bug was reproduced.” If a changed behavior is worth the user's attention but no violated contract is established, report it as a non-blocking observation or question, not a defect. When nothing qualifies, say **No findings** and keep the scope and limits short.

Release any temporary worktree as described in [EVIDENCE.md](EVIDENCE.md) and report any retained checkout. An assessment is not an approval. Stop after the chat report; posting comments, requesting changes, or making fixes needs separate authorization.

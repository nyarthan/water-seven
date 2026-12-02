# Review the confirmed change

Start with the complete preparation handoff. If the user asked for preparation only, stop at the handoff. Otherwise review read-only and report in chat. Changes to the target go back to intake; missing evidence is a coverage gap, not permission to change the comparison.

## Discover candidates

Read trusted project guidance for the target; for a proposed change, use the baseline version of guidance modified by that change. Pass the same handoff and applicable global and trusted project guidance to every worker. The Pi review profile does not inherit checkout instructions automatically, so a proposed change to them does not govern its own review. Give fresh workers one lens or a related group of lenses; keep them independent. On Pi, use the Water Seven `reviewer` profile with the repository root as its working directory. The reviewer can use Bash for ordinary read-only Git inspection, including getting the changed-path inventory on demand. Check that the exact comparison is accessible locally; do not fetch as part of review. If the PR revisions or other required evidence are unavailable, report the gap rather than reviewing the current checkout as a substitute.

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

Use the harness's parallel delegation for independent passes. In Pi use `subagent` with named workflow `parallel` and `args.tasks` (`agent`, `task`, `cwd`, `label`), or launch a single `reviewer` directly. Consume completion results rather than polling. If delegation is unavailable, state the reduced independence and cover the required lenses directly where possible. If a delegated pass fails, account for the missing coverage; do not silently substitute a different runner or tool grant.

Each pass returns candidates and coverage gaps, not a final verdict. Ask for the change location, consequence, precise supporting evidence, uncertainty, and a small fix direction or discriminating check. A pass with nothing to suggest says **No candidates**. Lenses are places to look, not quotas, and consequential issues noticed outside the assigned lens are welcome.

## Verify candidates

Group duplicates by root cause. For each distinct candidate, trace the cited change and affected code path; look for guards, caller invariants, or tests that disprove it. Verify that the change introduces the issue, makes it reachable, or materially worsens it. For a claimed regression, cite the violated requirement, caller dependency, or established contract. A complete source trace can prove what changed; it does not, by itself, prove that the old behavior was required. Run focused checks only when authorized and safe; distinguish checks executed from static inspection.

Verify small or already-local claims in the main session. When candidates require several independent investigations, optionally fan out to fresh `reviewer` verifiers that did not propose those candidates. Group candidates by shared code or evidence, not one launch per finding. Pass each group the exact comparison, candidate IDs, claims, and citations. Ask for **supported**, **disproved**, or **unresolved** for each ID, with short evidence, not raw diffs or logs.

The parent owns the assessment. Resolve conflicting conclusions and spot-check proposed blockers and weak claims. Report material unresolved questions as gaps, not findings. Agreement does not establish a claim. Exclude unrelated pre-existing issues from the findings. Apply the agreed feedback threshold only after verification; colleague-facing feedback can omit small optional improvements, not consequential findings.

## Report

Lead with **Needs changes**, **No blocking findings**, or **Review incomplete**. A material coverage gap rules out a clean assessment. Order verified findings by **Blocker**, **Should fix**, and **Optional**; give a precise location, a concrete consequence, and the smallest useful next step. Separate questions and verification gaps, and state what was inspected or actually run. If a changed behavior is worth the user's attention but no violated contract is established, report it as a non-blocking observation or question, not a defect. When nothing qualifies, say **No findings** and keep the scope and limits short.

An assessment is not an approval. Stop after the chat report; posting comments, requesting changes, or making fixes needs separate authorization.

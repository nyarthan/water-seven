# Prepare local review evidence

Use local Git for the resolved comparison. GitHub supplies PR metadata, not patches or source files.

## Plan during intake

- **Local edits:** Use the existing checkout and the selected index or working-tree layers. No separate checkout.
- **Committed changes:** Identify the matching local repository. Check whether the pinned base, actual diff base, and head exist as commits. Reuse an existing checkout only if it is clean and its `HEAD` is the exact reviewed head. Otherwise plan a temporary detached worktree outside the user's checkout, in the same personal/work account-routing area (for example, under `~/Projects/bettermarks/` for a work review, not `/tmp`).
- **Missing commits:** Identify an existing trusted remote for the selected repository and the commits or refs needed to retrieve them. Resolve uncertain repositories or remotes during intake. Inspect metadata only at this stage.

Before fetching or creating a temporary worktree, obtain any missing authorization through a specific intake question. Name the remote and revisions, worktree location and cleanup as applicable. A resolved scope alone does not grant permission.

## Prepare the agreed comparison

1. Fetch only the missing objects from the authorized remote. Prefer the pinned SHAs. If the server requires a named ref (such as `refs/pull/<number>/head`), verify it still represents the pinned revision before using it. Use source-only refspecs and suppress tags, destination ref updates, and `FETCH_HEAD` (for example, `git fetch --no-tags --no-recurse-submodules --no-write-fetch-head --refmap= <remote> <sha>`). Never fetch into a branch, switch the user's checkout, or silently accept a changed PR head. If the target moved, return to intake.
2. Verify the pinned base, diff base, and head as local commits (for example, `git cat-file -e "$OID^{commit}"`). When needed, create the worktree at the exact head with `git -c core.hooksPath=/dev/null worktree add --detach <new-path> <head-sha>`. Do not run checkout hooks, configure filters, initialize submodules, install dependencies, or run the reviewed code during setup. If checkout would require running a project-specific filter or another unapproved setup step, report the gap. Verify the worktree's `HEAD` and clean status before using it. Preserve the active account and model; don't use a checkout location that changes account routing.
3. Get the changed-path inventory from the exact local comparison and use the selected baseline for trusted project guidance. Give all reviewers and verifiers the same checkout path and pinned comparison. For a combined review, also name the original checkout and change layers for the local portion; never copy those edits into the temporary worktree. If the objects or checkout are unavailable, report incomplete coverage and do not dispatch the affected lane. No GitHub diff fallback.

## Release the temporary worktree

The parent owns any temporary worktree it created. After all reviewers and verifiers have finished, remove only that worktree with ordinary `git worktree remove`, never `--force`. Apply the same rule on failure or cancellation after its users have stopped. If it is dirty, still in use, or removal fails, preserve it and report the path. For a preparation-only handoff, retain the worktree for the handoff recipient and give its path and normal cleanup command. Never remove a checkout the workflow did not create.

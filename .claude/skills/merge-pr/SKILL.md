---
name: merge-pr
description: Review a FilterFit pull request, squash-merge it when it is clean, and print the Mac sync steps. Use only when the user asks to merge a named pull request.
---

Merge the pull request the user named, in `rike4545/FilterFit`. Merge only when the user asked for the merge in this request.

1. Read the PR with the GitHub tools: state, draft, mergeable_state, head sha, base branch and changed files.
2. Read its check runs and review threads.
3. If the PR is still a draft, mark it ready for review first. GitHub does not merge drafts.
4. Stop and report the blocker, without merging, if the PR is closed, is not mergeable, has a failing or pending check, or has unresolved review threads.
5. Squash-merge it, passing the head sha from step 1 as `expectedHeadSha`, so a newer push is never merged by accident.
6. Give the user these sync steps for the Mac:

   ```bash
   git switch main
   git pull --ff-only origin main
   git log -1 --oneline
   ```

Report the merge commit sha and link the PR with its full URL. Do not open a new PR, delete branches or change other PRs.

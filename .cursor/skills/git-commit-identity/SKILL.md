---
name: git-commit-identity
description: >-
  Sets git author and committer to pinkredpurple
  <purpleredpink2026@outlook.com> and forbids Co-authored-by trailers.
  Use when creating, amending, or pushing any git commit.
---

# Git commit identity

## Instructions

Author and committer name: pinkredpurple

Author and committer email: purpleredpink2026@outlook.com

Never use Evelyn or any other name.

Never add Co-authored-by trailers for Cursor Agent, Cursor, or anyone else.

Before each commit:

1. Set local `user.name` and `user.email` to those values if they are unset or different.
2. Pass `--author="pinkredpurple <purpleredpink2026@outlook.com>"`.
3. Set `GIT_COMMITTER_NAME` and `GIT_COMMITTER_EMAIL` to the same values.
4. Commit with an empty hooks path so a managed hook cannot append a trailer:

```
git -c core.hooksPath=/var/empty commit --author="pinkredpurple <purpleredpink2026@outlook.com>"
```

If the message still contains a Co-authored-by trailer, recreate that unpushed commit with `git commit-tree` and the same author and committer. Do not use `git commit --amend`. Do not rewrite commits that are already on the remote.

After each commit, verify:

```
git log -1 --format="%an <%ae>%n%cn <%ce>%n%B"
```

Both lines must be `pinkredpurple <purpleredpink2026@outlook.com>`. The message must not contain a Co-authored-by trailer.

## Example

```
git config user.name pinkredpurple
git config user.email purpleredpink2026@outlook.com
export GIT_COMMITTER_NAME=pinkredpurple
export GIT_COMMITTER_EMAIL=purpleredpink2026@outlook.com
git -c core.hooksPath=/var/empty commit \
  --author="pinkredpurple <purpleredpink2026@outlook.com>" \
  -m "Describe the change"
git log -1 --format="%an <%ae>%n%cn <%ce>%n%B"
```

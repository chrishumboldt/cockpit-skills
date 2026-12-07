---
status: done
kind: bug
area: workflows
blockedBy: [007]
added: 2026-12-07
done: 2026-12-07
---

# 009 · Land stops cleanly on a same-slug clash

## What to build
When two runs write an item with the same number and the same slug, or
a spec with the same slug, both add the same path, and the second run's
`land` step hits an add/add conflict. The script runs under `set -e`
with no `git merge --abort`, so it exits with the run worktree on a
detached HEAD, mid-merge, and never gets back to the run's branch; a
retry then starts from a worktree with unmerged files. Nothing resolves
it: `resolve-merge` only runs for a lane merging into the run branch.
The same is true of any other conflict at land. This is the bug item
003 fixed for the lane Merge step, still open in `land`.

A slug is the title in kebab case, so the same slug from two runs is
most likely the same idea filed twice. Renumbering it (item 007) would
turn a loud conflict into two copies of one item, so this case stops and
asks instead.

- **A failed land cleans up after itself.** In every workflow's `land`
  step (Idea 2 Backlog, Idea 2 Shipped, Backlog 2 Shipped, Bug 2
  Shipped), a merge that conflicts is aborted and the run's branch is
  checked out again before the step fails, with the conflicted files in
  the log. Retry then really retries.
- **Same slug is checked before renumbering.** Before item 007's
  renumbering, land compares slugs: an item the run adds whose slug an
  item on the fetched base already has, whatever their numbers, and a
  spec the run adds whose path already exists on the base with other
  content. On either it stops without merging and names both files
  ("`007-open-links-with.md` here and `009-open-links-with.md` on the
  base look like the same item").
- **The user decides.** The failure tells the user their choices: drop
  the run's copy, or rename it when the two really differ, then retry.
  Land never picks one, merges the two or renames by itself.
- **`backlog-add` checks too.** Before it commits, it looks for an item
  on the fetched base with the same slug and asks whether the new one is
  a duplicate instead of filing it.
- **`backlog-items` looks before it writes.** It fetches and reads the
  base's items and specs, and when a slug it would use is taken it says
  so in `items.md`, so the gate sees it before land does.
- **The contract says so.** `docs/contract.md` and the `write-workflow`
  format note that a failed land leaves the worktree clean, and the
  same-slug stop.

## Acceptance criteria
- [ ] A land whose merge conflicts leaves the run worktree on the run's
  branch with no unmerged files and no MERGE_HEAD, and Retry runs the
  merge again.
- [ ] A run adding `007-foo.md` when the base has gained a different
  `007-foo.md` fails at land naming both, and the base is unchanged.
- [ ] A run adding `007-foo.md` when the base has `009-foo.md` fails the
  same way and is not renumbered.
- [ ] A run adding `specs/foo.md` when the base has gained a different
  `specs/foo.md` fails the same way.
- [ ] A run adding `007-foo.md` when the base has gained `007-bar.md`
  is renumbered and lands, as item 007 says.
- [ ] `backlog-add` asked to file an item whose slug is on the base asks
  about the duplicate before writing.
- [ ] The four workflow files and the skills' frontmatter still parse.

## Verified by
The land scripts run against a throwaway bare remote with two clones:
the same-path case, the same-slug-other-number case and the same-spec
case each fail with both files named, the base untouched and the clone
clean on its branch; an unrelated conflict fails the same clean way; the
different-slug case still lands renumbered. A check by hand: Retry on a
failed land in a scratch project after the clashing item is renamed.

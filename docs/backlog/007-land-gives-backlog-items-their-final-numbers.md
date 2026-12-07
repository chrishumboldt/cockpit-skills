---
status: done
kind: bug
area: workflows
added: 2026-12-07
done: 2026-12-07
---

# 007 · Land gives backlog items their final numbers

## What to build
Two runs that write backlog items at the same time can land two items
with the same number. `backlog-items` takes "highest plus one" when it
writes the items, counting the run's branch and `origin/<base>` as they
are then. The number is never checked again, and the items then wait on
the run's branch through the Approve items gate (in Idea 2 Shipped,
through the whole build). Any other run that writes items in that
window, on this machine or another person's, takes the same number.
`007-foo.md` and `007-bar.md` have different slugs, so the `land` step's
plain `git merge` takes both without a conflict and the base ends up
with two 007s. The numbered-clash check in the lane Merge step only
guards a lane merging into the run branch, not the run branch merging
into the base. Raised on 2026-12-02 from a project where two people run
Cockpit side by side.

A number is only real once it is on the base, so the step that pushes
the base is the one that settles it.

- **Land renumbers before it merges.** Inside its fetch, merge and push
  loop, the `land` step of Idea 2 Backlog compares the items the run's
  branch adds in `docs/backlog/` with the fetched base. When any of
  their numbers is taken there, it renumbers the run's items to the next
  free numbers, in their order, and commits that on the run's branch
  before merging. A refused push goes round the loop and checks again.
  This is the step's shell script, not an agent.
- **Every reference follows.** A renumbered item's filename, its
  `# NNN · Title` heading, `blockedBy` in the run's other items, and the
  `## Backlog items` list in its spec under `docs/backlog/specs/` all
  carry the new number. Items already on the base are never renumbered.
- **Idea 2 Shipped settles numbers before it builds.** Its items land on
  the base right after the Approve items gate, by the same script, so no
  ticket, branch or commit is written against a number that can still
  change. When that landing renumbers, `picks.txt`, `tickets.json`,
  `tickets.md`, `tickets/*.md`, `items.md` and `spec.md` in the run
  folder are rewritten to match. The final Merge then lands the build
  and marks the items done as today.
- **`backlog-items` says the number is provisional.** It still numbers
  from the highest item plus one, and its report line and `items.md`
  note that land may move the numbers.
- **`backlog-add` rewrites references too.** When its push is refused
  and a number was taken, it renumbers `blockedBy` between the items it
  is adding, not only the file and heading, and says what to do when
  the rebase stops on a conflict.
- **Numbers may pass 999.** The format says at least three digits; the
  item after 999 is 1000. `format.md`, `docs/backlog/README.md` and the
  scripts that read the number from a filename allow it.
- **The contract says so.** `docs/contract.md` and the `write-workflow`
  format describe land as the step that settles numbers, and Idea 2
  Shipped's extra landing.

## Acceptance criteria
- [ ] Two Idea 2 Backlog runs that each wrote an item numbered 007 with
  different slugs both land, and the base has 007 and 008, each with a
  matching filename and heading.
- [ ] A renumbered item that another item of the same run is
  `blockedBy` is named by its new number there and in the spec's
  `## Backlog items` list.
- [ ] A run whose numbers are free on the base lands with no renumber
  commit.
- [ ] A push refused because the base moved is retried, and numbers
  taken in the meantime are renumbered again.
- [ ] In Idea 2 Shipped the items are on the base before the first lane
  starts, and the run folder's tickets and `picks.txt` name the numbers
  that landed.
- [ ] An item numbered 1000 is written, picked and marked done.
- [ ] The three workflow files and the skills' frontmatter still parse.

## Verified by
The land script run against a throwaway bare remote with two clones:
each clone writes `007-<different slug>.md` with a second item blocked
by it, the first lands, the second lands renumbered with its references
rewritten; then the no-clash case and the base-moved-mid-loop case. A
check by hand: two Idea 2 Backlog runs in one scratch project approved
one after the other.

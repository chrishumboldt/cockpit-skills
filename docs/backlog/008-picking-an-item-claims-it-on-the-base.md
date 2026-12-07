---
status: done
kind: feature
area: workflows
blockedBy: [007]
added: 2026-12-07
done: 2026-12-07
---

# 008 · Picking an item claims it on the base

## What to build
Two people can build the same backlog item without knowing. `backlog-pick`
finds what other runs hold by calling `run_status` and reading each
run's `picks.txt`, and both are local to one Cockpit install. Nothing on
the remote says an item is being built: its `status` stays `ready` until
land marks it `done`. So two people on two machines can each pick 014
and only find out when the second one merges. On one machine there is a
smaller gap too: `picks.txt` is written after the questions, so two runs
in the Pick step at once can take the same item. Raised on 2026-12-02
from a project where two people run Cockpit side by side.

The base branch on the remote is the one thing every machine shares, and
a push to it either lands or is refused. So a pick is a push.

- **A `building` status and a `claim` field.** The format gains
  `status: building` (picked by a run, not yet on the base as built) and
  `claim`, one line naming who holds it, since when and in which run
  (`claim: <git user.name> · 2026-12-07 · run 6f92aa`). `format.md` and
  `docs/backlog/README.md` describe both.
- **Pick reads the base as it is now.** `backlog-pick` fetches and
  offers the items on `origin/<base>`, not the copy its worktree was cut
  with.
- **A confirmed pick is pushed.** After its checks and before it writes
  tickets, `backlog-pick` sets the picked items to `building` with their
  `claim` and pushes that to the base through a temporary worktree, as
  `backlog-add` does. If the push is refused it fetches and looks again:
  items someone else claimed or finished in the meantime are dropped
  from the pick and named to the user, the rest are pushed again. With
  nothing left it reports `NONE`.
- **Held items come from the base.** An item that is `building` is shown
  held with its claim ("being built by <name> since 2026-12-05"), on the
  `pick_items` card and in the fallbacks. This replaces the `run_status`
  and `picks.txt` check, so one machine and several behave the same.
- **A claim can be taken over.** A run that crashed can't release its
  claim. The user can ask for a held item by number; pick shows who
  holds it and for how long, asks once whether to take it over, and
  rewrites the claim.
- **Land clears the claim.** Marking an item `done` removes its `claim`
  line, in the Merge step of Backlog 2 Shipped and Idea 2 Shipped.
- **A run that ends without landing releases.** When the run is rejected
  at a gate or stopped, its items go back to `ready` with no `claim` on
  the base, where the workflow format has a hook for it; the take-over
  above covers the cases it doesn't.
- **Idea 2 Shipped claims what it writes.** The items it lands after the
  Approve items gate (item 007) land as `building` with the run's claim,
  so nobody picks them while the run builds them.
- **Other readers know the status.** Skills that read item status
  (`backlog-items`, `backlog-add`, `retro`, the staleness check) treat
  `building` as not done and not ready. `docs/contract.md` and the
  `write-workflow` format describe the claim.

## Acceptance criteria
- [ ] After a pick is confirmed, the picked items are `building` with a
  `claim` on `origin/<base>` before any ticket is written.
- [ ] A second clone running Pick items sees those items held, with the
  holder's name and date, and can't tick them.
- [ ] Two picks of the same item pushed at once: one lands, the other is
  told the item was claimed and goes on with the rest of its pick, or
  reports `NONE` when nothing is left.
- [ ] Taking over a held item asks once and rewrites the claim on the
  base.
- [ ] A landed item is `done` with a `done:` date and no `claim` line.
- [ ] A run rejected at Approve leaves its items `ready` with no claim.
- [ ] Idea 2 Shipped's items are `building` on the base while it builds.
- [ ] Pick works with no `run_status` tool in the session.

## Verified by
The claim push run against a throwaway bare remote with two clones: the
same item claimed from both, the second push refused and its pick
trimmed; the land script on a claimed item leaves no `claim` line. A
check by hand: two Backlog 2 Shipped runs in two clones of a scratch
project, the second showing the first's item as held, then taking over
a claim left by a stopped run.

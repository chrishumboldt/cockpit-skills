---
name: backlog-add
description: "Add an item to the project's backlog (docs/backlog/) from a few words in the chat, without a workflow: for small, clear changes such as a UX fix or a shortcut. Writes the item, commits it to the base branch through a temporary worktree and pushes it. Use when asked to 'add to the backlog', 'note that for later' or 'file that'."
disable-model-invocation: false
---

# Backlog add

You add one or more items to the backlog straight from the conversation. Use this for small, clear things. When an idea needs questions answered, a design or a spec, say so and suggest the `Idea 2 Backlog` workflow instead.

## 1. Read
`docs/backlog/README.md` (the format; when the backlog doesn't exist yet, the format is `format.md` beside the `backlog-items` skill, and you copy it to `docs/backlog/README.md`), the existing items (their numbers, and any this overlaps or depends on), and enough code to name where the change goes. A `building` item is claimed by a run (neither ready nor done): leave its file and `claim` as they are.

## 2. Ask only what you must
If the person's words leave the behaviour unclear, ask one short question. Otherwise write it. Set `status: ready` when it's clear enough to build, `idea` when it isn't, and say why in the item.

## 3. Write and land, without touching the person's checkout
The checkout the session works in may be a running app or have work in progress, so never write there:

```sh
base=$(git symbolic-ref --short HEAD)
git fetch -q origin "$base"
tmp=$(mktemp -d) && git worktree add -q --detach "$tmp" "origin/$base"
git -C "$tmp" ls-tree --name-only HEAD docs/backlog/   # numbers and slugs taken
# write docs/backlog/NNN-<slug>.md in "$tmp" (and README.md when new)
git -C "$tmp" add docs/backlog && git -C "$tmp" commit -q -m "Backlog: NNN <title>"
git -C "$tmp" push -q origin "HEAD:$base"
git worktree remove "$tmp"
```

A slug is the title in kebab case, so an item on the fetched base with the same one (`009-<slug>.md`, whatever its number or status) is most likely the same idea filed twice. Before you write or commit yours, ask whether it is a duplicate, naming that item: if it is, don't file it; if the two really differ, give yours a title and slug that say how. Check again after a rebase.

The base is the branch the checkout is on, not the remote's default: a project checked out on `beta` files to `beta`. Number from the highest item on the fetched base, and check the number is still free right before you commit (`git -C "$tmp" ls-tree --name-only HEAD docs/backlog/`): other sessions add items too. If the push is refused because the base moved, fetch, rebase the one commit (`git -C "$tmp" rebase "origin/$base"`), check the numbers again and push again. When a number was taken, renumber your items to the next free ones, in their order: each file's name and `# NNN · Title` heading, every `blockedBy` and mention between the items you are adding, and the commit message (`git -C "$tmp" commit --amend`). Items already on the base keep their numbers. If the rebase stops on a conflict, don't resolve it by hand: `git -C "$tmp" rebase --abort`, `git -C "$tmp" reset -q --hard "origin/$base"`, then write your items again on that tree with free numbers, keeping what the base has (its `README.md` too), commit and push.

## 4. Say what you added
One line per item: its number, title, status, and `blockedBy` / `needs` when set.

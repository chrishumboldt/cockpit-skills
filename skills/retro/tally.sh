#!/bin/sh
# Tally a project's Cockpit runs, one line per run, oldest first, so a retro knows which to read.
# Usage: tally.sh <runs folder> [since YYYY-MM-DD]
# Reads only. Counts come from file and folder names: when a step sends work back, Cockpit copies that
# round's files to rounds/<step>-<n>/, so a folder there is one round sent back.
#
# Columns, tab-separated:
#   date     the day the run folder last changed
#   run      its id
#   kind     bug | idea-shipped | idea-backlog | backlog | other, from the files it holds
#   tickets  lanes in the run
#   rework   times a lane's review sent its ticket back to Implement, over all lanes
#   resolve  lanes whose merge conflicted (a + marks one Resolve merge couldn't settle)
#   fix      times Final review sent the branch to Fix
#   gates    gates the user answered with Request changes (spec, items, ship, …)
#   notes    notes the user sent to a lane while it ran (note-N.md)
#   end      landed | not-found | none | open. open only means the folder has no closing merge: the run
#            may be going, stopped, empty, or merged by hand, so check before counting it.
# The last line is the totals.

runs=${1:?usage: tally.sh <runs folder> [since YYYY-MM-DD]}
since=${2:-1970-01-01}

day_of() { date -r "$1" +%F 2>/dev/null || stat -f %Sm -t %F "$1"; }
dirs() { n=0; for d in "$@"; do [ -d "$d" ] && n=$((n + 1)); done; echo "$n"; }
files() { n=0; for f in "$@"; do [ -f "$f" ] && n=$((n + 1)); done; echo "$n"; }

printf 'date\trun\tkind\ttickets\trework\tresolve\tfix\tgates\tnotes\tend\n'
for dir in "$runs"/*/; do
  dir=${dir%/}
  [ -d "$dir" ] || continue
  day=$(day_of "$dir")
  # ISO dates sort as text.
  [ "$(printf '%s\n%s\n' "$since" "$day" | sort | head -n 1)" = "$since" ] || continue

  if [ -f "$dir/diagnosis.md" ]; then kind=bug
  elif [ -f "$dir/preflight-notes.md" ] && [ -f "$dir/tickets.json" ]; then kind=idea-shipped
  elif [ -f "$dir/preflight-notes.md" ]; then kind=idea-backlog
  elif [ -f "$dir/picks.txt" ]; then kind=backlog
  else kind=other; fi

  tickets=0 rework=0 resolve=0 notes=0 stuck=
  for lane in "$dir"/lanes/*/; do
    [ -d "$lane" ] || continue
    tickets=$((tickets + 1))
    rework=$((rework + $(dirs "$lane"rounds/review-*/)))
    notes=$((notes + $(files "$lane"note-[0-9]*.md)))
    if [ -f "$lane/resolve.md" ]; then
      resolve=$((resolve + 1))
      grep -q "Couldn't resolve" "$lane/resolve.md" && stuck=+
    fi
  done
  # Bug 2 Shipped has no lanes: its rework is in the run folder.
  rework=$((rework + $(dirs "$dir"/rounds/review-*/)))
  fix=$(dirs "$dir"/rounds/final-review-*/)

  gates=
  for g in "$dir"/gate-*.md; do
    [ -f "$g" ] || continue
    name=${g##*/gate-}
    gates="$gates${gates:+,}${name%.md}"
  done

  if [ -f "$dir/land.log" ]; then end=landed
  elif [ "$kind" = bug ] && grep -qi 'not.found' "$dir/diagnosis.md" 2>/dev/null && [ ! -f "$dir/build.md" ]; then end=not-found
  elif [ "$kind" = backlog ] && [ "$tickets" = 0 ] && [ ! -f "$dir/tickets.json" ]; then end=none
  else end=open; fi

  printf '%s\t%s\t%s\t%s\t%s\t%s%s\t%s\t%s\t%s\t%s\n' "$day" "${dir##*/}" "$kind" "$tickets" "$rework" "$resolve" "$stuck" "$fix" "${gates:--}" "$notes" "$end"
done | sort | awk -F '\t' '
  { print; runs++; tickets += $4; rework += $5; resolve += $6 + 0; fix += $7; notes += $9
    if ($5 > 0) reworked++; if ($6 + 0 > 0) conflicted++; if ($7 > 0) fixed++; if ($10 == "landed") landed++ }
  END { printf "total\t%d runs (%d landed)\t\t%d\t%d in %d runs\t%d in %d runs\t%d in %d runs\t\t%d\t\n", runs, landed, tickets, rework, reworked, resolve, conflicted, fix, fixed, notes }'

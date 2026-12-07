#!/bin/sh
# Claims backlog items for a run on the remote's base branch, through a temporary worktree.
#   sh claim.sh <base> <run-id> [-t "<claim to take over>"]... <item path>...
# Item paths are relative to the repository root, blockers first. Once the push lands it prints
# "claimed <path>" or "dropped <path>: <why>" for each; a push refused because the base moved is
# looked at again. Exits non-zero when nothing could be pushed.
base=$1 run=$2
shift 2
take=
while [ "$1" = -t ]; do
  take="$take$2
"
  shift 2
done
claim="$(git config user.name) · $(date +%F) · run $run"
tmp=$(mktemp -d) || exit 1
w=$tmp/w
trap 'git worktree remove --force "$w" 2>/dev/null; rm -rf "$tmp"' EXIT

# A front matter field of the item in the worktree.
field() {
  awk -v k="$1: " '/^---$/{m++; next} m==1 && index($0, k)==1 {print substr($0, length(k)+1); exit}' "$w/$f"
}

for try in 1 2 3; do
  git fetch -q origin "$base" || exit 1
  [ -d "$w" ] || git worktree add -q --detach "$w" "origin/$base" || exit 1
  git -C "$w" reset -q --hard "origin/$base" || exit 1
  report= numbers= lost=" "
  for f in "$@"; do
    n=${f##*/} n=${n%%-*} why=
    if [ ! -f "$w/$f" ]; then
      why="not on $base"
    else
      status=$(field status) held=$(field claim)
      case $status in
        ready) ;;
        building)
          case $held in
            *" · run $run") ;;
            *) printf %s "$take" | grep -qxF -e "$held" || why="claimed by $held" ;;
          esac ;;
        *) why="now $status" ;;
      esac
      # An item can't be built when this run didn't get one of its blockers (one that's done is no blocker).
      for b in $(field blockedBy | tr -c '0-9\n' ' '); do
        case $lost in *" $b "*) why=${why:-"needs $b, which this run didn't get"} ;; esac
      done
    fi
    if [ -n "$why" ]; then
      [ "$status" = done ] || lost="$lost$n "
      report="${report}dropped $f: $why
"
    else
      awk -v c="$claim" '/^---$/{m++} m==1 && /^status: /{print "status: building"; print "claim: " c; next} m==1 && /^claim: /{next} {print}' "$w/$f" > "$tmp/item" && cat "$tmp/item" > "$w/$f"
      numbers="$numbers $n"
      report="${report}claimed $f
"
    fi
    status=
  done
  if git -C "$w" diff --quiet; then
    printf %s "$report"
    exit 0
  fi
  git -C "$w" commit -q --no-verify -am "Backlog: claim$numbers (run $run)" || exit 1
  if git -C "$w" push -q origin "HEAD:$base"; then
    printf %s "$report"
    exit 0
  fi
  [ "$try" = 3 ] || sleep 2
done
echo "Could not push the claim to $base" >&2
exit 1

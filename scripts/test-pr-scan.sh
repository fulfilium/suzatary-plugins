#!/usr/bin/env bash
# scripts/pr-scan.sh against invented terms: a throwaway origin whose main and pull request 7 each
# case below writes, a clone of it, an instance file with its lists, and a `gh` that answers the
# pull request's text from a file. Each case says what it pushes and the exit and the hits it
# expects; no hit may print a term. Runs anywhere with git, perl and bash: `nix flake check` runs it
# as the check `pr-scan`.
set -euo pipefail

scan="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/pr-scan.sh"
work="$(mktemp -d)"
export GIT_CONFIG_GLOBAL="$work/gitconfig" GIT_CONFIG_NOSYSTEM=1
git config --global init.defaultBranch main
git config --global user.name Ada
git config --global user.email ada@example.test

# The lists: invented words, one with an accent, one of two words, and a comment.
mkdir -p "$work/data/local" "$work/bin"
: >"$work/data/instance.toml"
printf '# invented for this test\nQuorvath\n  Zélindra  \nMarrow   Fenwick\n' >"$work/data/local/personal-terms.txt"
printf 'Brask\n' >"$work/data/local/context-terms.txt"
export SUZATARY_INSTANCE="$work/data/instance.toml"

# The pull request's title and description, as `gh api` answers them.
printf '#!%s\ncat "%s/description"\n' "$(command -v bash)" "$work" >"$work/bin/gh"
chmod +x "$work/bin/gh"
export PATH="$work/bin:$PATH"

failed=0
run=0
# expect <case> <exit> <hits, one a line>: the scan of the clone as it stands.
expect() {
  local name="$1" want="$2" hits="$3" got=0 said
  said="$(cd "$run_dir/clone" && bash "$scan" 7 2>&1)" || got=$?
  local printed
  printed="$(printf '%s\n' "$said" | sed -n 's/^pr-scan: \([0-9]*-[0-9a-f]\{12\}\|pull-request\): /\1 /p' |
    sed -E 's/^[0-9]+-[0-9a-f]{12} /commit /')"
  if [ "$got" != "$want" ] || [ "$printed" != "$hits" ] ||
    printf '%s' "$said" | grep -qiE 'quorvath|zelindra|zélindra|marrow|brask'; then
    printf 'FAILED %s: exit %s (want %s)\n%s\n' "$name" "$got" "$want" "$said" >&2
    failed=1
  fi
  run=$((run + 1))
}

# fresh: an origin whose main holds one clean file, and a clone of it.
fresh() {
  run_dir="$work/case-$run"
  mkdir -p "$run_dir"
  git init -q --bare "$run_dir/origin.git"
  git clone -q "$run_dir/origin.git" "$run_dir/seed" 2>/dev/null
  echo "a calendar plugin" >"$run_dir/seed/README.md"
  git -C "$run_dir/seed" add -A
  git -C "$run_dir/seed" commit -q -m "Start"
  git -C "$run_dir/seed" push -q origin main
  git clone -q "$run_dir/origin.git" "$run_dir/clone"
  printf 'Add a plugin\nIt reads a feed.\n' >"$work/description"
}
# commit <path> <text> [<message>]: a commit on the pull request's branch.
commit() {
  mkdir -p "$(dirname "$run_dir/seed/$1")"
  printf '%s\n' "$2" >"$run_dir/seed/$1"
  git -C "$run_dir/seed" add -A
  git -C "$run_dir/seed" commit -q -m "${3:-Change $1}"
}
# opened: the branch as pull request 7.
opened() {
  git -C "$run_dir/seed" push -q -f origin HEAD:refs/pull/7/head
}

fresh
commit plugins/a/README.md "Ada adapts the feed for example.test"
opened
expect "a clean pull request" 0 ""

fresh
commit plugins/a/tapes/one.tape $'line one\nSUMMARY:Lunch with QUORVATH'
opened
expect "a term in a tape, in capitals" 1 "commit plugins/a/tapes/one.tape:2"

fresh
commit notes.txt $'one\ntwo\nmet zelindra there'
opened
expect "a term written without its accent" 1 "commit notes.txt:3"

fresh
commit notes.txt $'the marrow\tfenwick road'
opened
expect "a term of two words across a tab" 1 "commit notes.txt:1"

fresh
commit notes.txt "Braskets and quorvathian are other words"
opened
expect "a term inside a longer word" 0 ""

fresh
commit notes.txt "brask" "Add notes"
commit notes.txt "nothing" "Remove it again"
opened
expect "a term added and removed again" 1 "commit notes.txt:1"

fresh
commit notes.txt "clean" $'Add notes\n\nAfter a call with Quorvath.'
opened
expect "a term in a commit message" 1 "commit message:3"

fresh
git -C "$run_dir/seed" commit -q --allow-empty --author="Zélindra <z@example.test>" -m "Nothing"
opened
expect "a term in an author's name" 1 "commit identity:1"

fresh
commit notes.txt "clean"
opened
printf 'Add notes\nFirst line.\nAsked by Brask.\n' >"$work/description"
expect "a term in the pull request's description" 1 "pull-request description:3"

fresh
printf 'clean\n' >"$run_dir/seed/a.txt"
commit "people/quorvath.txt" $'clean\nbrask' "Add two files"
opened
expect "a term in a file's path" 1 $'commit path #2:0\ncommit path #2:2'

fresh
digits="$(printf '%s%s' 4412 3456 78)"
commit notes.txt "call +$digits"
opened
expect "a plus sign and eight digits" 1 "commit notes.txt:1"

fresh
commit notes.txt "call +${digits:0:7} or 4412345678"
opened
expect "seven digits after a plus, and digits with none" 0 ""

fresh
printf '\377\376binary' >"$run_dir/seed/blob.bin"
git -C "$run_dir/seed" add -A
git -C "$run_dir/seed" commit -q -m "Add a blob"
opened
expect "a file that is not UTF-8 text" 1 "commit blob.bin:0"

fresh
commit notes.txt "clean"
opened
mv "$work/data/local/personal-terms.txt" "$work/data/local/personal.moved"
expect "no personal list" 2 ""
mv "$work/data/local/personal.moved" "$work/data/local/personal-terms.txt"

fresh
commit notes.txt "clean"
opened
printf '#!%s\nexit 1\n' "$(command -v bash)" >"$work/bin/gh"
expect "the pull request's text unread" 2 ""
printf '#!%s\ncat "%s/description"\n' "$(command -v bash)" "$work" >"$work/bin/gh"

fresh
expect "a pull request that is not there" 2 ""

if [ "$failed" -ne 0 ]; then
  echo "test-pr-scan: a case above failed" >&2
  exit 1
fi
echo "test-pr-scan: $run cases pass"

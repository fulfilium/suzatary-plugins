#!/usr/bin/env bash
# The leak guard over a pull request, run by the maintainer on the box before a merge: each commit
# the pull request adds to main (its files, its message, and its author and committer) and the
# pull request's title and description, read against this deployment's private terms. Prints where
# each hit is, never what it holds: `<n>-<commit>: <file>:<line>` (`message:<line>` or
# `identity:<line>` for a commit's text, and `<file>:0` for a file that is not UTF-8 text) or
# `pull-request: description:<line>`, the title being line 1. A file whose path holds a term is
# named `path #<k>`, the k-th of the paths the commit adds or changes in byte order
# (`git diff --name-only <commit>^ <commit> | LC_ALL=C sort`), and its path is a hit, `:0`.
#
#   scripts/pr-scan.sh <pr>
#
# Run it in a clone of this repository (`origin`). The lists sit beside the deployment's instance
# file, `$SUZATARY_INSTANCE` (by default `instance.toml` at the clone's root), as core's scan finds
# them: `local/personal-terms.txt` and `local/context-terms.txt` in its directory, one term per
# line, `#` starting a comment. A term matches as a whole word ([a-z0-9_]) of NFKD-folded lowercase
# text, whitespace runs read as one space. A plus sign followed by eight or more digits is a hit
# too. Every file is read whole, a tape as any other, and nothing is admitted.
#
# Exit: 0 clean, 1 a hit, 2 the scan did not run whole. 2 never says the pull request is clean.
set -Eeuo pipefail
trap 'exit 2' ERR

(($# == 1)) && [[ "$1" =~ ^[1-9][0-9]*$ ]] || {
  echo "usage: scripts/pr-scan.sh <pr>" >&2
  exit 2
}
pr="$1"
repo="$(git rev-parse --show-toplevel)" || {
  echo "pr-scan: run it inside a clone of the repository whose pull request it is" >&2
  exit 2
}

instance="${SUZATARY_INSTANCE:-$repo/instance.toml}"
[ -f "$instance" ] || {
  echo "pr-scan: no instance file at $instance, so no lists to scan with" >&2
  exit 2
}
lists="$(dirname "$(realpath "$instance")")/local"
[ -f "$lists/personal-terms.txt" ] || {
  echo "pr-scan: $lists/personal-terms.txt is missing" >&2
  exit 2
}
terms=("$lists/personal-terms.txt")
if [ -f "$lists/context-terms.txt" ]; then
  terms+=("$lists/context-terms.txt")
else
  echo "pr-scan: skipped context-terms.txt: the box-local tier has none yet" >&2
fi

head="refs/pr-scan/$pr"
git -C "$repo" fetch --quiet --no-tags origin main "+refs/pull/$pr/head:$head" || {
  echo "pr-scan: could not fetch main and pull request $pr from origin, so nothing is scanned" >&2
  exit 2
}
slug="$(git -C "$repo" remote get-url origin | sed -E 's#.*github.com[:/]##; s#\.git$##')"

scan="$(mktemp -d)"
trap 'rm -rf "$scan"' EXIT

# One tree per commit (a push publishes every commit, so a term added and then removed still
# leaks): the files it adds or changes, and its message and identity (`%an`, not the mailmap's).
git -C "$repo" rev-list --reverse "origin/main..$head" >"$scan/commits"
n=0
while IFS= read -r commit; do
  n=$((n + 1))
  name="$n-${commit:0:12}"
  mkdir -p "$scan/files/$name" "$scan/text/$name"
  parent="$(git -C "$repo" rev-parse --verify --quiet "$commit^")" ||
    parent="$(git -C "$repo" hash-object -t tree /dev/null)"
  git -C "$repo" -c core.quotePath=false diff -z --name-only --no-renames --diff-filter=d \
    "$parent" "$commit" >"$scan/paths"
  while IFS= read -r -d '' path; do
    mkdir -p "$scan/files/$name/$(dirname "$path")"
    git -C "$repo" show "$commit:$path" >"$scan/files/$name/$path" || {
      echo "pr-scan: could not read $(printf '%q' "$path") at ${commit:0:12}, so the scan did not run whole" >&2
      exit 2
    }
  done <"$scan/paths"
  git -C "$repo" log -1 --format=%B "$commit" >"$scan/text/$name/message"
  git -C "$repo" log -1 --format='%an <%ae>%n%cn <%ce>' "$commit" >"$scan/text/$name/identity"
done <"$scan/commits"
((n > 0)) || {
  echo "pr-scan: pull request $pr adds no commit to main, so there is nothing to merge" >&2
  exit 2
}
mkdir -p "$scan/text/pull-request"
gh api "repos/$slug/pulls/$pr" --jq '.title + "\n" + (.body // "")' >"$scan/text/pull-request/description" || {
  echo "pr-scan: could not read pull request $pr, so the scan did not run whole" >&2
  exit 2
}

# The matcher: 0 clean, 1 a hit; any other exit is a scan that did not run whole.
status=0
perl -MUnicode::Normalize -e '
  use strict;
  use warnings FATAL => "all";
  use File::Find;
  use Encode qw(decode FB_CROAK LEAVE_SRC);
  $SIG{__DIE__} = sub { return if $^S; print STDERR $_[0]; exit 2 };
  my ($scan, @lists) = @ARGV;
  my $fold = sub { my $text = lc NFKD($_[0]); $text =~ s/\p{Mn}//g; $text =~ s/\s+/ /g; $text };
  my @terms;
  for my $list (@lists) {
    open my $in, "<:encoding(UTF-8)", $list or die "pr-scan: cannot read $list\n";
    while (my $line = <$in>) {
      next if $line =~ /^\s*(#|$)/;
      $line =~ s/^\s+|\s+$//g;
      push @terms, quotemeta $fold->($line);
    }
  }
  my $term = @terms ? join("|", @terms) : "(?!)";
  my $hits = qr/(?<![a-z0-9_])(?:$term)(?![a-z0-9_])/;
  my $phone = qr/\+[0-9]{8,}/;
  my $found = 0;
  my $hit = sub { print "$_[0]\n"; $found = 1 };
  for my $kind ("files", "text") {
    my $root = "$scan/$kind";
    next unless -d $root;
    opendir my $dir, $root or die "pr-scan: cannot list $root\n";
    for my $tree (sort grep { !/^\./ } readdir $dir) {
      my @files;
      find({ no_chdir => 1, wanted => sub { push @files, $File::Find::name if -f } }, "$root/$tree");
      my $index = 0;
      for my $file (sort @files) {
        $index++;
        my $path = substr $file, length("$root/$tree/");
        my $named = $fold->(decode("UTF-8", $path, FB_CROAK | LEAVE_SRC)) =~ $hits;
        my $shown = $named ? "$tree: path #$index" : "$tree: $path";
        $hit->("$shown:0") if $named;
        open my $in, "<:raw", $file or die "pr-scan: cannot read $file\n";
        my $bytes = do { local $/; <$in> } // "";
        my $text = eval { decode("UTF-8", $bytes, FB_CROAK | LEAVE_SRC) };
        if (!defined $text) { $hit->("$shown:0"); next }
        my $number = 0;
        for my $line (split /\n/, $text, -1) {
          $number++;
          $hit->("$shown:$number") if $fold->($line) =~ $hits || $line =~ $phone;
        }
      }
    }
  }
  exit $found;
' "$scan" "${terms[@]}" >"$scan/hits" || status=$?
case "$status" in
  0) echo "pr-scan: $n commit(s) and the pull request's text clean" >&2 ;;
  1)
    sed 's/^/pr-scan: /' "$scan/hits" >&2
    echo "pr-scan: a hit above stops the merge" >&2
    ;;
  *)
    echo "pr-scan: the matcher did not run whole (it exited $status)" >&2
    exit 2
    ;;
esac
exit "$status"

#!/usr/bin/env bash
# Print the remote branch that HEAD was most likely cut from: the default branch,
# or a release branch when HEAD has strictly fewer commits that are missing from it.
set -euo pipefail

git fetch --quiet origin

default=$(git symbolic-ref --short refs/remotes/origin/HEAD)
default=${default#origin/}
best=$default
best_n=$(git rev-list --count "origin/$default..HEAD")

while read -r ref; do
  [ -n "$ref" ] || continue
  n=$(git rev-list --count "$ref..HEAD")
  if [ "$n" -lt "$best_n" ]; then
    best=${ref#origin/}
    best_n=$n
  fi
done < <(git for-each-ref --format='%(refname:short)' \
  'refs/remotes/origin/release/**' 'refs/remotes/origin/releases/**')

echo "$best"

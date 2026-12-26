#!/bin/bash
# Puts the logs and pictures of folder $1 on the results branch, under the name $2.
set -e
[ -d "$1" ] || exit 0
sudo chown -R "$USER" "$1"
R="$(mktemp -d)"; cd "$R"; git init -q -b scion-test-results
git remote add origin "https://x-access-token:${GH_TOKEN}@github.com/${GITHUB_REPOSITORY}"
git config user.name ci; git config user.email ci@localhost
for try in 1 2 3; do
  if git fetch -q --depth 1 origin scion-test-results; then git reset -q --hard FETCH_HEAD; fi
  git rm -rq --ignore-unmatch "$2"; mkdir -p "$2"
  find "$1" -name '*.log' -size +2M -exec truncate -s 2M {} +
  cp -r "$1"/. "$2/"; git add -A; git commit -qm "$2, run $GITHUB_RUN_ID"
  git push -q origin HEAD:scion-test-results && exit 0
done
exit 1

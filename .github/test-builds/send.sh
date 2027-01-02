#!/bin/bash
# Send a test build.   Use, from the repo's folder:   bash .github/test-builds/send.sh FOLDER
# FOLDER holds build.txt, notes.md and the files. Nothing is sent if the check says STOP.
set -euo pipefail
up=$(realpath "${1:?give the folder with build.txt}")
cd "$(git rev-parse --show-toplevel)"
git fetch -q origin main
tmp=$(mktemp -d); trap 'git worktree remove --force "$tmp/main" > /dev/null 2>&1 || true; rm -rf "$tmp"' EXIT
git worktree add -q --detach "$tmp/main" origin/main        # check against main as GitHub has it
python3 "$tmp/main/.github/test-builds/publish.py" check "$tmp/main" "$up"
if git ls-remote --exit-code --heads origin test-build > /dev/null; then
  echo "STOP: another build is being put up right now. Look at the repo's Actions tab, then try again."; exit 1
fi
export GIT_INDEX_FILE="$tmp/index"
git read-tree --empty
put() { git update-index --add --cacheinfo "100644,$(git hash-object -w --no-filters "$1"),$2"; }
put "$tmp/main/.github/workflows/test-builds.yml" .github/workflows/test-builds.yml
for f in "$up"/*; do put "$f" "test-build/$(basename "$f")"; done
c=$(git commit-tree "$(git write-tree)" -m "Test build")
git -c push.negotiate=false push -q origin "$c:refs/heads/test-build"
echo "Sent. Look at the Actions tab in a minute or two, then at the page:"
echo "  releases/tag/test-builds"

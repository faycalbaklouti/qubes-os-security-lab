#!/bin/sh
# Mirror GitHub main of faycalbaklouti/qubes-os-performance-review to Radicle (fast-forward only) and announce it.
# Same procedure as sync-tracker.sh, for the performance review's dedicated clone (origin push URL disabled).
# The Radicle key is passphrase-protected: pass the passphrase on stdin or in RAD_PASSPHRASE, e.g.
#   ssh aws /srv/qubes-lab/radicle/sync-perf-review.sh < RAD-PASSPHRASE.txt
# Needs a running node (see /srv/qubes-lab/radicle/README.md).
set -eu
export PATH="$HOME/.radicle/bin:$PATH"
REPO=/srv/qubes-lab/radicle/qubes-os-performance-review

if [ -z "${RAD_PASSPHRASE:-}" ]; then
	IFS= read -r RAD_PASSPHRASE || true
fi
export RAD_PASSPHRASE

exec 9>/srv/qubes-lab/radicle/.sync-perf-review.lock
flock -w 600 9 || { echo "another sync-perf-review.sh is still running" >&2; exit 1; }

cd "$REPO"
rad node status --only nid >/dev/null 2>&1 || { echo "radicle node is not running" >&2; exit 1; }

git fetch -q origin main
git fetch -q rad 2>/dev/null || true
new=$(git rev-parse refs/remotes/origin/main)
old=$(git rev-parse -q --verify refs/remotes/rad/main || true)

if [ -n "$old" ] && ! git merge-base --is-ancestor "$old" "$new"; then
	echo "refusing: GitHub main $new is not a fast-forward of Radicle main $old" >&2
	exit 1
fi

git merge -q --ff-only "$new"
if [ "$old" = "$new" ]; then
	echo "Radicle main already at $new"
else
	git push -q rad main
	echo "pushed ${old:-<none>} -> $new"
fi
rad sync --announce --replicas 20 --timeout 120sec

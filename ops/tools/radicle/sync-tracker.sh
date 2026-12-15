#!/bin/sh
# Mirror GitHub main of faycalbaklouti/qubes-os-security-lab to Radicle (fast-forward only), announce it,
# then run sync-lfs.sh so the backups repo carries the tracker's Git LFS objects.
# The Radicle key is passphrase-protected: pass the passphrase on stdin or in RAD_PASSPHRASE, e.g.
#   ssh aws /srv/qubes-lab/radicle/sync-tracker.sh < RAD-PASSPHRASE.txt
# Needs a running node (see /srv/qubes-lab/radicle/README.md).
set -eu
export PATH="$HOME/.radicle/bin:$PATH"
# The mirror only needs git objects: keep LFS pointer files as they are (the clone also has
# `git lfs install --local --skip-smudge --skip-repo`, and no LFS hooks).
export GIT_LFS_SKIP_SMUDGE=1
REPO=/srv/qubes-lab/radicle/qubes-os-security-lab

if [ -z "${RAD_PASSPHRASE:-}" ]; then
	IFS= read -r RAD_PASSPHRASE || true
fi
export RAD_PASSPHRASE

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
	git push -q --no-verify rad main
	echo "pushed ${old:-<none>} -> $new"
fi
rad sync --announce --replicas 20 --timeout 180sec || true

"$(dirname "$0")/sync-lfs.sh"

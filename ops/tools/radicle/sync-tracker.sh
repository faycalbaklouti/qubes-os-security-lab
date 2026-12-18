#!/bin/sh
# Mirror GitHub main of faycalbaklouti/qubes-os-security-lab to Radicle (fast-forward only), announce it,
# then start sync-lfs.sh in the background so the backups repo carries the tracker's Git LFS objects.
# Exits 1 when the previous background sync-lfs.sh run failed.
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

# Publishing the backups can outlast the caller's time limit (every stage waits for slow seeds), and a
# killed publish starts its snapshot again. So sync-lfs.sh runs in the background under its own limit,
# inheriting RAD_PASSPHRASE, and a subshell records how it ended in sync-lfs.log and sync-lfs.rc. The
# next run reports a failure there by exiting 1, after mirroring the tracker and starting a new publish.
# The background job ignores HUP: until timeout has moved into its own process group, a hangup of this
# script's group would kill it. A run that starts during a publish waits on sync-backups.sh's lock.
log=/srv/qubes-lab/radicle/sync-lfs.log
rcfile=/srv/qubes-lab/radicle/sync-lfs.rc
prev=0
if mv "$rcfile" "$rcfile.prev.$$" 2>/dev/null; then
	prev=$(cat "$rcfile.prev.$$")
	rm -f "$rcfile.prev.$$"
fi
last=$(grep -E ' sync-lfs\.sh (started|exited [0-9]+)$' "$log" 2>/dev/null | tail -n 1)
if [ -n "$last" ]; then
	printf 'previous sync-lfs.sh run: %s\n' "$last"
fi
printf '%s sync-lfs.sh started\n' "$(date -u +%FT%TZ)" >> "$log"
trap '' HUP
(
	rc=0
	timeout --verbose -k 30 14400 "$(dirname "$0")/sync-lfs.sh" || rc=$?
	printf '%s sync-lfs.sh exited %s\n' "$(date -u +%FT%TZ)" "$rc"
	printf '%s\n' "$rc" > "$rcfile.tmp.$$" && mv -f "$rcfile.tmp.$$" "$rcfile"
) </dev/null >>"$log" 2>&1 &
trap - HUP
echo "sync-lfs.sh runs in the background, output in $log"
if [ "$prev" != 0 ]; then
	echo "previous sync-lfs.sh run exited $prev, see $log" >&2
	exit 1
fi

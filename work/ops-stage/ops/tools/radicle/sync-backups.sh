#!/bin/sh
# Publish to the Radicle repo qubes-audit-backups:
#   - the newest encrypted workstation backup (part-*, SHA256SUMS, README.md at the top level)
#   - a snapshot of all Git LFS objects of the tracker mirror (tracker-lfs/), since Radicle has no LFS
# Only the newest state is kept: every update is a new orphan history force-pushed to main.
# Changed files are pushed in stages of at most ~200 MB per commit, because seeds refuse a single
# fetch above 500 MiB (fetchPackReceive) and time out on very large ones. Unchanged files keep their
# git blobs, so seeds that already have them do not download them again.
# The Radicle key is passphrase-protected: pass the passphrase on stdin or in RAD_PASSPHRASE, e.g.
#   ssh aws /srv/qubes-lab/radicle/sync-backups.sh < RAD-PASSPHRASE.txt
# Run sync-lfs.sh (or sync-tracker.sh) first to fetch new LFS objects.
# Options: --force republishes everything even if nothing changed.
set -eu
export PATH="$HOME/.radicle/bin:$PATH"
SRC=/srv/qubes-lab/backups/workstation
REPO=/srv/qubes-lab/radicle/qubes-audit-backups
TRACKER=/srv/qubes-lab/radicle/qubes-os-security-lab
TRACKER_RID=rad:z33Sbao1ngDKwEMumeHqbMKVU7EeW
CHUNK=95000000        # bytes per part (at most 95 MB)
STAGE=200000000       # bytes of changed files per staged commit

force=no
[ "${1:-}" = "--force" ] && force=yes

if [ -z "${RAD_PASSPHRASE:-}" ]; then
	IFS= read -r RAD_PASSPHRASE || true
fi
export RAD_PASSPHRASE

exec 9>/srv/qubes-lab/radicle/.sync-backups.lock
flock -w 3600 9 || { echo "another sync-backups.sh is still running" >&2; exit 1; }

rad node status --only nid >/dev/null 2>&1 || { echo "radicle node is not running" >&2; exit 1; }

src=$(ls -1 "$SRC"/workstation-transcripts-*.tar.zst.gpg 2>/dev/null | sort | tail -n 1)
[ -n "$src" ] && [ -s "$src" ] || { echo "no backup found in $SRC" >&2; exit 1; }
name=$(basename "$src")

cd "$REPO"
# A killed run leaves snapshot-new checked out with a half-written tree (14 Dec, after an OOM): its README
# would pass the "already published" check below although rad/main may hold only some stages. Start again
# from main, the last complete snapshot; the rebuild below replaces every part file.
if git rev-parse -q --verify refs/heads/snapshot-new >/dev/null; then
	git checkout -q -f main
	git branch -q -D snapshot-new
fi
rid=$(rad .)
tmp=$(mktemp -d /srv/qubes-lab/radicle/.lfs-XXXXXX)
trap 'rm -rf "$tmp"' EXIT

# Current set of tracker LFS objects: "sha256:<oid> <size>", sorted by oid.
objs="$TRACKER/.git/lfs/objects"
mkdir -p "$objs"
(cd "$objs" && find . -type f -name '[0-9a-f]*' -printf '%P\n' | LC_ALL=C sort) > "$tmp/list"
while read -r p; do
	printf 'sha256:%s %s\n' "$(basename "$p")" "$(stat -c %s "$objs/$p")"
done < "$tmp/list" > "$tmp/MANIFEST"

backup_changed=yes
grep -qF "Snapshot: \`$name\`" README.md 2>/dev/null && backup_changed=no
lfs_changed=yes
cmp -s "$tmp/MANIFEST" tracker-lfs/MANIFEST 2>/dev/null && lfs_changed=no
if [ "$force" = yes ]; then
	backup_changed=yes
	lfs_changed=yes
fi
if [ "$backup_changed" = no ] && [ "$lfs_changed" = no ]; then
	echo "already published: $name, $(wc -l < "$tmp/MANIFEST") LFS objects"
	rad sync --announce --replicas 20 --timeout 180sec || true
	exit 0
fi

git checkout -q --orphan snapshot-new

if [ "$backup_changed" = yes ]; then
	git rm -q --cached --ignore-unmatch 'part-*' SHA256SUMS
	rm -f part-* SHA256SUMS
	split -b "$CHUNK" -d -a 3 "$src" part-
	sha256sum part-* > SHA256SUMS
	printf '%s  %s\n' "$(sha256sum "$src" | cut -d' ' -f1)" "$name" >> SHA256SUMS
fi
size=$(stat -c %s "$src")
whole=$(tail -n 1 SHA256SUMS | cut -d' ' -f1)

if [ "$lfs_changed" = yes ]; then
	git rm -rq --cached --ignore-unmatch tracker-lfs
	rm -rf tracker-lfs
	mkdir tracker-lfs
	cp "$tmp/MANIFEST" tracker-lfs/MANIFEST
	# Deterministic tar: sorted names, fixed owner, mode and mtime, no directory entries.
	(cd "$objs" && tar --format=gnu --no-recursion --owner=0 --group=0 --numeric-owner \
		--mode=0644 --mtime=@0 -cf - -T "$tmp/list") > "$tmp/lfs-objects.tar"
	if [ "$(stat -c %s "$tmp/lfs-objects.tar")" -gt "$CHUNK" ]; then
		split -b "$CHUNK" -d -a 3 "$tmp/lfs-objects.tar" tracker-lfs/lfs-objects.tar.part-
	else
		cp "$tmp/lfs-objects.tar" tracker-lfs/lfs-objects.tar
	fi
	tracker_head=$(git -C "$TRACKER" rev-parse HEAD)
	git -C "$TRACKER" lfs ls-files --all --long | LC_ALL=C sort -k3 > tracker-lfs/lfs-files.txt
	(cd tracker-lfs && sha256sum lfs-objects.tar* > SHA256SUMS &&
		printf '%s  lfs-objects.tar\n' "$(sha256sum < "$tmp/lfs-objects.tar" | cut -d' ' -f1)" >> SHA256SUMS)
	nobj=$(wc -l < tracker-lfs/MANIFEST)
	lfs_bytes=$(awk '{s += $2} END {print s + 0}' tracker-lfs/MANIFEST)
	cat > tracker-lfs/README.md <<EOF
# Git LFS objects of qubes-os-security-lab

Radicle has no Git LFS. The tracker (https://github.com/faycalbaklouti/qubes-os-security-lab,
Radicle \`$TRACKER_RID\`) stores screenshots, videos and other binaries with Git LFS, so its Radicle
mirror only carries pointer files for them. This directory holds every LFS object referenced anywhere
in the tracker's history, so the mirror can be made complete again. These files are public and not encrypted.

Snapshot taken at tracker commit \`$tracker_head\`: $nobj objects, $lfs_bytes bytes.

| File | Content |
| --- | --- |
| \`lfs-objects.tar\` (or \`lfs-objects.tar.part-*\`) | deterministic tar of \`.git/lfs/objects\` (\`<aa>/<bb>/<oid>\`) |
| \`MANIFEST\` | one line per object: \`sha256:<oid> <size>\` |
| \`lfs-files.txt\` | \`git lfs ls-files --all --long\`: which path uses which object |
| \`SHA256SUMS\` | checksums of the tar parts and, on the last line, of the joined tar |

## Restore into a clone of the Radicle mirror

    rad clone $TRACKER_RID          # or: git clone https://iris.radicle.network/${TRACKER_RID#rad:}.git qubes-os-security-lab
    rad clone $rid          # or: git clone https://iris.radicle.network/${rid#rad:}.git qubes-audit-backups
    (cd qubes-audit-backups/tracker-lfs && sha256sum -c SHA256SUMS --ignore-missing)
    cd qubes-os-security-lab
    mkdir -p .git/lfs/objects
    cat ../qubes-audit-backups/tracker-lfs/lfs-objects.tar* | tar -x -C .git/lfs/objects
    git lfs install --local --skip-repo
    git lfs fsck
    git lfs checkout

\`git lfs fsck\` checks every object against its oid; \`git lfs checkout\` replaces the pointer files in the
working tree with the real files. If git-lfs is installed globally, set \`GIT_LFS_SKIP_SMUDGE=1\` for a plain
\`git clone\`, because the mirror has no LFS server to download from. Files committed before the switch to
LFS (tracker commit 6e10f53) are normal git blobs and need nothing.
EOF
fi

cat > README.md <<EOF
# qubes-audit-backups

Backups for the public Qubes OS security audit
(https://github.com/faycalbaklouti/qubes-os-security-lab, Radicle \`$TRACKER_RID\`),
so the audit can be resumed if the workstation or GitHub is lost.

| Path | Content |
| --- | --- |
| \`part-*\`, \`SHA256SUMS\` | encrypted workstation backup (agent transcripts and working state) |
| \`tracker-lfs/\` | all Git LFS objects of the tracker, public and unencrypted (see \`tracker-lfs/README.md\`) |

Only the newest state is kept: each update replaces the whole history of \`main\`.

## Encrypted workstation backup

Encrypted with GnuPG (symmetric, AES-256) before it is committed.
The passphrase is not published. Without it these files are useless.

Snapshot: \`$name\` ($size bytes, sha256 \`$whole\`).

    rad clone $rid
    cd qubes-audit-backups
    sha256sum -c SHA256SUMS --ignore-missing
    cat part-* > x.gpg
    sha256sum x.gpg        # must match the last line of SHA256SUMS
    gpg --decrypt x.gpg | zstd -d | tar -x

The same file is also attached to the newest \`ops-backup-*\` release of the GitHub repository.
EOF

# Commit changed files in stages: small files first, then large parts.
git add README.md
{ git ls-files -o -m --exclude-standard | grep -v 'part-' || true
  git ls-files -o -m --exclude-standard | grep 'part-' | LC_ALL=C sort || true; } > "$tmp/todo"
stage=0
bytes=0
pending=no
flush() {
	stage=$((stage + 1))
	git commit -q --allow-empty -m "Backup snapshot: $name, tracker LFS $(wc -l < "$tmp/MANIFEST") objects (stage $stage)"
	if [ $stage -eq 1 ]; then
		git push -q -f rad HEAD:refs/heads/main
	else
		git push -q rad HEAD:refs/heads/main
	fi
	rad sync --announce --timeout 600sec || echo "warning: announce for stage $stage incomplete" >&2
	bytes=0
	pending=no
}
while read -r f; do
	s=$(stat -c %s "$f")
	if [ "$pending" = yes ] && [ $((bytes + s)) -gt "$STAGE" ]; then
		flush
	fi
	git add "$f"
	bytes=$((bytes + s))
	pending=yes
done < "$tmp/todo"
if [ "$pending" = yes ] || [ $stage -eq 0 ]; then
	flush
fi

git branch -D main >/dev/null 2>&1 || true
git branch -m main
git branch -u rad/main main >/dev/null 2>&1 || true
git reflog expire --expire=now --all
git gc -q --prune=now
git -C "$HOME/.radicle/storage/${rid#rad:}" gc -q --prune=1.hour.ago || true
rad sync --announce --replicas 20 --timeout 180sec || true
echo "published $name and $(wc -l < "$tmp/MANIFEST") tracker LFS objects to $rid in $stage stage(s)"

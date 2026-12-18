# Radicle mirror of the Qubes OS security audit

The public audit repository, the performance review and the backups are mirrored on Radicle,
so they survive the loss of the workstation and of GitHub. Set up 12 Dec 2026 with Radicle 1.10.3.

| Repo | RID | Content |
| --- | --- | --- |
| qubes-os-security-lab | `rad:z33Sbao1ngDKwEMumeHqbMKVU7EeW` | mirror of `main` of https://github.com/faycalbaklouti/qubes-os-security-lab |
| qubes-audit-backups | `rad:z3qgVcFhcYubVpM9MhgYBan8LqREe` | newest `workstation-transcripts-*.tar.zst.gpg` (encrypted), split in 95 MB parts, plus `SHA256SUMS` and `README.md`; and `tracker-lfs/`, a public snapshot of every Git LFS object of the tracker |
| qubes-os-performance-review | `rad:z2Cyy9U6DyAZXiftzJ2iU27uij2MA` | mirror of `main` of https://github.com/faycalbaklouti/qubes-os-performance-review (set up and maintained by the performance review session) |

The tracker stores binaries with Git LFS since commit `6e10f53`. Radicle has no LFS, so the mirror
only has pointer files for them; `tracker-lfs/` in the backups repo holds the real objects.

Node ID: `did:key:z6MkfFLodFnnnrgbj75nDCtqDsbqQhw5N46RS5vf5n9TQXYk`
(alias `faycalbaklouti-qubes-audit`, runs as `ubuntu` on the AWS lab host, outbound only, no listening port).

## Clone

    rad clone rad:z33Sbao1ngDKwEMumeHqbMKVU7EeW
    rad clone rad:z3qgVcFhcYubVpM9MhgYBan8LqREe
    rad clone rad:z2Cyy9U6DyAZXiftzJ2iU27uij2MA

Without the Radicle CLI, any seed that runs radicle-httpd serves plain git over HTTPS, for example

    GIT_LFS_SKIP_SMUDGE=1 git clone https://iris.radicle.network/z33Sbao1ngDKwEMumeHqbMKVU7EeW.git qubes-os-security-lab
    git clone https://iris.radicle.network/z3qgVcFhcYubVpM9MhgYBan8LqREe.git qubes-audit-backups
    git clone https://iris.radicle.network/z2Cyy9U6DyAZXiftzJ2iU27uij2MA.git qubes-os-performance-review

`GIT_LFS_SKIP_SMUDGE=1` is needed when git-lfs is installed globally: the mirror has no LFS server, so
the checkout would fail with `smudge filter lfs failed`.

Putting the real LFS files back into the mirror clone (run next to the two clones above):

    (cd qubes-audit-backups/tracker-lfs && sha256sum -c SHA256SUMS --ignore-missing)
    cd qubes-os-security-lab
    mkdir -p .git/lfs/objects
    cat ../qubes-audit-backups/tracker-lfs/lfs-objects.tar* | tar -x -C .git/lfs/objects
    git lfs install --local --skip-repo
    git lfs fsck
    git lfs checkout

Tested on 12 Dec 2026 with fresh clones of both repos from iris.radicle.network: `git lfs fsck` OK,
`git lfs checkout` restored all 135 LFS files at HEAD, `git status` clean, and
`evidence/screenshots/dlm-363-after.png` had the same sha256 as the file GitHub serves.

Restoring the encrypted backup (it uses the resume passphrase, `RESUME-PASSPHRASE.txt`, which is not
published; the Radicle key uses a different one):

    cd qubes-audit-backups
    sha256sum -c SHA256SUMS --ignore-missing
    cat part-* > x.gpg
    gpg --decrypt x.gpg | zstd -d | tar -x

## Web links

Each of these seeds runs a web API and holds all three repos (checked 12 Dec 2026, 12:10 UTC). The connection
to iris.radicle.network drops now and then (`peer timed out`), so iris can lag one or two updates behind.

| Seed | qubes-os-security-lab | qubes-audit-backups | qubes-os-performance-review |
| --- | --- | --- | --- |
| iris.radicle.network | https://radicle.network/nodes/iris.radicle.network/rad:z33Sbao1ngDKwEMumeHqbMKVU7EeW | https://radicle.network/nodes/iris.radicle.network/rad:z3qgVcFhcYubVpM9MhgYBan8LqREe | https://radicle.network/nodes/iris.radicle.network/rad:z2Cyy9U6DyAZXiftzJ2iU27uij2MA |
| seed.radicle.at | https://app.radicle.at/nodes/seed.radicle.at/rad:z33Sbao1ngDKwEMumeHqbMKVU7EeW | https://app.radicle.at/nodes/seed.radicle.at/rad:z3qgVcFhcYubVpM9MhgYBan8LqREe | https://app.radicle.at/nodes/seed.radicle.at/rad:z2Cyy9U6DyAZXiftzJ2iU27uij2MA |
| seed.cielago.xyz | https://radicle.network/nodes/seed.cielago.xyz/rad:z33Sbao1ngDKwEMumeHqbMKVU7EeW | https://radicle.network/nodes/seed.cielago.xyz/rad:z3qgVcFhcYubVpM9MhgYBan8LqREe | https://radicle.network/nodes/seed.cielago.xyz/rad:z2Cyy9U6DyAZXiftzJ2iU27uij2MA |
| seed.heptapod.dev | https://radicle.network/nodes/seed.heptapod.dev/rad:z33Sbao1ngDKwEMumeHqbMKVU7EeW | https://radicle.network/nodes/seed.heptapod.dev/rad:z3qgVcFhcYubVpM9MhgYBan8LqREe | https://radicle.network/nodes/seed.heptapod.dev/rad:z2Cyy9U6DyAZXiftzJ2iU27uij2MA |
| radicle.jarg.io | https://radicle.network/nodes/radicle.jarg.io/rad:z33Sbao1ngDKwEMumeHqbMKVU7EeW | https://radicle.network/nodes/radicle.jarg.io/rad:z3qgVcFhcYubVpM9MhgYBan8LqREe | https://radicle.network/nodes/radicle.jarg.io/rad:z2Cyy9U6DyAZXiftzJ2iU27uij2MA |
| radicle.jobby.work | https://radicle.network/nodes/radicle.jobby.work/rad:z33Sbao1ngDKwEMumeHqbMKVU7EeW | https://radicle.network/nodes/radicle.jobby.work/rad:z3qgVcFhcYubVpM9MhgYBan8LqREe | https://radicle.network/nodes/radicle.jobby.work/rad:z2Cyy9U6DyAZXiftzJ2iU27uij2MA |
| seed.pipapo.org | https://radicle.network/nodes/seed.pipapo.org/rad:z33Sbao1ngDKwEMumeHqbMKVU7EeW | https://radicle.network/nodes/seed.pipapo.org/rad:z3qgVcFhcYubVpM9MhgYBan8LqREe | https://radicle.network/nodes/seed.pipapo.org/rad:z2Cyy9U6DyAZXiftzJ2iU27uij2MA |

## Seeding results (tracker and backups, 12 Dec 2026, 11:20 UTC; pipapo row 12:10 UTC)

"In sync" means `rad sync status` shows the seed holding our latest signed refs; "API" means the
seed's HTTP API returned the expected head commit.

| Seed (NID prefix) | Tracker | Backups |
| --- | --- | --- |
| iris.radicle.network (z6MkrLM) | in sync, API ok | in sync, API ok, full git clone verified byte-identical |
| seed.radicle.at (z6MkjDY) | in sync, API ok | in sync, API ok |
| seed.cielago.xyz (z6MkmvN) | in sync, API ok | in sync, API ok |
| seed.heptapod.dev (z6MkiwJ) | in sync, API ok | in sync, API ok |
| radicle.jarg.io (z6Mkwfr) | in sync, API ok | in sync (API timed out) |
| tsuchinoko.ovh (z6Mkv6J) | in sync | in sync |
| seed1.oak.radicle.garden (z6MkmMc) | in sync | in sync |
| seed2.oak.radicle.garden (z6MkrH7) | in sync | in sync |
| thistle.levitte.org (z6Mkh6T) | in sync | in sync |
| seed.pipapo.org (z6MkmXd) | in sync, API ok | in sync since the LFS update, API ok |
| radicle.jobby.work (z6MkhjK) | in sync, API ok | in sync (caught up a few minutes after the others) |
| <public-ip> (z6MkuMH) | not yet | in sync (fetched via gossip; direct connect to <public-ip>:8443 timed out) |
| rosa.radicle.network (z6Mkmqo) | never connected (ports 8776 and 58776 open, handshake never completes) | same |
| seed.clem.gleeze.com (z6MkjWY) | never connected | same |
| rad.mrx.im | connect timed out | same |
| bj1.yzynetwork.org | connection reset by peer | same |
| seed.radicle.dev, radicle.liw.fi, bravo.seed.edwardh.dev, seed.mandos.site, seed.qwerk.africa | not tried: seeding policy `block` (they only seed selected repos) | same |

The node keeps persistent connections to the seeds listed in `node.connect` of `~/.radicle/config.json`,
so later pushes reach them automatically.

## Updating

Two passphrases are in play, and they are different:

| File on the workstation | Protects |
| --- | --- |
| `RAD-PASSPHRASE.txt` | the Radicle key; every script here and `rad node start` take it on stdin (or in `RAD_PASSPHRASE`) |
| `RESUME-PASSPHRASE.txt` | the encrypted resume bundle (`ops/secrets/`) and the encrypted workstation backups (`part-*`) |

Never store either on this host. The update commands:

    ssh aws /srv/qubes-lab/radicle/sync-tracker.sh < RAD-PASSPHRASE.txt        # tracker; LFS snapshot and backups follow in the background
    ssh aws /srv/qubes-lab/radicle/sync-perf-review.sh < RAD-PASSPHRASE.txt    # performance review
    ssh aws /srv/qubes-lab/radicle/sync-backups.sh < RAD-PASSPHRASE.txt        # backups only

Two automations on the workstation run them:

| Automation | Every | Runs |
| --- | --- | --- |
| `aut_26a2158cd001Unbqq4cZ8vh8X3` (ops-sync) | 2 hours | `python3 ops_sync.py`, then `sync-tracker.sh`, then `sync-perf-review.sh` |
| `aut_269f96b0a001STMs4webKXFADS` (transcripts backup) | 6 hours | `python3 backup_transcripts.py`, then `sync-backups.sh` |

| Script | What it does |
| --- | --- |
| `sync-perf-review.sh` | same as `sync-tracker.sh` (without LFS) for https://github.com/faycalbaklouti/qubes-os-performance-review in the dedicated clone `/srv/qubes-lab/radicle/qubes-os-performance-review`; maintained by the performance review session |
| `sync-tracker.sh` | fetches GitHub `main` into `/srv/qubes-lab/radicle/qubes-os-security-lab` (a dedicated clone, not `/srv/qubes-lab/tracker`), refuses anything that is not a fast-forward, pushes it to the `rad` remote, announces it, then starts `sync-lfs.sh` in the background under a 4-hour limit and returns. The background run appends its output to `/srv/qubes-lab/radicle/sync-lfs.log`, ending with a `sync-lfs.sh exited <code>` line, and leaves the code in `sync-lfs.rc`. After its own push and announce, the next `sync-tracker.sh` prints the last start or exit line of that log, starts a new background run, and exits 1 if the previous one failed |
| `sync-lfs.sh` | runs `git lfs fetch --all` from GitHub's LFS server (`-c lfs.url=https://github.com/faycalbaklouti/qubes-os-security-lab.git/info/lfs`) for every ref and all history, checks the objects (`git lfs fsck --objects`, none missing), then runs `sync-backups.sh` |
| `sync-backups.sh` | builds the backups repo tree and publishes it if the encrypted backup or the set of LFS objects changed (`--force` republishes); otherwise only announces |

The tracker clone never smudges LFS files: `GIT_LFS_SKIP_SMUDGE=1` in the script plus
`git lfs install --local --skip-smudge --skip-repo`, so the working tree keeps pointer files, which is
all the mirror needs. Its `origin` push URL is disabled, and pushes to `rad` use `--no-verify` so the
git-lfs `pre-push` hook (which `git lfs fetch` installs) never runs.

How `sync-backups.sh` builds the tree:

- Encrypted backup: the newest `workstation-transcripts-*.tar.zst.gpg` in `/srv/qubes-lab/backups/workstation/`,
  split into 95,000,000-byte `part-*` files, with `SHA256SUMS`.
- `tracker-lfs/`: a deterministic tar (sorted names, owner 0, mode 0644, mtime 0, GNU format, no directory
  entries) of the clone's `.git/lfs/objects`, split into 95,000,000-byte `lfs-objects.tar.part-*` only if it
  grows past that, plus `MANIFEST` (`sha256:<oid> <size>`), `lfs-files.txt` (which path uses which oid),
  `SHA256SUMS` and a README with the restore steps. "Changed" means `MANIFEST` differs.
- Each update is a new orphan history force-pushed to `main`. Changed files go out in staged commits of at
  most about 200 MB each, because seeds refuse a single fetch above 500 MiB and time out on huge ones.
  Unchanged files keep their git blobs, so seeds don't download the 535 MB backup again when only the LFS
  snapshot changes: an LFS-only update is about 11 MB.
- Afterwards it garbage-collects the old snapshot from the working repo and the Radicle storage, and
  announces to up to 20 seeds. A lock file stops two runs from overlapping.

Current state (12 Dec 2026, 11:47 UTC): the mirror and GitHub `main` are both at `4087249`. `tracker-lfs/`
has 111 objects, 11,385,830 bytes, in one `lfs-objects.tar` of 11,479,040 bytes.

## Restarting the node (after a reboot)

The key is passphrase-protected, so the node cannot start unattended:

    ssh aws 'read -r RAD_PASSPHRASE; export RAD_PASSPHRASE; export PATH=$HOME/.radicle/bin:$PATH; rad node start' < RAD-PASSPHRASE.txt
    ssh aws '~/.radicle/bin/rad node status'

Logs: `~/.radicle/node/node.log`. Stop: `~/.radicle/bin/rad node stop`.

Caveat: `rad node start` hands the passphrase to `radicle-node` through its environment, so while the node
runs it is readable in `/proc/<pid>/environ` by the `ubuntu` user and root on this host (memory only, not
on disk). Any process running as `ubuntu` could also read the unlocked key from the node's memory anyway.

## Key backup

`~/.radicle/keys/radicle` (OpenSSH Ed25519, encrypted with the Radicle passphrase, `RAD-PASSPHRASE.txt`) and `radicle.pub` are
copied to the workstation in `~/.radicle-backup/` (mode 700) together with `config.json`, so the
encrypted workstation bundle picks them up. To recreate the node elsewhere: install Radicle, copy the two
key files into `~/.radicle/keys/`, copy `config.json`, start the node, then `rad clone` the three RIDs (or
`rad init --existing <RID>` in a local clone) to keep pushing as the same delegate.

## Install record

Installer: `https://radicle.xyz/install` (saved as `install.sh`, sha256
`ce1780d132ed7d36d77231016802d9f5598dca2c2e9fc4123878044ba39dfd8d`). It downloads
`https://files.radicle.dev/releases/latest/radicle-x86_64-unknown-linux-musl.tar.xz` and checks its SSH
signature against three release keys embedded in the script (cloudhead, fintan, lorenz); the check passed
("Good file signature ... SHA256:xX6bpr+AeF5G0wIvU8nLisgYRM6XjQVNJs3hkMGt+T0"). Installed version:
`rad 1.10.3 (7e1cb406bb935c3de008d2171e8961f57b4336ea)` in `~/.radicle/bin`.
